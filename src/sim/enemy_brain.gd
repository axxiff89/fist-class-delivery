class_name EnemyBrain
extends RefCounted
## Nahkampf-KI für Gegner (Packer, Kundenservice-Bot, ...).
##
## Unterschiede zwischen Gegnertypen kommen aus FighterData (Schlagweite,
## Drehverzögerung), nicht aus eigenem Code. Die KI drückt dieselben Tasten wie ein Spieler (InputBits), damit Gegner
## exakt dieselben Regeln für Bewegung und Angriffe nutzen.
## Ablauf: Warten/Kreisen -> Token holen -> Anlaufen -> Zuschlagen -> Pause.

enum Mode { WAIT, APPROACH, STRIKE, RECOVER }

## Toleranzen beim Anlaufen (px).
const ALIGN_X := 6
const ALIGN_Y := 3
## Wie lange er ein Token höchstens hält, ohne zuzuschlagen.
const APPROACH_TIMEOUT := 240
## Ab dieser Entfernung (px) bewirbt er sich um ein Token.
const ENGAGE_RANGE := 170
## Angriffs- und Warteplätze liegen mindestens so weit im Bild (px).
const EDGE_PX := 28

var fighter: Fighter
var mode: Mode = Mode.WAIT
var timer: int = 0
var cooldown: int = 30
## Warteposition relativ zum Ziel (px), wird regelmäßig neu gewürfelt.
var wait_dx: int = 100
var wait_dy: int = 0
var reroll_timer: int = 0
## Blickrichtung, die die KI vorgibt. Dreht sich mit Verzögerung (ai_turn_delay).
var facing_dir: int = -1
var turn_timer: int = 0


func _init(f: Fighter) -> void:
	fighter = f
	facing_dir = f.facing


func think(world: World) -> int:
	var f := fighter
	f.face_override = 0
	if f.state == Fighter.State.BLOCK:
		f.face_override = facing_dir
		return 0
	if not f.is_alive():
		_drop_token(world)
		return 0
	# Getroffen oder am Boden: Token abgeben, danach kurz durchatmen.
	if f.state in [Fighter.State.HITSTUN, Fighter.State.LAUNCHED, Fighter.State.KNOCKDOWN, Fighter.State.GETUP, Fighter.State.GRABBED]:
		if mode == Mode.APPROACH or mode == Mode.STRIKE:
			_drop_token(world)
			mode = Mode.RECOVER
			cooldown = world.rng.range_i(40, 80)
		return 0

	var target := world.nearest_player(f)
	if target == null:
		_drop_token(world)
		mode = Mode.WAIT
		return 0
	if f.data.ai_role == 1:
		return _think_support(world, target)

	if cooldown > 0:
		cooldown -= 1
	# Seite, auf der der Gegner zum Ziel steht.
	var side := 1 if f.x >= target.x else -1
	_turn_towards(-side)
	f.face_override = facing_dir
	var strike_range := f.data.ai_strike_range
	var bits := 0

	match mode:
		Mode.WAIT, Mode.RECOVER:
			var dist := absi(f.x - target.x) / World.FP
			if cooldown == 0 and dist <= ENGAGE_RANGE and world.tokens.try_acquire(f.id):
				mode = Mode.APPROACH
				timer = APPROACH_TIMEOUT
			else:
				reroll_timer -= 1
				if reroll_timer <= 0:
					reroll_timer = world.rng.range_i(60, 120)
					wait_dx = world.rng.range_i(85, 130)
					wait_dy = world.rng.range_i(-30, 30)
				bits = _move_to(_on_screen(world, target.x + side * wait_dx * World.FP),
						target.y + wait_dy * World.FP, 10)
		Mode.APPROACH:
			timer -= 1
			if timer <= 0:
				_drop_token(world)
				mode = Mode.WAIT
				cooldown = 40
			else:
				var gx := _strike_x(world, target, side, strike_range)
				if absi(f.x - gx) <= ALIGN_X * World.FP and absi(f.y - target.y) <= ALIGN_Y * World.FP \
						and facing_dir == -side:
					if f.is_actionable() and not (f.prev_input & InputBits.ATTACK):
						bits |= InputBits.ATTACK
						mode = Mode.STRIKE
				else:
					bits = _move_to(gx, target.y, ALIGN_X - 2)
		Mode.STRIKE:
			# Warten, bis der Schlag ausgeführt und beendet ist.
			if f.is_actionable() and f.buffer_attack == 0:
				_drop_token(world)
				mode = Mode.RECOVER
				cooldown = world.rng.range_i(50, 110)
	return bits


## Unterstützer (Upselling-Verkäufer): hält Abstand, flieht vor Spielern und
## verstärkt Kollegen, statt selbst anzugreifen. Braucht kein Token.
func _think_support(world: World, target: Fighter) -> int:
	var f := fighter
	if cooldown > 0:
		cooldown -= 1
	var side := 1 if f.x >= target.x else -1
	var dist := absi(f.x - target.x) / World.FP
	if f.state == Fighter.State.ATTACK:
		f.face_override = facing_dir
		return 0
	var cast := f.data.combo_start
	if dist < f.data.ai_flee_range:
		# Flucht: weg vom Spieler, beim Bildrand in der Tiefe ausweichen
		var flee_x := target.x + side * (f.data.ai_keep_distance + 60) * World.FP
		var dodge_y := target.y - signi(target.y - f.y) * 60 * World.FP
		facing_dir = side
		f.face_override = facing_dir
		mode = Mode.WAIT
		return _move_to(flee_x, dodge_y, 4)
	_turn_towards(-side)
	f.face_override = facing_dir
	if cooldown == 0 and cast != null and world.has_buff_target(f, cast) \
			and f.is_actionable() and not (f.prev_input & InputBits.ATTACK):
		cooldown = world.rng.range_i(240, 330)
		return InputBits.ATTACK
	reroll_timer -= 1
	if reroll_timer <= 0:
		reroll_timer = world.rng.range_i(90, 150)
		wait_dy = world.rng.range_i(-40, 40)
	return _move_to(target.x + side * f.data.ai_keep_distance * World.FP, target.y + wait_dy * World.FP, 10)


## Angriffsplatz neben dem Ziel, immer im Bild. Liegt er draußen, rückt der
## Gegner etwas näher heran; wird es dafür zu eng, geht er auf die andere Seite.
func _strike_x(world: World, target: Fighter, side: int, range_px: int) -> int:
	var gx := target.x + side * range_px * World.FP
	var clamped := _on_screen(world, gx)
	if clamped == gx or absi(clamped - target.x) >= range_px * World.FP * 2 / 3:
		return clamped
	var other := _on_screen(world, target.x - side * range_px * World.FP)
	if absi(other - target.x) > absi(clamped - target.x):
		return other
	return clamped


func _on_screen(world: World, x: int) -> int:
	return clampi(x, world.camera_x + EDGE_PX * World.FP, world.camera_x + World.VIEW_W - EDGE_PX * World.FP)


## Langsame Gegner (z. B. der Bot mit Schild) drehen sich verzögert um.
## So kann man hinter sie laufen.
func _turn_towards(dir: int) -> void:
	if dir == facing_dir:
		turn_timer = 0
		return
	turn_timer += 1
	if turn_timer > fighter.data.ai_turn_delay:
		facing_dir = dir
		turn_timer = 0


func _move_to(gx: int, gy: int, deadzone_px: int) -> int:
	var bits := 0
	var dz := deadzone_px * World.FP
	if fighter.x < gx - dz:
		bits |= InputBits.RIGHT
	elif fighter.x > gx + dz:
		bits |= InputBits.LEFT
	var dzy := mini(deadzone_px, ALIGN_Y) * World.FP
	if fighter.y < gy - dzy:
		bits |= InputBits.DOWN
	elif fighter.y > gy + dzy:
		bits |= InputBits.UP
	return bits


func _drop_token(world: World) -> void:
	world.tokens.release(fighter.id)


func checksum_into(acc: PackedInt64Array) -> void:
	acc.append_array(PackedInt64Array([fighter.id, mode, timer, cooldown, wait_dx, wait_dy, reroll_timer,
		facing_dir, turn_timer]))
