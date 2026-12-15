extends Node2D
## Verbindet Simulation, Eingabe und Darstellung.
##
## Die Simulation läuft in _physics_process mit festen 60 Ticks pro Sekunde.
## Alles hier ist Darstellung oder Geräte-Eingabe, nichts davon beeinflusst
## das Ergebnis der Simulation außer den InputBits.

const HERO: FighterData = preload("res://data/fighters/test_hero.tres")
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
const SEED := 20261215

var world: World
var router := InputRouter.new()
var progress := Progress.load_from()
## Basis-Held je Slot (für Fortschritt), null = frei.
var heroes: Array = [null, null, null, null]
var _results_shown := false
var views: Dictionary = {}  # Fighter.id -> FighterView
var projectile_views: Dictionary = {}  # Projectile.id -> ProjectileView
var debug_draw := false
var paused := false
var step_once := false
var _shake := 0
var _shake_offset := Vector2.ZERO

@onready var camera: Camera2D = $Camera2D
@onready var actors: Node2D = $Actors
@onready var effects: EffectsView = $Effects
@onready var hud: HudView = $HUD/HudView
@onready var arena: ArenaView = $Arena
@onready var hazards: HazardView = $Hazards


func _ready() -> void:
	_reset()


func _reset() -> void:
	world = World.new(SEED)
	world.wave_enemy = PACKER
	world.wave_extras.assign([BOT, DRONE, SELLER])
	world.boss_phases.assign(FRITZ)
	world.modifier_fragile = &"fragile" in progress.active_modifiers
	world.load_level(LEVEL)
	_results_shown = false
	hud.results.clear()
	for v in views.values():
		v.queue_free()
	views.clear()
	for v in projectile_views.values():
		v.queue_free()
	projectile_views.clear()
	effects.clear()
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
	for slot in router.poll_joins():
		_join(slot)
	if paused and not step_once:
		_sync_views()
		return
	step_once = false
	world.tick(router.read_all())
	for e in world.events:
		if e.type == "hit":
			effects.add_hit(Vector2(e.x / World.FP, (e.y - e.h) / World.FP), e.strength)
			_shake = maxi(_shake, e.shake * 3)
		elif e.type == "parry":
			effects.add_parry(Vector2(e.x / World.FP, (e.y - e.h) / World.FP))
			_shake = maxi(_shake, 6)
		elif e.type == "super":
			effects.add_label(Vector2(e.x / World.FP, (e.y - e.h) / World.FP - 8), "EXPRESSLIEFERUNG!", Color("ffd23f"), 16)
			hud.flash = 6
			_shake = maxi(_shake, 8)
		elif e.type == "high_five":
			effects.add_label(Vector2(e.x / World.FP, (e.y - e.h) / World.FP - 8), "HIGH FIVE!", Color("7cc46a"))
		elif e.type == "revive":
			effects.add_label(Vector2(e.x / World.FP, (e.y - e.h) / World.FP - 8), "WIEDER DA!", Color("7cc46a"))
		elif e.type == "block":
			var lines := ["Ihr Anruf ist uns wichtig!", "Bitte warten …", "Kein Anschluss!", "Haben Sie es neu gestartet?"]
			effects.add_label(Vector2(e.x / World.FP + e.facing * 10, (e.y - e.h) / World.FP - 40),
					lines[world.tick_count % lines.size()], Color("c9b6f2"), 10)
			effects.add_hit(Vector2(e.x / World.FP + e.facing * 18, (e.y - e.h) / World.FP), 1)
		elif e.type == "buff":
			var pitches := ["PREMIUM!", "Jetzt mit Turbo!", "Nur heute!", "Plus-Abo aktiviert!"]
			effects.add_label(Vector2(e.x / World.FP, (e.y - e.h) / World.FP - 10),
					pitches[world.tick_count % pitches.size()], Color("ffd23f"), 12)
		elif e.type == "boss_intro":
			effects.add_label(Vector2(world.camera_x / World.FP + 320, 120), "FRITZ GABELMANN, LAGERLEITER", Color("ffd23f"), 16)
		elif e.type == "boss_phase":
			var names := {2: "AB INS HOCHREGAL!", 3: "DER STAPLER IST HIN!"}
			effects.add_label(Vector2(e.x / World.FP, (e.y - e.h) / World.FP - 50), names.get(e.phase, ""), Color("e04848"), 14)
			effects.add_hit(Vector2(e.x / World.FP, (e.y - e.h) / World.FP), 10)
			_shake = maxi(_shake, 14)
		elif e.type == "reinforce":
			effects.add_label(Vector2(e.x / World.FP, (e.y - e.h) / World.FP - 20), "VERSTÄRKUNG ZU MIR!", Color("e04848"), 10)
		elif e.type == "boss_defeated":
			effects.add_label(Vector2(world.camera_x / World.FP + 320, 150), "PUDDING GERETTET!", Color("ffd23f"), 24)
			_shake = maxi(_shake, 16)
		elif e.type == "burst":
			effects.add_hit(Vector2(e.x / World.FP, e.y / World.FP - 6), 2)
		elif e.type == "reflect":
			effects.add_label(Vector2(e.x / World.FP, (e.y - e.h) / World.FP - 12), "ZURÜCK AN ABSENDER!", Color("ffd23f"), 10)
			effects.add_hit(Vector2(e.x / World.FP, (e.y - e.h) / World.FP), 4)
		elif e.type == "section_enter":
			hud.show_banner("%d  %s" % [e.index + 1, e.title.to_upper()])
		elif e.type == "section_clear":
			effects.add_label(Vector2(world.camera_x / World.FP + 320, 150), "GESCHAFFT!", Color("7cc46a"), 20)
		elif e.type == "level_complete":
			hud.show_banner("VERTEILZENTRUM GESCHAFFT!")
			_finish_level()
		elif e.type == "order_done":
			hud.show_banner("LIEFERAUFTRAG: %s" % e.text)
			effects.add_label(Vector2(world.camera_x / World.FP + 320, 200),
					"+%d TRINKGELD" % world.level.orders[e.index].tips, Color("ffd23f"), 14)
		elif e.type == "ko":
			effects.add_label(Vector2(e.x / World.FP, (e.y - e.h) / World.FP - 6), "+%d" % (
					World.TIP_BOSS if e.fighter == (world.boss.id if world.boss else -1) else World.TIP_PER_KO),
					Color("ffd23f"), 8)
		elif e.type == "shipped":
			effects.add_label(Vector2(e.x / World.FP, e.y / World.FP - 40), "AB IN DEN VERSAND!", Color("ffd23f"), 12)
			_shake = maxi(_shake, 4)
		elif e.type == "band_throw":
			effects.add_label(Vector2(e.x / World.FP, e.y / World.FP - 30), "AUFS BAND!", Color("4fb3d9"), 10)
		elif e.type == "arm":
			effects.add_label(Vector2(e.x / World.FP, (e.y - e.h) / World.FP - 10), "SORTIERT!", Color("e0b040"), 10)
			effects.add_hit(Vector2(e.x / World.FP, (e.y - e.h) / World.FP + 20), 3)
		elif e.type == "drop_in":
			effects.add_label(Vector2(e.x / World.FP, World.FLOOR_MIN_Y / World.FP - 120), "!", Color("e04848"), 20)
		elif e.type == "team_throw":
			effects.add_label(Vector2(e.x / World.FP, (e.y - e.h) / World.FP - 8), "TEAMWURF!", Color("4fb3d9"))
	effects.advance()
	_sync_views()


func _join(slot: int) -> void:
	heroes[slot] = HERO
	world.add_player(slot, progress.build_hero(HERO))
	hud.levels[slot] = progress.level_of(HERO)


## Level geschafft: Erfahrung und Trinkgeld verbuchen, Ergebnis zeigen.
func _finish_level() -> void:
	if _results_shown:
		return
	_results_shown = true
	var res := progress.award(world, heroes)
	progress.save()
	hud.show_results(res, progress.tips)


func _process(_delta: float) -> void:
	if _shake > 0:
		_shake -= 1
		var amp := 1 + _shake / 4
		_shake_offset = Vector2(randi_range(-amp, amp), randi_range(-amp, amp))
	else:
		_shake_offset = Vector2.ZERO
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
			_reset()
		KEY_F6:
			# Boss sofort rufen (zum Testen)
			if world.boss == null:
				world.spawn_boss(world.camera_x + World.VIEW_W - 100 * World.FP, World.FLOOR_MIN_Y + 50 * World.FP)
