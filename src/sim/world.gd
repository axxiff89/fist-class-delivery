class_name World
extends RefCounted
## Die komplette Kampfsimulation, unabhängig von Szenen und Grafik.
##
## Ein Aufruf von tick() rechnet genau 1/60 Sekunde. Gleicher Seed + gleiche
## Eingaben = exakt gleicher Zustand (siehe checksum()). Das ist die Basis
## für Replays und späteren Rollback-Netcode.

## Subpixel pro Pixel (Festkomma).
const FP := 256
const MAX_PLAYERS := 4

const VIEW_W := 640 * FP
const LEVEL_W := 1920 * FP
## Begehbarer Boden (Tiefe) in Bildschirmpixeln.
const FLOOR_MIN_Y := 228 * FP
const FLOOR_MAX_Y := 350 * FP
## Abstand der Spieler zum Bildrand.
const SCREEN_MARGIN := 14 * FP
## Gegner dürfen etwas außerhalb des Levels stehen (Auftritt von der Seite).
const ENEMY_MARGIN := 80 * FP
const DEAD_REMOVE_FRAMES := 50
## Mindestabstand zwischen Gegnern (Breite, Tiefe), sonst schieben sie sich weg.
const SEPARATION_X := 22 * FP
const SEPARATION_Y := 8 * FP
const WAVE_DELAY := 90
## Zeitlupe nach einer Parade: so viele Ticks, davon wird nur jeder zweite simuliert.
const PARRY_SLOWMO := 36
## Zusätzliche Tiefen-Toleranz (px), wenn ein geworfener Gegner andere trifft.
const THROWN_DEPTH_BONUS := 6
## Greifen: maximaler Spalt (px) zwischen den Körpern und Tiefenabstand.
const GRAB_GAP := 4
const GRAB_DEPTH := 6
## Koop-Taste: Reichweite zum Mitspieler (Spalt in px) und Tiefe.
const COOP_GAP := 14
const COOP_DEPTH := 12
## So lange nach dem eigenen Spott zählt der Spott des Partners als High-Five.
const HIGH_FIVE_WINDOW := 20

## Level: Pause zwischen "Abschnitt geschafft" und dem Weiterlaufen.
const SECTION_CLEAR_DELAY := 60
## Höhe, aus der Gegner im Lastenaufzug herunterspringen.
const DROP_IN_HEIGHT := 240
## Liegende Gegner, die das Band an den linken Bildrand trägt, sind "versandt".
const SHIP_EDGE := 24 * FP

enum LevelPhase { NONE, ADVANCE, FIGHT, CLEAR, COMPLETE }

## Trinkgeld pro K.o. (Boss extra).
## Leben pro Spieler (inklusive dem aktuellen) und nach dem Weitermachen.
const START_LIVES := 3
## Unverwundbar nach einem verbrauchten Leben.
const RESPAWN_INVULN := 90
## Ergebnis von on_player_down.
enum Down { GET_UP, WAIT, OUT }

## Koop-Skalierung: Gegner bekommen je weiterem Spieler so viel Prozent
## Lebensenergie dazu, der Boss etwas mehr.
const ENEMY_HP_PER_PLAYER := 40
const BOSS_HP_PER_PLAYER := 60
## Solo-Hilfe: weniger Schaden und höchstens so viele Gegner je Welle.
const SOLO_DAMAGE_PERCENT := 80
const SOLO_MAX_WAVE := 3

const TIP_PER_KO := 2
## Gegenstände: so nah (x/Tiefe) muss man stehen, um aufzuheben.
const ITEM_PICK_X := 18 * FP
const ITEM_PICK_Y := 8 * FP
const ITEM_PICKUP_FRAMES := 8
const ITEM_GRAVITY := 64
## Doppelpack: zwei Helden treffen dasselbe Ziel kurz nacheinander.
const TEAM_HIT_WINDOW := 20
const TEAM_HIT_COOLDOWN := 30
const TEAM_HIT_METER := 6
## Ab so vielen Treffern in der Luft gibt es eine Jonglage-Meldung.
const JUGGLE_SHOW := 3
## Nur bei diesen Zählern eine Meldung, sonst stapeln sich die Texte.
const JUGGLE_MILESTONES := [3, 5, 8, 12, 20]
const TIP_BOSS := 50

var tick_count: int = 0
var rng: DetRng
var tokens := AttackTokens.new()
var fighters: Array[Fighter] = []
var players: Array[Fighter] = [null, null, null, null]
var brains: Array[EnemyBrain] = []
var projectiles: Array[Projectile] = []
var items: Array[Item] = []
## Hausverbesserungen (vor dem Start gesetzt, siehe Progress.apply_upgrades)
var extra_lives: int = 0
var bonus_item: ItemData
var item_bonus_uses: int = 0
var meter_percent: int = 100
var drop_bonus: int = 0
var start_meter_percent: int = 0
## Linker Bildrand in Subpixeln.
var camera_x: int = 0
## Restdauer der Zeitlupe (Ticks).
var slowmo_timer: int = 0

## Gegnerwellen (für das Test-Level).
var wave_enemy: FighterData
## Weitere Gegnertypen: Eintrag k kommt ab Welle k + 2 dazu,
## anfangs einer, alle zwei Wellen einer mehr (max. 2).
var wave_extras: Array[FighterData] = []
var waves_enabled: bool = false
var wave_number: int = 0
## Boss: erscheint als Welle boss_wave, Phasen-Daten in Reihenfolge.
var boss_phases: Array[FighterData] = []
var boss_wave: int = 5
var boss: Fighter
var boss_defeated: bool = false
var wave_timer: int = WAVE_DELAY

## Level-Modus (statt endloser Wellen): Abschnitte mit festen Wellen.
var level: LevelData
var level_w: int = LEVEL_W
var level_phase: LevelPhase = LevelPhase.NONE
var section_index: int = -1
## Nächste Welle im aktuellen Abschnitt.
var section_wave: int = 0
var arms: Array[GrabArm] = []
var level_complete: bool = false
## Alle Spieler ohne Leben: Lieferung gescheitert (bis zum Weitermachen).
var game_over: bool = false
## So oft wurde in diesem Level weitergemacht (halbiert das Trinkgeld).
var continues: int = 0

## Statistik je Spieler-Slot (bleibt, auch wenn der Spieler geht).
var stats: Array[PlayerStats] = [null, null, null, null]
## Lieferaufträge des Levels: erledigt ja/nein.
var orders_done: Array[bool] = []
## damage_taken je Slot beim Betreten des Abschnitts.
var _section_damage: Array[int] = [0, 0, 0, 0]
## Modifikator "Zerbrechliche Ware".
var modifier_fragile: bool = false

## Ereignisse des letzten Ticks für die Darstellung (Treffer, Wackeln).
## Nicht Teil des Spielzustands.
var events: Array[Dictionary] = []

var _next_id: int = 1


static func fp(pixels_per_tick: float) -> int:
	return roundi(pixels_per_tick * FP)


func _init(seed_value: int = 1) -> void:
	rng = DetRng.new(seed_value)


func add_player(slot: int, data: FighterData) -> Fighter:
	assert(slot >= 0 and slot < MAX_PLAYERS)
	var px := camera_x + (80 + slot * 36) * FP
	var py := FLOOR_MIN_Y + (30 + slot * 18) * FP
	var f := Fighter.new(_next_id, 0, data, px, py)
	_next_id += 1
	f.slot = slot
	f.fragile = modifier_fragile
	f.lives = START_LIVES + extra_lives
	f.meter_percent = meter_percent
	if start_meter_percent > 0 and data.super_attack != null:
		f.super_meter = Fighter.SUPER_MAX * start_meter_percent / 100
	players[slot] = f
	if stats[slot] == null:
		stats[slot] = PlayerStats.new()
	_section_damage[slot] = f.damage_taken
	fighters.append(f)
	tokens.set_player_count(player_count())
	_update_solo_help()
	return f


## Allein bekommt der Spieler weniger Schaden.
func _update_solo_help() -> void:
	var solo := player_count() == 1
	for p in players:
		if p != null:
			p.damage_taken_percent = SOLO_DAMAGE_PERCENT if solo else 100


## Lebensenergie-Prozent für neue Gegner bei der aktuellen Spielerzahl.
func enemy_hp_percent(per_player: int) -> int:
	return 100 + per_player * maxi(player_count() - 1, 0)


func spawn_enemy(data: FighterData, px: int, py: int) -> Fighter:
	var f := Fighter.new(_next_id, 1, data, px, py)
	_next_id += 1
	f.fragile = modifier_fragile
	f.scale_hp(enemy_hp_percent(ENEMY_HP_PER_PLAYER))
	f.facing = -1 if px > camera_x + VIEW_W / 2 else 1
	fighters.append(f)
	brains.append(EnemyBrain.new(f))
	return f


func player_count() -> int:
	var n := 0
	for p in players:
		if p != null:
			n += 1
	return n


func enemy_count() -> int:
	var n := 0
	for f in fighters:
		if f.team != 0 and f.is_alive():
			n += 1
	return n


## inputs: eine Bitmaske je Spieler-Slot (InputBits).
func tick(inputs: Array) -> void:
	events.clear()
	if game_over:
		return  # Alles steht still, bis weitergemacht wird.
	tick_count += 1
	for slot in MAX_PLAYERS:
		var p := players[slot]
		if p != null:
			p.input = inputs[slot] if slot < inputs.size() else 0
	for b in brains:
		b.fighter.input = b.think(self)
	for f in fighters:
		f.latch_input()
	# In der Zeitlupe wird nur jeder zweite Tick simuliert. Eingaben werden
	# trotzdem jeden Tick gepuffert.
	var skip := false
	if slowmo_timer > 0:
		slowmo_timer -= 1
		skip = slowmo_timer % 2 == 1
	if not skip:
		# Wer gerade geworfen fliegt: für "aufs Band geworfen".
		var flying := {}
		for f in fighters:
			if f.thrown_by != null and f.team != 0:
				flying[f.id] = f.thrown_by.id
		for f in fighters:
			f.step(self)
		_apply_conveyor(flying)
		_step_arms()
		for f in fighters:
			f.sync_carried()
		_resolve_coop()
		_separate_enemies()
		_step_items()
		_step_projectiles()
		_resolve_hits()
		_resolve_thrown()
		_resolve_projectiles()
	_update_camera()
	_cleanup()
	if level != null:
		_update_level()
	elif waves_enabled:
		_update_waves()


func _resolve_hits() -> void:
	# Erst alle Treffer sammeln, dann anwenden: So können sich zwei Figuren
	# im selben Frame gegenseitig treffen, unabhängig von der Reihenfolge.
	var hits: Array = []
	for a in fighters:
		if not a.is_attacking() or a.attack == null:
			continue
		for hb in a.attack.hitboxes:
			if not hb.is_active(a.attack_frame):
				continue
			var r := a.hitbox_rect(hb)
			if a.team == 0:
				_reflect_projectiles(a, hb, r)
			for t in fighters:
				if t.team == a.team or a.hit_ids.has(t.id):
					continue
				var parry := t.is_parrying()
				if not parry and not t.is_hittable():
					continue
				if absi(t.y - a.y) > (hb.depth + t.data.body_depth) * FP:
					continue
				var hurt := t.hurtbox()
				if r[0] < hurt[1] and hurt[0] < r[1] and r[2] < hurt[3] and hurt[2] < r[3]:
					a.hit_ids.append(t.id)
					hits.append([a, t, a.attack, parry])
	for hit in hits:
		var a: Fighter = hit[0]
		var t: Fighter = hit[1]
		var atk: AttackData = hit[2]
		if hit[3]:
			if not a.is_attacking() or a.attack != atk:
				continue  # Angriff wurde im selben Tick schon abgebrochen
			_apply_parry(t, a)
			continue
		if not t.is_hittable():
			continue
		if t.can_guard_against(a, atk):
			t.block(a)
			a.hitstop = maxi(a.hitstop, Fighter.BLOCK_HITSTOP)
			events.append({"type": "block", "x": t.x, "y": t.y,
				"h": t.h + t.data.body_height * FP / 2, "target": t.id, "facing": t.facing})
			continue
		var dir := 0
		if atk.radial_knockback:
			dir = 1 if t.x >= a.x else -1
		t.take_hit(a, atk, dir)
		a.hitstop = maxi(a.hitstop, atk.hitstop)
		register_hit(a, t, atk)


## Boss Fritz Gabelmann. Seine KI wechselt die Phasen anhand der Lebensenergie.
func spawn_boss(px: int, py: int) -> Fighter:
	var f := Fighter.new(_next_id, 1, boss_phases[0], px, py)
	_next_id += 1
	f.fragile = modifier_fragile
	f.scale_hp(enemy_hp_percent(BOSS_HP_PER_PLAYER))
	f.facing = -1
	fighters.append(f)
	var brain := BossBrain.new(f)
	brain.phases = boss_phases
	brain.reinforcement = wave_enemy
	brains.append(brain)
	boss = f
	boss_defeated = false
	events.append({"type": "boss_intro", "x": f.x, "y": f.y, "h": f.data.body_height * FP, "fighter": f.id})
	return f


func spawn_projectile(f: Fighter, a: AttackData) -> Projectile:
	var p := Projectile.new()
	p.id = _next_id
	_next_id += 1
	p.team = f.team
	p.owner_id = f.id
	p.x = f.x + f.facing * a.projectile_offset_x * FP
	p.y = f.y
	p.h = f.h + a.projectile_offset_h * FP
	if a.projectile_at_target:
		var target := nearest_player(f)
		if target != null:
			p.x = target.x
			p.y = target.y
		p.h = a.projectile_offset_h * FP
	p.vx = f.facing * fp(a.projectile_vx)
	p.vh = fp(a.projectile_vh)
	p.gravity = fp(a.projectile_gravity)
	p.size = a.projectile_size
	p.impact = a.projectile_impact
	p.reflect_impact = a.projectile_reflect
	p.reflectable = a.projectile_reflectable
	projectiles.append(p)
	return p


## Premium-Upgrade: verstärkt den nächsten unverstärkten Kollegen in Reichweite.
func apply_buff(caster: Fighter, a: AttackData) -> Fighter:
	var best: Fighter = null
	var best_d := 0
	for f in fighters:
		if f == caster or f.team != caster.team or not f.is_alive() or f.buff_timer > 0:
			continue
		if f.data.ai_role != 0:
			continue
		var d := absi(f.x - caster.x) + absi(f.y - caster.y)
		if d > a.buff_range * FP:
			continue
		if best == null or d < best_d:
			best = f
			best_d = d
	if best != null:
		best.buff_timer = a.buff_duration
		events.append({"type": "buff", "x": best.x, "y": best.y, "h": best.h + best.data.body_height * FP,
			"caster": caster.id, "target": best.id})
	return best


## Gibt es einen Kollegen, den `caster` verstärken könnte?
func has_buff_target(caster: Fighter, a: AttackData) -> bool:
	for f in fighters:
		if f == caster or f.team != caster.team or not f.is_alive() or f.buff_timer > 0 or f.data.ai_role != 0:
			continue
		if absi(f.x - caster.x) + absi(f.y - caster.y) <= a.buff_range * FP:
			return true
	return false


func fighter_by_id(fid: int) -> Fighter:
	for f in fighters:
		if f.id == fid:
			return f
	return null


func _step_projectiles() -> void:
	for p in projectiles:
		p.step()
		if p.h <= 0 and p.vh <= 0:
			p.alive = false
			events.append({"type": "burst", "x": p.x, "y": p.y, "h": 0})
		elif p.x < maxi(-ENEMY_MARGIN, camera_x - 160 * FP) \
				or p.x > mini(level_w + ENEMY_MARGIN, camera_x + VIEW_W + 160 * FP):
			p.alive = false


## Spieler-Angriffe schlagen Geschosse zurück.
func _reflect_projectiles(a: Fighter, hb: HitboxData, r: Array[int]) -> void:
	for p in projectiles:
		if not p.alive or not p.reflectable or p.reflected or p.team == a.team:
			continue
		if absi(p.y - a.y) > (hb.depth + p.size / 2) * FP:
			continue
		var b := p.box()
		if r[0] < b[1] and b[0] < r[1] and r[2] < b[3] and b[2] < r[3]:
			p.reflect(a, fighter_by_id(p.owner_id))
			a.hitstop = maxi(a.hitstop, 4)
			events.append({"type": "reflect", "x": p.x, "y": p.y, "h": p.h, "fighter": a.id})


func _resolve_projectiles() -> void:
	for p in projectiles:
		if not p.alive or p.impact == null:
			continue
		var b := p.box()
		for t in fighters:
			if t.team == p.team or not t.is_hittable():
				continue
			if absi(t.y - p.y) > (p.size / 2 + t.data.body_depth + 2) * FP:
				continue
			var hurt := t.hurtbox()
			if b[0] < hurt[1] and hurt[0] < b[1] and b[2] < hurt[3] and hurt[2] < b[3]:
				var dir := signi(p.vx)
				if dir == 0:
					dir = -t.facing
				t.take_hit(t, p.impact, dir)
				p.alive = false
				# Gutschrift: wer zurückgeschlagen hat, sonst der Werfer (nur Spieler)
				var credit := fighter_by_id(p.reflector_id if p.reflected else p.owner_id)
				if credit != null and credit.team == 0 and credit.team == p.team:
					register_hit(credit, t, p.impact)
				else:
					events.append({"type": "hit", "x": t.x, "y": t.y, "h": t.h + t.data.body_height * FP / 2,
						"strength": p.impact.hitstop, "shake": p.impact.screen_shake, "attacker": 0, "target": t.id,
						"damage": t.last_damage, "dir": dir, "ko": t.hp == 0, "heavy": true, "team": t.team})
				break
	var i := projectiles.size() - 1
	while i >= 0:
		if not projectiles[i].alive:
			projectiles.remove_at(i)
		i -= 1


func _apply_parry(defender: Fighter, attacker: Fighter) -> void:
	if defender.team == 0 and defender.slot >= 0 and stats[defender.slot] != null:
		stats[defender.slot].parries += 1
		_check_orders()
	defender.parry(attacker)
	attacker.get_parried()
	slowmo_timer = PARRY_SLOWMO
	events.append({
		"type": "parry",
		"x": defender.x, "y": defender.y, "h": defender.h + defender.data.body_height * FP * 2 / 3,
		"defender": defender.id, "attacker": attacker.id,
	})


## Zählt einen Treffer für Combo-Zähler und Darstellung.
func register_hit(a: Fighter, t: Fighter, atk: AttackData) -> void:
	if atk.builds_meter:
		a.add_meter(atk.damage)
	a.combo_hits += 1
	a.combo_timer = Fighter.COMBO_TIMEOUT
	if a.team == 0 and a.slot >= 0 and t.team != 0:
		var st := stats[a.slot]
		st.style += mini(a.combo_hits, PlayerStats.STYLE_CAP)
		st.max_combo = maxi(st.max_combo, a.combo_hits)
		t.last_hit_by = a.slot
		_check_team_hit(a, t, atk)
		if t.hp == 0:
			credit_ko(t)
		_check_orders()
	events.append({
		"type": "hit",
		"x": t.x, "y": t.y, "h": t.h + t.data.body_height * FP / 2,
		"strength": atk.hitstop,
		"shake": atk.screen_shake,
		"attacker": a.id, "target": t.id,
		"damage": t.last_damage, "dir": 1 if t.x >= a.x else -1, "ko": t.hp == 0,
		"heavy": atk.knockdown or atk.knockback_h > 0.0, "team": t.team,
	})


## Doppelpack: Trifft ein zweiter Held dasselbe Ziel kurz nach dem ersten,
## gibt es Zusatzschaden und Super-Leiste für beide.
func _check_team_hit(a: Fighter, t: Fighter, atk: AttackData) -> void:
	var prev := t.last_hitter_id
	var recent := tick_count - t.last_hit_tick <= TEAM_HIT_WINDOW
	t.last_hitter_id = a.id
	t.last_hit_tick = tick_count
	if prev == 0 or prev == a.id or not recent or t.hp == 0:
		_check_juggle(a, t)
		return
	if tick_count - t.team_hit_tick < TEAM_HIT_COOLDOWN:
		_check_juggle(a, t)
		return
	var partner := fighter_by_id(prev)
	if partner == null or partner.team != 0:
		_check_juggle(a, t)
		return
	t.team_hit_tick = tick_count
	var bonus := maxi(2, atk.damage / 2)
	var before := t.hp
	t.hp = maxi(0, t.hp - bonus)
	t.damage_taken += before - t.hp
	a.add_meter(TEAM_HIT_METER)
	partner.add_meter(TEAM_HIT_METER)
	if a.slot >= 0 and stats[a.slot] != null:
		stats[a.slot].team_hits += 1
	events.append({"type": "team_hit", "x": t.x, "y": t.y, "h": t.h + t.data.body_height * FP,
		"target": t.id, "a": a.id, "b": partner.id, "damage": before - t.hp})
	_check_juggle(a, t)


func _check_juggle(a: Fighter, t: Fighter) -> void:
	if t.juggle >= JUGGLE_SHOW and t.state == Fighter.State.LAUNCHED:
		if a.slot >= 0 and stats[a.slot] != null:
			stats[a.slot].max_juggle = maxi(stats[a.slot].max_juggle, t.juggle)
		if not t.juggle in JUGGLE_MILESTONES:
			return
		events.append({"type": "juggle", "x": t.x, "y": t.y, "h": t.h + t.data.body_height * FP,
			"count": t.juggle, "target": t.id})


# --- Gegenstände -------------------------------------------------------------------

func spawn_item(d: ItemData, px: int, py: int, ph: int = 0) -> Item:
	var it := Item.new(_next_id, d, px, py, ph)
	_next_id += 1
	if d.uses > 0:
		it.uses += item_bonus_uses
	items.append(it)
	return it


## Freier Gegenstand, auf dem die Figur steht (oder null).
func find_item(f: Fighter) -> Item:
	var best: Item = null
	var best_d := 1 << 30
	for it in items:
		if not it.is_free():
			continue
		var dx := absi(it.x - f.x)
		var dy := absi(it.y - f.y)
		if dx <= ITEM_PICK_X and dy <= ITEM_PICK_Y and dx + dy < best_d:
			best = it
			best_d = dx + dy
	return best


func pick_up(f: Fighter, it: Item) -> void:
	f.vx = 0
	f.vy = 0
	f._set_state(Fighter.State.LAND)
	f.state_timer = ITEM_PICKUP_FRAMES
	if it.data.heal > 0:
		f.hp = mini(f.max_hp, f.hp + it.data.heal)
		it.alive = false
		events.append({"type": "item_eat", "x": f.x, "y": f.y, "h": f.data.body_height * FP,
			"fighter": f.id, "item": it.data.id, "heal": it.data.heal})
		return
	it.holder_id = f.id
	f.held_item = it
	events.append({"type": "item_pickup", "x": f.x, "y": f.y, "h": f.data.body_height * FP,
		"fighter": f.id, "item": it.data.id})


## Geworfen: der Gegenstand fliegt jetzt als Geschoss.
func consume_item(f: Fighter) -> void:
	if f.held_item != null:
		f.held_item.alive = false
		f.held_item = null


## Abgenutzt: zerbricht in der Hand.
func break_item(f: Fighter) -> void:
	if f.held_item == null:
		return
	events.append({"type": "item_break", "x": f.x, "y": f.y, "h": f.h + f.data.body_height * FP / 2,
		"fighter": f.id, "item": f.held_item.data.id})
	consume_item(f)


func _step_items() -> void:
	for it in items:
		if not it.alive:
			continue
		it.age += 1
		if it.holder_id != 0:
			var f := fighter_by_id(it.holder_id)
			if f == null or f.state in [Fighter.State.HITSTUN, Fighter.State.LAUNCHED, Fighter.State.KNOCKDOWN,
					Fighter.State.GRABBED, Fighter.State.DEAD, Fighter.State.DOWNED, Fighter.State.CARRIED]:
				_drop_item(it, f)
				continue
			it.x = f.x
			it.y = f.y
			it.h = f.h
			continue
		if it.h > 0 or it.vh > 0:
			it.h += it.vh
			it.vh -= ITEM_GRAVITY
			if it.h <= 0:
				it.h = 0
				it.vh = 0
	for i in range(items.size() - 1, -1, -1):
		if not items[i].alive:
			items.remove_at(i)


func _drop_item(it: Item, f: Fighter) -> void:
	it.holder_id = 0
	if f != null:
		f.held_item = null
		it.x = f.x
		it.y = f.y
		it.h = f.h
		events.append({"type": "item_drop", "x": f.x, "y": f.y, "h": 0, "fighter": f.id, "item": it.data.id})
	it.vh = fp(1.5)


## Geworfene Figuren treffen beim Fliegen ihre eigenen Teamkollegen.
func _resolve_thrown() -> void:
	for f in fighters:
		if f.thrown_attack == null:
			continue
		if f.state != Fighter.State.LAUNCHED:
			f.thrown_attack = null
			f.thrown_by = null
			continue
		var body := f.hurtbox()
		var dir := signi(f.vx)
		for t in fighters:
			if t == f or t.team != f.thrown_target_team or not t.is_hittable() or f.hit_ids.has(t.id):
				continue
			if absi(t.y - f.y) > (f.data.body_depth + t.data.body_depth + THROWN_DEPTH_BONUS) * FP:
				continue
			var hurt := t.hurtbox()
			if body[0] < hurt[1] and hurt[0] < body[1] and body[2] < hurt[3] and hurt[2] < body[3]:
				f.hit_ids.append(t.id)
				t.take_hit(f, f.thrown_attack, dir if dir != 0 else -f.facing)
				if f.thrown_by != null:
					register_hit(f.thrown_by, t, f.thrown_attack)


## Koop-Taste: Wer gerade zu spotten begonnen hat und neben einem Mitspieler
## steht, belebt ihn wieder, klatscht ab oder hebt ihn hoch.
func _resolve_coop() -> void:
	for a in players:
		if a == null or a.state != Fighter.State.TAUNT or a.state_age != 0:
			continue
		var partner := _coop_partner(a)
		if partner == null:
			continue
		match partner.state:
			Fighter.State.DOWNED:
				a.start_revive(partner)
			Fighter.State.TAUNT:
				if partner.state_age <= HIGH_FIVE_WINDOW:
					a.high_five_with(partner)
					events.append({"type": "high_five", "x": (a.x + partner.x) / 2, "y": a.y,
						"h": a.data.body_height * FP, "a": a.id, "b": partner.id})
			Fighter.State.IDLE, Fighter.State.WALK:
				a.start_carry(partner)


func _coop_partner(a: Fighter) -> Fighter:
	var best: Fighter = null
	var best_rank := 99
	for b in players:
		if b == null or b == a or not b.data.can_coop:
			continue
		if absi(b.y - a.y) > COOP_DEPTH * FP or b.h > 0:
			continue
		var gap := absi(b.x - a.x) - (a.data.body_width + b.data.body_width) * FP / 2
		if gap > COOP_GAP * FP:
			continue
		var rank := 3
		match b.state:
			Fighter.State.DOWNED:
				rank = 0
			Fighter.State.TAUNT:
				rank = 1
			Fighter.State.IDLE, Fighter.State.WALK:
				rank = 2
		if rank < best_rank:
			best = b
			best_rank = rank
	return best if best_rank < 3 else null


## Ein Spieler hat keine Energie mehr.
## - Steht noch ein Mitspieler: liegen bleiben und auf Hilfe warten (WAIT).
## - Liegen alle: Wer noch ein Leben übrig hat, steht mit voller Energie auf
##   (GET_UP, kostet ein Leben), wer keins hat, ist raus (OUT).
## - Steht danach niemand mehr: Game over.
func on_player_down(f: Fighter) -> Down:
	for p in players:
		if p != null and p != f and p.is_standing():
			return Down.WAIT
	var result := Down.OUT
	var anyone := false
	for p in players:
		if p == null or (p != f and p.state != Fighter.State.DOWNED):
			continue
		if p.lives > 1:
			p.lives -= 1
			anyone = true
			events.append({"type": "life_lost", "x": p.x, "y": p.y, "h": p.data.body_height * FP,
				"fighter": p.id, "lives": p.lives})
			if p == f:
				result = Down.GET_UP
			else:
				p.respawn_from_downed()
		else:
			p.lives = 0
			if p != f:
				p.knock_out()
	if not anyone:
		game_over = true
		events.append({"type": "game_over", "x": camera_x + VIEW_W / 2, "y": FLOOR_MIN_Y, "h": 0})
	return result


## Weitermachen nach dem Game over: alle stehen mit vollen Leben wieder auf.
func continue_game() -> void:
	if not game_over:
		return
	game_over = false
	continues += 1
	for p in players:
		if p == null:
			continue
		p.lives = START_LIVES + extra_lives
		if p.state in [Fighter.State.DEAD, Fighter.State.DOWNED, Fighter.State.KNOCKDOWN] or p.hp <= 0:
			p.respawn_from_downed()
	events.append({"type": "continue", "x": camera_x + VIEW_W / 2, "y": FLOOR_MIN_Y, "h": 0})


## Sucht einen Gegner direkt vor `f` (in Laufrichtung dir), der gepackt werden kann.
func find_grab_target(f: Fighter, dir: int) -> Fighter:
	for t in fighters:
		if t.team == f.team or not t.is_grabbable():
			continue
		if absi(t.y - f.y) > GRAB_DEPTH * FP:
			continue
		var gap := (t.x - f.x) * dir - (f.data.body_width + t.data.body_width) * FP / 2
		var reach := (t.x - f.x) * dir
		if reach > 0 and gap <= (GRAB_GAP + f.data.grab_reach) * FP:
			return t
	return null


## Schiebt Gegner, die sich überlappen, sanft auseinander, damit sie nicht
## zu einem Stapel verschmelzen. Reihenfolge fest = deterministisch.
func _separate_enemies() -> void:
	for i in fighters.size():
		var a := fighters[i]
		if a.team == 0 or not a.is_actionable():
			continue
		for j in range(i + 1, fighters.size()):
			var b := fighters[j]
			if b.team == 0 or not b.is_actionable():
				continue
			var dx := b.x - a.x
			if absi(dx) >= SEPARATION_X or absi(b.y - a.y) >= SEPARATION_Y:
				continue
			var push := FP if dx >= 0 else -FP
			if dx == 0:
				push = FP if a.id < b.id else -FP
			a.x -= push
			b.x += push


func clamp_fighter(f: Fighter) -> void:
	f.y = clampi(f.y, FLOOR_MIN_Y, FLOOR_MAX_Y)
	if f.team == 0 or f.data.stay_on_screen:
		f.x = clampi(f.x, camera_x + SCREEN_MARGIN, camera_x + VIEW_W - SCREEN_MARGIN)
	else:
		f.x = clampi(f.x, -ENEMY_MARGIN, level_w + ENEMY_MARGIN)


func _update_camera() -> void:
	var n := 0
	var sum := 0
	for p in players:
		if p != null:
			sum += p.x
			n += 1
	if n == 0:
		return
	var lo := 0
	var hi := level_w - VIEW_W
	if level != null:
		# Nie zurück, und nur bis zur Arena des aktuellen Abschnitts.
		lo = camera_x
		hi = arena_x()
	var target := clampi(sum / n - VIEW_W / 2, lo, maxi(lo, hi))
	camera_x += (target - camera_x) / 8


func nearest_player(from: Fighter) -> Fighter:
	var best: Fighter = null
	var best_d := 0
	for p in players:
		if p == null or not p.is_standing():
			continue
		var d := absi(p.x - from.x) + absi(p.y - from.y) * 2
		if best == null or d < best_d:
			best = p
			best_d = d
	return best


func _cleanup() -> void:
	var i := fighters.size() - 1
	while i >= 0:
		var f := fighters[i]
		if f == boss and f.state == Fighter.State.DEAD and not boss_defeated:
			boss_defeated = true
			events.append({"type": "boss_defeated", "x": f.x, "y": f.y, "h": f.data.body_height * FP, "fighter": f.id})
		if f.team != 0 and f.state == Fighter.State.DEAD and f.state_age >= DEAD_REMOVE_FRAMES:
			if f == boss:
				boss = null
			tokens.release(f.id)
			fighters.remove_at(i)
			for j in range(brains.size() - 1, -1, -1):
				if brains[j].fighter == f:
					brains.remove_at(j)
		i -= 1


func _update_waves() -> void:
	if wave_enemy == null or player_count() == 0 or enemy_count() > 0:
		return
	wave_timer -= 1
	if wave_timer > 0:
		return
	wave_timer = WAVE_DELAY
	wave_number += 1
	if wave_number == boss_wave and not boss_phases.is_empty() and boss == null:
		spawn_boss(camera_x + VIEW_W - 100 * FP, FLOOR_MIN_Y + 50 * FP)
		return
	var count := mini(2 + wave_number, 6)
	for i in count:
		var side := -1 if i % 2 == 0 else 1
		var ex := camera_x - 40 * FP if side < 0 else camera_x + VIEW_W + 40 * FP
		ex += side * rng.range_i(0, 60) * FP
		var ey := rng.range_i(FLOOR_MIN_Y / FP, FLOOR_MAX_Y / FP) * FP
		spawn_enemy(_wave_kind(i), ex, ey)


## Welcher Gegnertyp an Position i der aktuellen Welle erscheint.
func _wave_kind(i: int) -> FighterData:
	var slot := 0
	for k in wave_extras.size():
		var first_wave := k + 2
		if wave_number < first_wave:
			continue
		var n := mini(1 + (wave_number - first_wave) / 2, 2)
		if i < slot + n:
			return wave_extras[k]
		slot += n
	return wave_enemy


# --- Level -------------------------------------------------------------------

func load_level(l: LevelData) -> void:
	level = l
	level_w = maxi(l.total_length() * FP, VIEW_W)
	level_complete = false
	orders_done.clear()
	for o in l.orders:
		orders_done.append(false)
	_enter_section(0)


func current_section() -> SectionData:
	if level == null or section_index < 0 or section_index >= level.sections.size():
		return null
	return level.sections[section_index]


## Linker Rand des Abschnitts i in Subpixeln.
func section_start(i: int) -> int:
	var x := 0
	for k in mini(i, level.sections.size()):
		x += level.sections[k].length * FP
	return x


## Kameraposition der Arena (letzter Bildschirm) des aktuellen Abschnitts.
func arena_x() -> int:
	var s := current_section()
	if s == null:
		return level_w - VIEW_W
	return section_start(section_index) + maxi(s.length * FP - VIEW_W, 0)


func _enter_section(i: int) -> void:
	section_index = i
	for slot in MAX_PLAYERS:
		if players[slot] != null:
			_section_damage[slot] = players[slot].damage_taken
	section_wave = 0
	level_phase = LevelPhase.ADVANCE
	arms.clear()
	var s := current_section()
	# Gegenstände in der Arena verteilen (vorne, mittig, hinten abwechselnd)
	var ax := arena_x()
	var placed: Array[ItemData] = []
	placed.assign(s.items)
	if bonus_item != null:
		placed.append(bonus_item)
	for k in placed.size():
		var ix := ax + VIEW_W * (k + 1) / (placed.size() + 1)
		var iy := FLOOR_MIN_Y + (FLOOR_MAX_Y - FLOOR_MIN_Y) * (1 + (k % 3)) / 4
		spawn_item(placed[k], ix, iy)
	events.append({"type": "section_enter", "index": i, "title": s.title,
		"x": camera_x + VIEW_W / 2, "y": FLOOR_MIN_Y, "h": 0})


func _update_level() -> void:
	var s := current_section()
	if s == null:
		return
	match level_phase:
		LevelPhase.ADVANCE:
			if player_count() > 0 and camera_x >= arena_x() - 8 * FP:
				camera_x = arena_x()
				level_phase = LevelPhase.FIGHT
				wave_timer = s.waves[0].delay if not s.waves.is_empty() else 0
				_setup_arms(s)
				events.append({"type": "fight_start", "index": section_index,
					"x": camera_x + VIEW_W / 2, "y": FLOOR_MIN_Y, "h": 0})
		LevelPhase.FIGHT:
			if player_count() == 0 or enemy_count() > 0:
				return
			if section_wave >= s.waves.size():
				arms.clear()
				_check_no_damage_orders()
				var ev := {"type": "section_clear", "index": section_index,
					"x": camera_x + VIEW_W / 2, "y": FLOOR_MIN_Y, "h": 0}
				if section_index == level.sections.size() - 1:
					level_phase = LevelPhase.COMPLETE
					level_complete = true
					ev.type = "level_complete"
				else:
					level_phase = LevelPhase.CLEAR
					wave_timer = SECTION_CLEAR_DELAY
				events.append(ev)
				return
			wave_timer -= 1
			if wave_timer > 0:
				return
			spawn_wave(s.waves[section_wave])
			section_wave += 1
			if section_wave < s.waves.size():
				wave_timer = s.waves[section_wave].delay
		LevelPhase.CLEAR:
			wave_timer -= 1
			if wave_timer <= 0:
				_enter_section(section_index + 1)


func spawn_wave(wv: WaveData) -> void:
	if wv.boss:
		if boss_phases.is_empty():
			return
		spawn_boss(camera_x + VIEW_W - 100 * FP, FLOOR_MIN_Y + 50 * FP)
		return
	var n := wv.enemies.size()
	if player_count() == 1:
		n = mini(n, SOLO_MAX_WAVE)
	for i in n:
		var ey := rng.range_i(FLOOR_MIN_Y / FP, FLOOR_MAX_Y / FP) * FP
		var ex: int
		if wv.drop_in:
			# Gleichmäßig über das Bild verteilt, mit etwas Zufall
			ex = camera_x + (100 + 440 * i / maxi(n - 1, 1) + rng.range_i(-20, 20)) * FP
			if n == 1:
				ex = camera_x + (320 + rng.range_i(-60, 60)) * FP
		else:
			var side := -1 if i % 2 == 0 else 1
			ex = camera_x - 40 * FP if side < 0 else camera_x + VIEW_W + 40 * FP
			ex += side * rng.range_i(0, 60) * FP
		var f := spawn_enemy(wv.enemies[i], ex, ey)
		if wv.drop_in:
			f.h = DROP_IN_HEIGHT * FP
			events.append({"type": "drop_in", "x": ex, "y": ey, "h": 0, "fighter": f.id})


func _setup_arms(s: SectionData) -> void:
	arms.clear()
	if s.arm_attack == null:
		return
	for i in s.arms:
		var ax := camera_x + VIEW_W * (i + 1) / (s.arms + 1)
		var ay := (FLOOR_MIN_Y + FLOOR_MAX_Y) / 2
		arms.append(GrabArm.new(ax, ay, 90 + i * s.arm_interval / maxi(s.arms, 1), s.arm_interval))


func _step_arms() -> void:
	var s := current_section()
	if s == null or level_phase != LevelPhase.FIGHT:
		return
	for a in arms:
		a.step(self, s.arm_attack)


## Liegt die Figur (am Boden) auf dem Förderband des aktuellen Abschnitts?
func on_conveyor(f: Fighter) -> bool:
	var s := current_section()
	if s == null or s.conveyor_speed == 0.0 or f.h > 0:
		return false
	var x0 := section_start(section_index)
	return f.x >= x0 and f.x <= x0 + s.length * FP \
		and f.y >= s.conveyor_y0 * FP and f.y <= s.conveyor_y1 * FP


func _apply_conveyor(flying: Dictionary) -> void:
	var s := current_section()
	if s == null or s.conveyor_speed == 0.0:
		return
	var speed := fp(s.conveyor_speed)
	for f in fighters:
		if f.state in [Fighter.State.GRABBED, Fighter.State.CARRIED] or f.data.heavy:
			continue
		if not on_conveyor(f):
			continue
		f.x += speed
		clamp_fighter(f)
		if flying.has(f.id) and f.state == Fighter.State.KNOCKDOWN:
			events.append({"type": "band_throw", "x": f.x, "y": f.y, "h": 0, "fighter": f.id, "by": flying[f.id]})
			var thrower := fighter_by_id(flying[f.id])
			if thrower != null and thrower.team == 0 and stats[thrower.slot] != null:
				stats[thrower.slot].band_throws += 1
				_check_orders()
		# Liegende Gegner am linken Bildrand: ab in den Versand
		if f.team != 0 and f.state in [Fighter.State.KNOCKDOWN, Fighter.State.DEAD] \
				and f.x <= camera_x + SHIP_EDGE and not f.shipped:
			f.ship()
			events.append({"type": "shipped", "x": f.x, "y": f.y, "h": 0, "fighter": f.id})
			if f.last_hit_by >= 0 and stats[f.last_hit_by] != null:
				stats[f.last_hit_by].shipped += 1
				credit_ko(f)


# --- Statistik und Lieferaufträge ------------------------------------------

## K.o. dem Spieler gutschreiben, der den Gegner zuletzt getroffen hat.
func credit_ko(t: Fighter) -> void:
	if t.ko_credited or t.last_hit_by < 0 or stats[t.last_hit_by] == null:
		return
	t.ko_credited = true
	var st := stats[t.last_hit_by]
	st.kos += 1
	st.tips += TIP_BOSS if t == boss else TIP_PER_KO
	if t.data.drop_item != null and t.data.drop_percent > 0 and rng.range_i(0, 99) < t.data.drop_percent + drop_bonus:
		spawn_item(t.data.drop_item, t.x, t.y, maxi(t.h, 20 * FP)).vh = fp(2.0)
	events.append({"type": "ko", "x": t.x, "y": t.y, "h": t.data.body_height * FP, "slot": t.last_hit_by, "fighter": t.id})


func _team_sum(field: String) -> int:
	var n := 0
	for st in stats:
		if st != null:
			n += st.get(field)
	return n


func _check_orders() -> void:
	if level == null:
		return
	for i in level.orders.size():
		if orders_done[i]:
			continue
		var o := level.orders[i]
		var done := false
		match o.kind:
			"combo":
				for st in stats:
					if st != null and st.max_combo >= o.target:
						done = true
			"band_throws":
				done = _team_sum("band_throws") >= o.target
			"parries":
				done = _team_sum("parries") >= o.target
		if done:
			_complete_order(i)


func _check_no_damage_orders() -> void:
	if level == null:
		return
	var clean := player_count() > 0
	for slot in MAX_PLAYERS:
		var p := players[slot]
		if p != null and p.damage_taken > _section_damage[slot]:
			clean = false
	for i in level.orders.size():
		if not orders_done[i] and level.orders[i].kind == "no_damage_section" and clean:
			_complete_order(i)


func _complete_order(i: int) -> void:
	orders_done[i] = true
	var o := level.orders[i]
	for st in stats:
		if st != null:
			st.tips += o.tips
	events.append({"type": "order_done", "index": i, "text": o.text,
		"x": camera_x + VIEW_W / 2, "y": FLOOR_MIN_Y, "h": 0})


func orders_completed() -> int:
	var n := 0
	for d in orders_done:
		if d:
			n += 1
	return n


## Prüfsumme über den kompletten Spielzustand (für Determinismus-Tests).
func checksum() -> int:
	var acc := PackedInt64Array([tick_count, rng.state, camera_x, wave_number, wave_timer, slowmo_timer,
		boss.id if boss else 0, 1 if boss_defeated else 0, level_phase, section_index, section_wave,
		1 if level_complete else 0, 1 if modifier_fragile else 0, 1 if game_over else 0, continues])
	for a in arms:
		a.checksum_into(acc)
	for st in stats:
		if st != null:
			st.checksum_into(acc)
	for d in orders_done:
		acc.append(1 if d else 0)
	for f in fighters:
		f.checksum_into(acc)
	for p in projectiles:
		p.checksum_into(acc)
	for it in items:
		it.checksum_into(acc)
	for b in brains:
		b.checksum_into(acc)
	for t in tokens.holders:
		acc.append(t)
	# FNV-1a (32 Bit) über alle Werte, je Wert untere und obere 32 Bit.
	var hsh := 0x811c9dc5
	for v in acc:
		hsh = ((hsh ^ (v & 0xFFFFFFFF)) * 0x01000193) & 0xFFFFFFFF
		hsh = ((hsh ^ ((v >> 32) & 0xFFFFFFFF)) * 0x01000193) & 0xFFFFFFFF
	return hsh
