class_name GrabArm
extends RefCounted
## Greifarm der Sortieranlage: zielt auf eine zufällige Figur (Spieler oder
## Gegner), folgt ihr kurz, bleibt dann stehen und packt zu. Wer dann noch
## unter dem Arm steht, wird hochgerissen und fallen gelassen.

enum Phase { WAIT, AIM, STRIKE }

const AIM_FRAMES := 70
## So lange folgt der Arm dem Ziel, danach bleibt die Markierung stehen.
const TRACK_FRAMES := 40
const STRIKE_FRAMES := 24
const TRACK_SPEED := 8 * World.FP
const REACH_X := 18 * World.FP
const REACH_Y := 12 * World.FP

var x: int = 0
var y: int = 0
var phase: Phase = Phase.WAIT
var timer: int = 0
var target_id: int = 0
var interval: int = 200


func _init(p_x: int, p_y: int, first_delay: int, p_interval: int) -> void:
	x = p_x
	y = p_y
	timer = first_delay
	interval = p_interval


func step(world: World, attack: AttackData) -> void:
	timer -= 1
	match phase:
		Phase.WAIT:
			if timer <= 0:
				var t := _pick_target(world)
				if t == null:
					timer = 30
					return
				target_id = t.id
				phase = Phase.AIM
				timer = AIM_FRAMES
		Phase.AIM:
			var t := world.fighter_by_id(target_id)
			if t != null and timer > AIM_FRAMES - TRACK_FRAMES:
				x += clampi(t.x - x, -TRACK_SPEED, TRACK_SPEED)
				y += clampi(t.y - y, -TRACK_SPEED, TRACK_SPEED)
			if timer <= 0:
				_strike(world, attack)
				phase = Phase.STRIKE
				timer = STRIKE_FRAMES
		Phase.STRIKE:
			if timer <= 0:
				phase = Phase.WAIT
				timer = interval


func _pick_target(world: World) -> Fighter:
	var candidates: Array[Fighter] = []
	for f in world.fighters:
		if f.is_standing() and f.h == 0 and not f.data.heavy \
				and f.x > world.camera_x and f.x < world.camera_x + World.VIEW_W:
			candidates.append(f)
	if candidates.is_empty():
		return null
	return candidates[world.rng.range_i(0, candidates.size() - 1)]


func _strike(world: World, attack: AttackData) -> void:
	for f in world.fighters:
		if not f.is_hittable() or f.h > 0 or f.data.heavy:
			continue
		if absi(f.x - x) <= REACH_X and absi(f.y - y) <= REACH_Y:
			f.take_hit(f, attack, 1 if f.x >= x else -1)
			if f.team != 0 and f.hp == 0:
				world.credit_ko(f)
			world.events.append({"type": "arm", "x": f.x, "y": f.y, "h": f.data.body_height * World.FP, "fighter": f.id})


func checksum_into(acc: PackedInt64Array) -> void:
	acc.append_array(PackedInt64Array([x, y, phase, timer, target_id]))
