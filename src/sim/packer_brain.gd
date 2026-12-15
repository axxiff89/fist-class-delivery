class_name PackerBrain
extends RefCounted
## KI des Grund-Gegners "Packer".
##
## Die KI drückt dieselben Tasten wie ein Spieler (InputBits), damit Gegner
## exakt dieselben Regeln für Bewegung und Angriffe nutzen.
## Ablauf: Warten/Kreisen -> Token holen -> Anlaufen -> Zuschlagen -> Pause.

enum Mode { WAIT, APPROACH, STRIKE, RECOVER }

## Abstand zur Zielmitte, aus dem der Packer zuschlägt (px).
const STRIKE_RANGE := 36
## Toleranzen beim Anlaufen (px).
const ALIGN_X := 6
const ALIGN_Y := 3
## Wie lange er ein Token höchstens hält, ohne zuzuschlagen.
const APPROACH_TIMEOUT := 240
## Ab dieser Entfernung (px) bewirbt er sich um ein Token.
const ENGAGE_RANGE := 170

var fighter: Fighter
var mode: Mode = Mode.WAIT
var timer: int = 0
var cooldown: int = 30
## Warteposition relativ zum Ziel (px), wird regelmäßig neu gewürfelt.
var wait_dx: int = 100
var wait_dy: int = 0
var reroll_timer: int = 0


func _init(f: Fighter) -> void:
	fighter = f


func think(world: World) -> int:
	var f := fighter
	f.face_override = 0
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

	if cooldown > 0:
		cooldown -= 1
	# Seite, auf der der Packer zum Ziel steht.
	var side := 1 if f.x >= target.x else -1
	f.face_override = -side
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
				bits = _move_to(target.x + side * wait_dx * World.FP, target.y + wait_dy * World.FP, 10)
		Mode.APPROACH:
			timer -= 1
			if timer <= 0:
				_drop_token(world)
				mode = Mode.WAIT
				cooldown = 40
			else:
				var gx := target.x + side * STRIKE_RANGE * World.FP
				if absi(f.x - gx) <= ALIGN_X * World.FP and absi(f.y - target.y) <= ALIGN_Y * World.FP:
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
	acc.append_array(PackedInt64Array([fighter.id, mode, timer, cooldown, wait_dx, wait_dy, reroll_timer]))
