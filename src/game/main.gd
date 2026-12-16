extends Node2D
## Verbindet Simulation, Eingabe und Darstellung.
##
## Die Simulation läuft in _physics_process mit festen 60 Ticks pro Sekunde.
## Alles hier ist Darstellung oder Geräte-Eingabe, nichts davon beeinflusst
## das Ergebnis der Simulation außer den InputBits.

const HEROES: Array[FighterData] = [
	preload("res://data/fighters/hero_hilde.tres"),
	preload("res://data/fighters/hero_bruno.tres"),
	preload("res://data/fighters/hero_dex.tres"),
]
const PACKER: FighterData = preload("res://data/fighters/packer.tres")
const BOT: FighterData = preload("res://data/fighters/service_bot.tres")
const DRONE: FighterData = preload("res://data/fighters/delivery_drone.tres")
const SELLER: FighterData = preload("res://data/fighters/upselling_seller.tres")
const FRITZ: Array[FighterData] = [
	preload("res://data/fighters/fritz_1_forklift.tres"),
	preload("res://data/fighters/fritz_2_shelf.tres"),
	preload("res://data/fighters/fritz_3_foot.tres"),
]
const LEVEL: LevelData = preload("res://data/levels/distribution_center.tres")
const PUDDING_ITEM: ItemData = preload("res://data/items/pudding.tres")
const SEED := 20261215

var world: World
var router := InputRouter.new()
var progress := Progress.load_from()
## Basis-Held je Slot (für Fortschritt), null = frei.
var heroes: Array = [null, null, null, null]
var _results_shown := false
enum Screen { TITLE, LOBBY, SHOP, OPTIONS, PLAYING, PAUSED, RESULTS, GAME_OVER, CUTSCENE }
var screen: Screen = Screen.TITLE
var menus: Menus
var cutscene: CutsceneView
## Was nach der Zwischenszene passiert.
var _after_cutscene: Callable
## Fritz' Sprüche: nicht öfter als alle paar Sekunden.
var _bark_tick := -1000
var _fritz_low_said := false
## Heldensprüche: Abstand zwischen zwei Sprüchen (Ticks) und je Held.
const HERO_BARK_GAP := 200
const HERO_BARK_SAME := 540
var _hero_bark_tick := -1000
var _hero_last: Dictionary = {}  # Fighter.id -> Tick
var _low_said: Dictionary = {}  # Fighter.id -> true, bis wieder halbwegs fit
## Verzögerte Sprüche: [{at, fighter, occasion}]
var _pending_barks: Array[Dictionary] = []
var audio: GameAudio
## Kostüm je Slot aus der Heldenauswahl (&"?" = das im Laden gewählte).
var slot_costume: Array[StringName] = [&"?", &"?", &"?", &"?"]
var views: Dictionary = {}  # Fighter.id -> FighterView
var projectile_views: Dictionary = {}  # Projectile.id -> ProjectileView
var item_views: Dictionary = {}  # Item.id -> ItemView
var debug_draw := false
var paused := false
var step_once := false
var _shake := 0
var _shake_offset := Vector2.ZERO
## Rückstoß der Kamera in Schlagrichtung, klingt schnell ab.
var _kick := Vector2.ZERO
## Kurzes Standbild beim K.o. (nur Darstellung, die Simulation wartet mit).
var _freeze := 0
## Tastenbelegung: Aktion, für die gerade eine Taste erwartet wird.
var _binding: StringName = &""
## Optionen aus dem Pausemenü geöffnet (Zurück führt dann in die Pause).
var _options_from_pause := false
var _pause_reason := ""
## Letzter Zustand jeder Figur, um Aufprall und Landung zu erkennen.
var _prev_state: Dictionary = {}

@onready var camera: Camera2D = $Camera2D
@onready var actors: Node2D = $Actors
@onready var effects: EffectsView = $Effects
@onready var hud: HudView = $HUD/HudView
@onready var arena: ArenaView = $Arena
@onready var hazards: HazardView = $Hazards


func _ready() -> void:
	I18n.setup(progress.language)
	_apply_fullscreen()
	audio = GameAudio.new()
	add_child(audio)
	audio.set_volumes(progress.music_volume, progress.sfx_volume, progress.voice_volume)
	effects.show_numbers = progress.damage_numbers
	progress.apply_bindings(router)
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	cutscene = CutsceneView.new()
	cutscene.portraits = {&"hilde": HEROES[0], &"bruno": HEROES[1], &"dex": HEROES[2], &"fritz": FRITZ[2]}
	cutscene.finished.connect(_on_cutscene_finished)
	cutscene.line_started.connect(func(who: StringName, text: String) -> void: audio.say(who, text))
	add_child(cutscene)
	menus = Menus.new()
	menus.progress = progress
	menus.router = router
	menus.heroes = HEROES
	add_child(menus)
	menus.action.connect(_on_menu)
	menus.ui_sound.connect(func(s: StringName): audio.play(s))
	_go_title()


func _reset() -> void:
	world = World.new(SEED)
	world.wave_enemy = PACKER
	world.wave_extras.assign([BOT, DRONE, SELLER])
	world.boss_phases.assign(FRITZ)
	world.modifier_fragile = &"fragile" in progress.active_modifiers
	progress.apply_upgrades(world, PUDDING_ITEM)
	world.load_level(LEVEL)
	_results_shown = false
	hud.results.clear()
	hud.show_orders()
	if audio != null:
		audio.reset()
	for v in views.values():
		v.queue_free()
	views.clear()
	for v in projectile_views.values():
		v.queue_free()
	projectile_views.clear()
	for v in item_views.values():
		v.queue_free()
	item_views.clear()
	effects.clear()
	_freeze = 0
	_kick = Vector2.ZERO
	_prev_state.clear()
	_bark_tick = -1000
	_fritz_low_said = false
	_hero_bark_tick = -1000
	_hero_last.clear()
	_low_said.clear()
	_pending_barks.clear()
	# Bereits beigetretene Geräte behalten ihre Slots.
	for slot in World.MAX_PLAYERS:
		if router.slot_device[slot] != InputRouter.NONE:
			_join(slot)
	hud.world = world
	hud.router = router
	arena.world = world
	hazards.world = world
	_sync_views()


func _physics_process(_delta: float) -> void:
	hud.visible = screen in [Screen.PLAYING, Screen.PAUSED, Screen.RESULTS, Screen.GAME_OVER]
	audio.play_music(_music_track())
	audio.duck(screen == Screen.PAUSED)
	hud.hide_orders = screen != Screen.PLAYING
	match screen:
		Screen.LOBBY:
			if menus.lobby_tick(router):
				_start_game()
			_sync_views()
			return
		Screen.TITLE, Screen.SHOP, Screen.OPTIONS, Screen.PAUSED, Screen.GAME_OVER, Screen.CUTSCENE:
			_sync_views()
			return
		Screen.PLAYING:
			# Mitten im Level beitreten (Koop)
			for slot in router.poll_joins():
				_join(slot)
	if paused and not step_once:
		_sync_views()
		return
	if _freeze > 0 and not step_once:
		_freeze -= 1
		_sync_views()
		return
	step_once = false
	world.tick(router.read_all())
	audio.observe(world)
	if world.game_over:
		_game_over()
	for e in world.events:
		_hero_bark_on_event(e)
		if e.type == "hit":
			_on_hit(e)
			_fritz_bark_on_hit(e)
		elif e.type == "parry":
			effects.add_parry(Vector2(e.x / World.FP, (e.y - e.h) / World.FP))
			_add_shake(6)
		elif e.type == "super":
			effects.add_label(Vector2(e.x / World.FP, (e.y - e.h) / World.FP - 8), tr("EXPRESSLIEFERUNG!"), Color("ffd23f"), 16)
			hud.flash = 6
			_add_shake(8)
		elif e.type == "high_five":
			effects.add_label(Vector2(e.x / World.FP, (e.y - e.h) / World.FP - 8), tr("HIGH FIVE!"), Color("7cc46a"))
		elif e.type == "revive":
			effects.add_label(Vector2(e.x / World.FP, (e.y - e.h) / World.FP - 8), tr("WIEDER DA!"), Color("7cc46a"))
		elif e.type == "block":
			if world.boss != null and e.target == world.boss.id:
				# Fritz pariert mit den Gabeln: Hinweis, wo er verwundbar ist.
				effects.add_label(Vector2(e.x / World.FP + e.facing * 10, (e.y - e.h) / World.FP - 50),
						tr("VON HINTEN!"), Color("ff9b3d"), 12)
			else:
				var lines := ["Ihr Anruf ist uns wichtig!", "Bitte warten …", "Kein Anschluss!", "Haben Sie es neu gestartet?"]
				effects.add_label(Vector2(e.x / World.FP + e.facing * 10, (e.y - e.h) / World.FP - 40),
						tr(lines[world.tick_count % lines.size()]), Color("c9b6f2"), 10)
			effects.add_hit(Vector2(e.x / World.FP + e.facing * 18, (e.y - e.h) / World.FP), 1)
		elif e.type == "buff":
			var pitches := ["PREMIUM!", "Jetzt mit Turbo!", "Nur heute!", "Plus-Abo aktiviert!"]
			effects.add_label(Vector2(e.x / World.FP, (e.y - e.h) / World.FP - 10),
					tr(pitches[world.tick_count % pitches.size()]), Color("ffd23f"), 12)
		elif e.type == "boss_intro":
			_fritz_bark(&"intro", true)
			effects.add_label(Vector2(world.camera_x / World.FP + 320, 120), tr("FRITZ GABELMANN, LAGERLEITER"), Color("ffd23f"), 16)
			effects.add_label(Vector2(world.camera_x / World.FP + 320, 140), tr("Gabeln blocken – von hinten angreifen!"), Color("ff9b3d"), 10)
		elif e.type == "coffee_break":
			_fritz_bark(&"coffee", true)
			effects.add_label(Vector2(e.x / World.FP, (e.y - e.h) / World.FP - 20), tr("KAFFEEPAUSE!"), Color("7cc46a"), 14)
		elif e.type == "rage":
			_fritz_bark(&"rage", true)
			effects.add_label(Vector2(e.x / World.FP, (e.y - e.h) / World.FP - 20), tr("WUTANFALL!"), Color("e04848"), 14)
			_add_shake(6)
		elif e.type == "boss_phase":
			_fritz_bark(&"phase%d" % e.phase, true)
			var names := {2: "AB INS HOCHREGAL!", 3: "DER STAPLER IST HIN!"}
			effects.add_label(Vector2(e.x / World.FP, (e.y - e.h) / World.FP - 50), tr(names.get(e.phase, "")), Color("e04848"), 14)
			effects.add_hit(Vector2(e.x / World.FP, (e.y - e.h) / World.FP), 10)
			_add_shake(14)
		elif e.type == "reinforce":
			effects.add_label(Vector2(e.x / World.FP, (e.y - e.h) / World.FP - 20), tr("VERSTÄRKUNG ZU MIR!"), Color("e04848"), 10)
		elif e.type == "boss_defeated":
			_fritz_bark(&"defeat", true)
			effects.add_label(Vector2(world.camera_x / World.FP + 320, 150), tr("PUDDING GERETTET!"), Color("ffd23f"), 24)
			_add_shake(16)
		elif e.type == "burst":
			effects.add_hit(Vector2(e.x / World.FP, e.y / World.FP - 6), 2)
		elif e.type == "reflect":
			effects.add_label(Vector2(e.x / World.FP, (e.y - e.h) / World.FP - 12), tr("ZURÜCK AN ABSENDER!"), Color("ffd23f"), 10)
			effects.add_hit(Vector2(e.x / World.FP, (e.y - e.h) / World.FP), 4)
		elif e.type == "section_enter":
			hud.show_banner("%d  %s" % [e.index + 1, tr(e.title).to_upper()])
		elif e.type == "section_clear":
			effects.add_label(Vector2(world.camera_x / World.FP + 320, 150), tr("GESCHAFFT!"), Color("7cc46a"), 20)
		elif e.type == "life_lost":
			effects.add_label(Vector2(e.x / World.FP, (e.y - e.h) / World.FP - 10),
					tr("NOCH %d LEBEN") % e.lives if e.lives != 1 else tr("LETZTES LEBEN!"), Color("e06fa8"), 12)
		elif e.type == "level_complete":
			hud.show_banner(tr("VERTEILZENTRUM GESCHAFFT!"))
			_play_cutscene(Story.OUTRO, _finish_level)
		elif e.type == "order_done":
			hud.show_banner(tr("LIEFERAUFTRAG: %s") % tr(e.text))
			effects.add_label(Vector2(world.camera_x / World.FP + 320, 200),
					tr("+%d TRINKGELD") % world.level.orders[e.index].tips, Color("ffd23f"), 14)
		elif e.type == "ko":
			effects.add_label(Vector2(e.x / World.FP, (e.y - e.h) / World.FP - 6), "+%d" % (
					World.TIP_BOSS if e.fighter == (world.boss.id if world.boss else -1) else World.TIP_PER_KO),
					Color("ffd23f"), 8)
		elif e.type == "shipped":
			effects.add_label(Vector2(e.x / World.FP, e.y / World.FP - 40), tr("AB IN DEN VERSAND!"), Color("ffd23f"), 12)
			_add_shake(4)
		elif e.type == "band_throw":
			effects.add_label(Vector2(e.x / World.FP, e.y / World.FP - 30), tr("AUFS BAND!"), Color("4fb3d9"), 10)
		elif e.type == "arm":
			effects.add_label(Vector2(e.x / World.FP, (e.y - e.h) / World.FP - 10), tr("SORTIERT!"), Color("e0b040"), 10)
			effects.add_hit(Vector2(e.x / World.FP, (e.y - e.h) / World.FP + 20), 3)
		elif e.type == "drop_in":
			effects.add_label(Vector2(e.x / World.FP, World.FLOOR_MIN_Y / World.FP - 120), "!", Color("e04848"), 20)
		elif e.type == "item_pickup":
			var names := {&"walker": "ROLLATOR!", &"parcel": "EILPAKET!"}
			effects.add_label(Vector2(e.x / World.FP, (e.y - e.h) / World.FP - 10), tr(names.get(e.item, "!")), Color("4fb3d9"), 10)
		elif e.type == "item_eat":
			effects.add_label(Vector2(e.x / World.FP, (e.y - e.h) / World.FP - 10), tr("PUDDING! +%d") % e.heal, Color("7cc46a"), 12)
		elif e.type == "item_break":
			effects.add_label(Vector2(e.x / World.FP, (e.y - e.h) / World.FP - 20), tr("KAPUTT!"), Color("c9c2b8"), 10)
			effects.add_impact(Vector2(e.x / World.FP, (e.y - e.h) / World.FP), 1, 6, false, false, Color("c8ccd8"), e.y / World.FP)
		elif e.type == "team_hit":
			effects.add_label(Vector2(e.x / World.FP, (e.y - e.h) / World.FP - 14), tr("DOPPELPACK!"), Color("4fb3d9"), 14)
			effects.add_number(Vector2(e.x / World.FP, (e.y - e.h) / World.FP), e.damage, Color("4fb3d9"), -e.target)
			_add_shake(6)
		elif e.type == "juggle":
			effects.add_label(Vector2(e.x / World.FP, (e.y - e.h) / World.FP - 18), tr("JONGLAGE x%d") % e.count, Color("ffd23f"), 10)
		elif e.type == "team_throw":
			effects.add_label(Vector2(e.x / World.FP, (e.y - e.h) / World.FP - 8), tr("TEAMWURF!"), Color("4fb3d9"))
	_run_pending_barks()
	_watch_impacts()
	effects.advance()
	_sync_views()


## Treffer: Funken, Splitter, Schadenszahl, Kamera-Rückstoß. K.o. mit
## Styroporflocken und kurzem Standbild.
func _on_hit(e: Dictionary) -> void:
	var pos := Vector2(e.x / World.FP, (e.y - e.h) / World.FP)
	var dir: int = e.get("dir", 0)
	var heavy: bool = e.get("heavy", false)
	var ko: bool = e.get("ko", false)
	var t := world.fighter_by_id(e.target)
	var color := Color("f2e6c8") if t == null else t.data.color
	effects.add_impact(pos, dir, e.strength, heavy, ko and e.get("team", 1) != 0, color, e.y / World.FP)
	var damage: int = e.get("damage", 0)
	if damage > 0:
		var num_color := Color("ff6b6b") if e.get("team", 1) == 0 else (Color("ffd23f") if heavy else Color.WHITE)
		effects.add_number(pos + Vector2(0, -14), damage, num_color, e.target)
	_add_shake(e.shake * 3 + (4 if ko else 0), Vector2(dir, 0))
	if ko and e.get("team", 1) != 0:
		_freeze = 8 if world.boss != null and e.target == world.boss.id else 4


## Fritz sagt etwas (Sprechblase über ihm). force: auch kurz nach dem letzten.
func _fritz_bark(occasion: StringName, force: bool = false) -> void:
	var b := world.boss
	if b == null:
		return
	if not force and world.tick_count - _bark_tick < 300:
		return
	var text := Story.fritz_line(occasion, world.tick_count / 7)
	if text == "":
		return
	_bark_tick = world.tick_count
	effects.add_bubble(b, tr(text))
	audio.say(b.data.voice, tr(text))


func _fritz_bark_on_hit(e: Dictionary) -> void:
	var b := world.boss
	if b == null:
		return
	if e.attacker == b.id and e.get("team", 1) == 0:
		_fritz_bark(&"hit")
	elif e.target == b.id:
		if not _fritz_low_said and b.hp * 4 < b.max_hp and b.data == FRITZ[2]:
			_fritz_low_said = true
			_fritz_bark(&"low", true)
		elif e.get("heavy", false):
			_fritz_bark(&"hurt")


## Ein Held sagt etwas. force: Abstände zu anderen Sprüchen ignorieren.
func _hero_bark(f: Fighter, occasion: StringName, force: bool = false) -> bool:
	if f == null or f.team != 0 or f.data.voice == &"" or not progress.hero_barks or f.hp <= 0:
		return false
	var now := world.tick_count
	if not force and (now - _hero_bark_tick < HERO_BARK_GAP or now - int(_hero_last.get(f.id, -10000)) < HERO_BARK_SAME
			or now - _bark_tick < 90):
		return false
	var text := Story.hero_line(f.data.voice, occasion, now / 5 + f.id)
	if text == "":
		return false
	_hero_bark_tick = now
	_hero_last[f.id] = now
	effects.add_bubble(f, tr(text))
	audio.say(f.data.voice, tr(text))
	return true


func _hero_bark_later(f: Fighter, occasion: StringName, delay: int) -> void:
	if f != null:
		_pending_barks.append({"at": world.tick_count + delay, "fighter": f.id, "occasion": occasion})


func _run_pending_barks() -> void:
	for pb in _pending_barks.duplicate():
		if world.tick_count >= int(pb.at):
			_pending_barks.erase(pb)
			_hero_bark(world.fighter_by_id(pb.fighter), pb.occasion, true)


## Irgendein Held, der gerade mitspielt (wechselt mit der Zeit).
func _some_hero() -> Fighter:
	var alive: Array[Fighter] = []
	for p in world.players:
		if p != null and p.hp > 0:
			alive.append(p)
	return null if alive.is_empty() else alive[world.tick_count % alive.size()]


## Wann die Helden etwas sagen. Seltene Anlässe immer, häufige (K.o.,
## Abschnitt geschafft) nur ab und zu.
func _hero_bark_on_event(e: Dictionary) -> void:
	match String(e.type):
		"fight_start":
			if e.index == 0:
				_hero_bark_later(_some_hero(), &"start", 30)
		"section_clear":
			if world.tick_count % 2 == 0:
				_hero_bark(_some_hero(), &"clear")
		"ko":
			var slot: int = e.get("slot", -1)
			var f: Fighter = world.players[slot] if slot >= 0 and slot < world.players.size() else null
			if world.boss != null and e.fighter == world.boss.id:
				_hero_bark_later(f if f != null else _some_hero(), &"win", 70)
			elif world.tick_count % 3 == 0:
				_hero_bark(f, &"ko")
		"super":
			_hero_bark(world.fighter_by_id(e.fighter), &"super", true)
		"revive":
			_hero_bark_later(world.fighter_by_id(e.fighter), &"revive", 20)
		"item_eat":
			_hero_bark(world.fighter_by_id(e.fighter), &"pudding", true)
		"item_pickup":
			if e.item == &"walker":
				_hero_bark(world.fighter_by_id(e.fighter), &"walker")
		"team_hit":
			if world.tick_count % 2 == 0:
				_hero_bark(world.fighter_by_id(e.a), &"team")
		"life_lost":
			_low_said.erase(e.fighter)
			_hero_bark_later(world.fighter_by_id(e.fighter), &"life_lost", 40)
		"boss_intro":
			_hero_bark_later(_some_hero(), &"boss", 150)
		"hit":
			var t := world.fighter_by_id(e.target)
			if t == null or t.team != 0:
				return
			if t.hp * 2 > t.max_hp:
				_low_said.erase(t.id)
			elif t.hp * 4 < t.max_hp and not _low_said.has(t.id):
				_low_said[t.id] = true
				_hero_bark(t, &"low", true)


func _add_shake(amount: int, dir: Vector2 = Vector2.ZERO) -> void:
	var scale: float = [0.0, 0.5, 1.0][progress.screen_shake]
	_shake = maxi(_shake, int(amount * scale))
	_kick += dir * minf(amount, 12) * 0.4 * scale


## Staubwolken, wenn jemand nach einem Flug aufschlägt oder schwer landet.
func _watch_impacts() -> void:
	var seen := {}
	for f in world.fighters:
		seen[f.id] = true
		var before: int = _prev_state.get(f.id, f.state)
		_prev_state[f.id] = f.state
		if before == f.state:
			continue
		var feet := Vector2(f.x / World.FP, f.y / World.FP)
		if before == Fighter.State.LAUNCHED and f.state in [Fighter.State.KNOCKDOWN, Fighter.State.DEAD, Fighter.State.LAND]:
			effects.add_dust(feet, 6 if f.data.heavy or f.data.body_width > 40 else 4)
			_add_shake(3 if f.data.heavy else 1)
		elif before == Fighter.State.JUMP and f.state == Fighter.State.LAND:
			effects.add_dust(feet, 2)
	for id in _prev_state.keys():
		if not seen.has(id):
			_prev_state.erase(id)


func _join(slot: int) -> void:
	if heroes[slot] == null:
		heroes[slot] = HEROES[slot % HEROES.size()]
	var base: FighterData = heroes[slot]
	world.add_player(slot, progress.build_hero(base, slot_costume[slot]))
	hud.levels[slot] = progress.level_of(base)


## Level geschafft: Erfahrung und Trinkgeld verbuchen, Ergebnis zeigen.
func _finish_level() -> void:
	if _results_shown:
		return
	_results_shown = true
	var res := progress.award(world, heroes)
	progress.save()
	effects.clear()
	_freeze = 0
	_kick = Vector2.ZERO
	_prev_state.clear()
	hud.show_results(res, progress.tips)
	screen = Screen.RESULTS
	menus.show_results_buttons()


# --- Menüs ---------------------------------------------------------------------

func _go_title() -> void:
	screen = Screen.TITLE
	for slot in World.MAX_PLAYERS:
		router.slot_device[slot] = InputRouter.NONE
		heroes[slot] = null
		slot_costume[slot] = &"?"
	_reset()
	menus.show_title()


func _start_game() -> void:
	for slot in World.MAX_PLAYERS:
		var chosen: bool = menus.lobby_slots[slot] != null
		slot_costume[slot] = menus.lobby_costume(slot) if chosen else &"?"
		heroes[slot] = menus.lobby_hero(slot) if chosen else null
	_reset()
	menus.hide_all()
	_play_cutscene(Story.INTRO, func() -> void: screen = Screen.PLAYING)


func _play_cutscene(scene: Array, then: Callable) -> void:
	screen = Screen.CUTSCENE
	_after_cutscene = then
	cutscene.play(scene)


func _on_cutscene_finished() -> void:
	audio.stop_speech()
	if _after_cutscene.is_valid():
		var then := _after_cutscene
		_after_cutscene = Callable()
		then.call()


func _game_over() -> void:
	screen = Screen.GAME_OVER
	audio.play_music(_music_track())
	menus.show_game_over()


func _music_track() -> StringName:
	if screen == Screen.GAME_OVER:
		return &""
	if screen in [Screen.PLAYING, Screen.PAUSED]:
		return &"boss" if world.boss != null and world.boss.is_alive() else &"level"
	return &"menu"


func _pause(on: bool, reason: String = "") -> void:
	if on and screen == Screen.PLAYING:
		audio.play(&"pause")
		screen = Screen.PAUSED
		_pause_reason = reason
		menus.show_pause(reason)
	elif not on and screen == Screen.PAUSED:
		screen = Screen.PLAYING
		menus.hide_all()


func _on_menu(act: String) -> void:
	var parts := act.split(":")
	match parts[0]:
		"play":
			for slot in World.MAX_PLAYERS:
				router.slot_device[slot] = InputRouter.NONE
			screen = Screen.LOBBY
			menus.show_lobby()
		"shop":
			screen = Screen.SHOP
			menus.show_shop()
		"options":
			screen = Screen.OPTIONS
			_options_from_pause = false
			menus.show_options()
		"pause_options":
			screen = Screen.OPTIONS
			_options_from_pause = true
			menus.show_options()
		"options_back":
			_options_back()
		"controls":
			menus.show_controls()
		"controls_back":
			_binding = &""
			menus.show_options("controls")
		"bind":
			_binding = StringName(parts[1])
			menus.show_controls(act, _binding)
		"reset_bindings":
			router.keys = InputRouter.default_keys()
			router.pad = InputRouter.default_pad()
			progress.key_bindings = {}
			progress.pad_bindings = {}
			progress.save()
			menus.show_controls("reset_bindings")
		"quit":
			get_tree().quit()
		"back", "to_title":
			_go_title()
		"costume":
			var hero: FighterData = HEROES[int(parts[1])]
			var id := StringName(parts[2])
			if not progress.owns_costume(hero, id):
				progress.buy_costume(hero, id)
			elif progress.selected_costume.get(Progress.hero_key(hero), &"") == id:
				progress.select_costume(hero, &"")
			else:
				progress.select_costume(hero, id)
			progress.save()
			menus.show_shop("costumes", act)
		"modifier":
			var id := StringName(parts[1])
			if not id in progress.owned_modifiers:
				progress.buy_modifier(id)
			else:
				progress.set_modifier(id, not id in progress.active_modifiers)
			progress.save()
			menus.show_shop("extras", act)
		"upgrade":
			if progress.buy_upgrade(StringName(parts[1])):
				audio.play(&"coin")
				progress.save()
			menus.show_shop("house", act)
		"shop_page":
			menus.show_shop(parts[1], act)
		"language":
			progress.language = "en" if TranslationServer.get_locale().begins_with("de") else "de"
			I18n.setup(progress.language)
			progress.save()
			menus.show_options("language")
		"fullscreen":
			progress.fullscreen = not progress.fullscreen
			_apply_fullscreen()
			progress.save()
			menus.show_options("fullscreen")
		"music_volume", "sfx_volume", "voice_volume":
			if parts[0] == "music_volume":
				progress.music_volume = Progress.next_volume(progress.music_volume)
			elif parts[0] == "sfx_volume":
				progress.sfx_volume = Progress.next_volume(progress.sfx_volume)
			else:
				progress.voice_volume = Progress.next_volume(progress.voice_volume)
				audio.say(&"hilde", tr(Story.hero_line(&"hilde", &"pudding", 1)))
			audio.set_volumes(progress.music_volume, progress.sfx_volume, progress.voice_volume)
			progress.save()
			menus.show_options(parts[0])
		"hero_barks":
			progress.hero_barks = not progress.hero_barks
			progress.save()
			menus.show_options("hero_barks")
		"screen_shake":
			progress.screen_shake = (progress.screen_shake + 2) % 3  # normal -> schwach -> aus
			progress.save()
			_add_shake(8)
			menus.show_options("screen_shake")
		"damage_numbers":
			progress.damage_numbers = not progress.damage_numbers
			effects.show_numbers = progress.damage_numbers
			progress.save()
			menus.show_options("damage_numbers")
		"resume":
			_pause(false)
		"continue":
			world.continue_game()
			screen = Screen.PLAYING
			menus.hide_all()
		"restart":
			_reset()
			screen = Screen.PLAYING
			menus.hide_all()


func _apply_fullscreen() -> void:
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if progress.fullscreen
			else DisplayServer.WINDOW_MODE_WINDOWED)


func _input(event: InputEvent) -> void:
	if _binding != &"":
		_capture_binding(event)
		return
	var start: bool = event is InputEventJoypadButton and event.pressed \
			and (event as InputEventJoypadButton).button_index == JOY_BUTTON_START
	var esc: bool = event is InputEventKey and event.pressed and not event.echo \
			and (event as InputEventKey).physical_keycode == KEY_ESCAPE
	var cancel := event.is_action_pressed("ui_cancel")
	match screen:
		Screen.PLAYING:
			if start or esc:
				var device := event.device if start else InputRouter.KEYBOARD
				var slot := router.slot_device.find(device)
				_pause(true, tr("P%d hat pausiert") % (slot + 1) if slot >= 0 else "")
				get_viewport().set_input_as_handled()
		Screen.PAUSED:
			if start or esc or cancel:
				_pause(false)
				get_viewport().set_input_as_handled()
		Screen.LOBBY:
			if esc:
				_go_title()
				get_viewport().set_input_as_handled()
		Screen.CUTSCENE:
			var key := event as InputEventKey
			var pad := event as InputEventJoypadButton
			var next: bool = event.is_action_pressed("ui_accept") \
					or (key != null and key.pressed and not key.echo and key.physical_keycode in router.keys[&"attack"]) \
					or (pad != null and pad.pressed and pad.button_index in [JOY_BUTTON_A, JOY_BUTTON_X])
			if start or esc or (pad != null and pad.pressed and pad.button_index == JOY_BUTTON_B):
				cutscene.skip()
				get_viewport().set_input_as_handled()
			elif next:
				audio.play(&"blip")
				cutscene.advance()
				get_viewport().set_input_as_handled()
		Screen.SHOP:
			if esc or cancel:
				_go_title()
				get_viewport().set_input_as_handled()
		Screen.OPTIONS:
			if esc or cancel:
				_options_back()
				get_viewport().set_input_as_handled()


func _options_back() -> void:
	if _options_from_pause:
		_options_from_pause = false
		screen = Screen.PAUSED
		menus.show_pause(_pause_reason, "pause_options")
	else:
		_go_title()


## Wartet in der Tastenbelegung auf die neue Taste oder den neuen Knopf.
func _capture_binding(event: InputEvent) -> void:
	var done := false
	if event is InputEventKey and event.pressed and not event.echo:
		var code := (event as InputEventKey).physical_keycode
		if code == KEY_ESCAPE:
			done = true
		elif router.bind_key(_binding, code):
			done = true
	elif event is InputEventJoypadButton and event.pressed:
		var button := (event as InputEventJoypadButton).button_index
		if button == JOY_BUTTON_START or button == JOY_BUTTON_BACK:
			done = true
		elif not InputRouter.is_direction(_binding) and router.bind_pad(_binding, button):
			done = true
	get_viewport().set_input_as_handled()
	if done:
		var focus := "bind:%s" % _binding
		_binding = &""
		progress.store_bindings(router)
		progress.save()
		audio.play(&"select")
		menus.call_deferred("show_controls", focus)


## Controller im Spiel abgezogen: sofort pausieren.
func _on_joy_connection_changed(device: int, connected: bool) -> void:
	if not connected and screen == Screen.PLAYING:
		var slot := router.slot_device.find(device)
		if slot >= 0:
			_pause(true, tr("Controller von P%d getrennt") % (slot + 1))


func _notification(what: int) -> void:
	# Fenster verliert den Fokus (Alt+Tab): lieber anhalten.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and screen == Screen.PLAYING:
		_pause(true, tr("Spiel im Hintergrund"))


func _process(_delta: float) -> void:
	if _shake > 0:
		_shake -= 1
		var amp := 1 + _shake / 4
		_shake_offset = Vector2(randi_range(-amp, amp), randi_range(-amp, amp))
	else:
		_shake_offset = Vector2.ZERO
	# Rückstoß in Schlagrichtung, auf ganze Pixel gerundet (Pixel-Art)
	_shake_offset += _kick.round()
	_kick *= 0.6
	if _kick.length() < 0.5:
		_kick = Vector2.ZERO
	camera.position = Vector2(world.camera_x / World.FP, 0) + _shake_offset


func _sync_views() -> void:
	var alive := {}
	for f in world.fighters:
		alive[f.id] = true
		var v: FighterView = views.get(f.id)
		if v == null:
			v = FighterView.new()
			v.fighter = f
			actors.add_child(v)
			views[f.id] = v
		v.debug_draw = debug_draw
		v.sync()
	for id in views.keys():
		if not alive.has(id):
			views[id].queue_free()
			views.erase(id)
	var live := {}
	for p in world.projectiles:
		live[p.id] = true
		var pv: ProjectileView = projectile_views.get(p.id)
		if pv == null:
			pv = ProjectileView.new()
			pv.projectile = p
			actors.add_child(pv)
			projectile_views[p.id] = pv
		pv.sync()
	for id in projectile_views.keys():
		if not live.has(id):
			projectile_views[id].queue_free()
			projectile_views.erase(id)
	var items_live := {}
	for it in world.items:
		items_live[it.id] = true
		var iv: ItemView = item_views.get(it.id)
		if iv == null:
			iv = ItemView.new()
			iv.item = it
			iv.world = world
			actors.add_child(iv)
			item_views[it.id] = iv
		iv.sync()
	for id in item_views.keys():
		if not items_live.has(id):
			item_views[id].queue_free()
			item_views.erase(id)
	hud.debug_draw = debug_draw
	hud.paused = paused


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_F1:
			debug_draw = not debug_draw
		KEY_F2:
			paused = not paused
		KEY_F3:
			paused = true
			step_once = true
		KEY_F5:
			if screen in [Screen.PLAYING, Screen.RESULTS]:
				_reset()
				screen = Screen.PLAYING
				menus.hide_all()
		KEY_F6:
			# Boss sofort rufen (zum Testen)
			if world.boss == null:
				world.spawn_boss(world.camera_x + World.VIEW_W - 100 * World.FP, World.FLOOR_MIN_Y + 50 * World.FP)
