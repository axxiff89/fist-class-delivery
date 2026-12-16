class_name BossBrain
extends EnemyBrain
## KI für Boss Fritz Gabelmann, Lagerleiter, mit seinem Gabelstapler verwachsen.
##
## Phase 1 Gabelstapler: rammt quer über den Bildschirm, wirft Paletten.
##   Gabeln vorne blocken, also von hinten oder von der Seite angreifen.
## Phase 2 Hochregal: oben im Regal, lässt Kisten auf Spieler fallen und ruft
##   Packer. Kisten lassen sich auf ihn zurückschlagen.
## Phase 3 Zu Fuß: Stapler explodiert, Fritz wird schnell und aggressiv.
##
## Wechsel bei 2/3 und 1/3 der Lebensenergie. Angriff = Taste Angriff,
## zweiter Angriff = Taste Spezial (kostet ihn keine Energie).

## Abstand (px), aus dem der Stapler anläuft.
const CHARGE_DISTANCE := 170
const SHELF_MARGIN := 110
const REINFORCE_INTERVAL := 540
const PHASE_CHANGE_INVULN := 70
## Hochregal: Nach so vielen Kisten ohne Treffer macht Fritz Kaffeepause und
## kommt herunter, damit niemand ewig festhängt.
const MISSED_CRATES_FOR_BREAK := 6
const COFFEE_BREAK_TICKS := 300
## Zu Fuß: Wutanfall-Ansturm aus dieser Entfernung (px).
const RAGE_MIN_DISTANCE := 90
const RAGE_MAX_DISTANCE := 260

var phases: Array[FighterData] = []
var reinforcement: FighterData
var phase: int = 1
var action_cd: int = 60
var reinforce_timer: int = 240
var combo_presses: int = 0
var crates_missed: int = 0
var _hp_seen: int = -1


func think(world: World) -> int:
	var f := fighter
	f.face_override = 0
	_check_phase(world)
	if not f.is_alive() or f.state == Fighter.State.DEAD:
		return 0
	var target := world.nearest_player(f)
	if target == null:
		return 0
	if action_cd > 0:
		action_cd -= 1
	var side := 1 if f.x >= target.x else -1
	match phase:
		1:
			return _think_forklift(world, target, side)
		2:
			return _think_shelf(world, target, side)
		_:
			return _think_foot(world, target, side)


func _check_phase(world: World) -> void:
	var f := fighter
	if phases.size() < 3 or not f.is_alive():
		return
	var wanted := 1
	if f.hp <= f.data.max_hp / 3:
		wanted = 3
	elif f.hp <= f.data.max_hp * 2 / 3:
		wanted = 2
	if wanted <= phase:
		return
	phase = wanted
	f.set_data(phases[phase - 1])
	f.attack = null
	f.vx = 0
	f.vy = 0
	f.invuln_timer = PHASE_CHANGE_INVULN
	f._set_state(Fighter.State.IDLE)
	action_cd = 90
	world.events.append({"type": "boss_phase", "phase": phase, "x": f.x, "y": f.y,
		"h": f.h + f.data.body_height * World.FP / 2, "fighter": f.id})


func _busy() -> bool:
	return not fighter.is_actionable()


func _think_forklift(world: World, target: Fighter, side: int) -> int:
	var f := fighter
	if _busy():
		f.face_override = f.facing
		return 0
	f.face_override = -side
	var aligned := absi(f.y - target.y) <= 4 * World.FP
	var dist := absi(f.x - target.x) / World.FP
	if action_cd == 0 and not (f.prev_input & (InputBits.ATTACK | InputBits.SPECIAL)):
		if aligned and dist >= 90:
			action_cd = world.rng.range_i(80, 120)
			return InputBits.ATTACK  # Rammen
		if dist < 150:
			action_cd = world.rng.range_i(70, 110)
			return InputBits.SPECIAL  # Palette werfen
	# In Position fahren: gleiche Tiefe, etwas Abstand zum Anlauf
	return _move_to(target.x + side * CHARGE_DISTANCE * World.FP, target.y, 8)


func _think_shelf(world: World, target: Fighter, side: int) -> int:
	var f := fighter
	reinforce_timer -= 1
	if reinforce_timer <= 0:
		reinforce_timer = REINFORCE_INTERVAL
		if reinforcement != null and world.enemy_count() < 4:
			for s in [-1, 1]:
				var ex := world.camera_x - 30 * World.FP if s < 0 else world.camera_x + World.VIEW_W + 30 * World.FP
				var ey := world.rng.range_i(World.FLOOR_MIN_Y / World.FP + 20, World.FLOOR_MAX_Y / World.FP) * World.FP
				world.spawn_enemy(reinforcement, ex, ey)
			world.events.append({"type": "reinforce", "x": f.x, "y": f.y, "h": f.h + f.data.body_height * World.FP,
				"fighter": f.id})
	# Getroffen (zurückgeschlagene Kiste)? Dann zählt es von vorn.
	if _hp_seen >= 0 and f.hp < _hp_seen:
		crates_missed = 0
	_hp_seen = f.hp
	if f.grounded_timer > 0:
		f.face_override = -side
		return 0  # Kaffeepause: steht unten und schlürft
	if crates_missed >= MISSED_CRATES_FOR_BREAK:
		crates_missed = 0
		f.grounded_timer = COFFEE_BREAK_TICKS
		world.events.append({"type": "coffee_break", "x": f.x, "y": f.y,
			"h": f.h + f.data.body_height * World.FP, "fighter": f.id})
		return 0
	if _busy():
		f.face_override = f.facing
		return 0
	f.face_override = -side
	# Oben im Regal an der Hallenwand, auf der vom Spieler abgewandten Seite
	var shelf_x := world.camera_x + World.VIEW_W - SHELF_MARGIN * World.FP
	if target.x > world.camera_x + World.VIEW_W / 2:
		shelf_x = world.camera_x + SHELF_MARGIN * World.FP
	var at_shelf := absi(f.x - shelf_x) <= 12 * World.FP and f.y <= World.FLOOR_MIN_Y + 4 * World.FP
	if action_cd == 0 and at_shelf and not (f.prev_input & InputBits.SPECIAL):
		action_cd = world.rng.range_i(55, 85)
		crates_missed += 1
		return InputBits.SPECIAL  # Kiste fallen lassen
	return _move_to(shelf_x, World.FLOOR_MIN_Y, 6)


func _think_foot(world: World, target: Fighter, side: int) -> int:
	var f := fighter
	if f.state == Fighter.State.ATTACK:
		f.face_override = f.facing
		# Combo durchziehen: alle paar Frames erneut drücken
		if combo_presses > 0 and not (f.prev_input & InputBits.ATTACK) and f.attack_frame >= 4:
			combo_presses -= 1
			return InputBits.ATTACK
		return 0
	if _busy():
		return 0
	f.face_override = -side
	var dist := absi(f.x - target.x) / World.FP
	if f.data.special != null and action_cd == 0 and dist >= RAGE_MIN_DISTANCE and dist <= RAGE_MAX_DISTANCE \
			and absi(f.y - target.y) <= 6 * World.FP and not (f.prev_input & InputBits.SPECIAL) \
			and world.rng.range_i(0, 99) < 40:
		action_cd = world.rng.range_i(90, 130)
		world.events.append({"type": "rage", "x": f.x, "y": f.y, "h": f.data.body_height * World.FP,
			"fighter": f.id})
		return InputBits.SPECIAL  # Wutanfall-Ansturm
	var gx := target.x + side * f.data.ai_strike_range * World.FP
	var close := absi(f.x - gx) <= 8 * World.FP and absi(f.y - target.y) <= 4 * World.FP
	if close and action_cd == 0 and not (f.prev_input & InputBits.ATTACK):
		action_cd = world.rng.range_i(30, 55)
		combo_presses = 2
		return InputBits.ATTACK
	return _move_to(gx, target.y, 6)


func checksum_into(acc: PackedInt64Array) -> void:
	acc.append_array(PackedInt64Array([fighter.id, phase, action_cd, reinforce_timer, combo_presses,
		crates_missed, _hp_seen]))
