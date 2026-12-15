class_name Fighter
extends RefCounted
## Eine Figur in der Simulation (Held oder Gegner).
##
## Positionen und Geschwindigkeiten sind Ganzzahlen in Subpixeln
## (World.FP Subpixel = 1 Pixel). So rechnet jede Maschine exakt gleich,
## was später Rollback-Netcode ermöglicht.
##   x = links/rechts, y = Tiefe (Bodenposition), h = Höhe über dem Boden.

enum State { IDLE, WALK, JUMP, ATTACK, AIR_ATTACK, LAND, HITSTUN, LAUNCHED, KNOCKDOWN, GETUP, DEAD }

## Wie lange eine Taste gepuffert bleibt (in Frames ohne Hitstop).
const BUFFER_FRAMES := 8
## Wie lange die Trefferzählung nach dem letzten Treffer weiterläuft.
const COMBO_TIMEOUT := 90
## Landung nach Sprung bzw. Luftangriff.
const LAND_FRAMES := 4
const AIR_ATTACK_LAND_FRAMES := 7
## Mit jedem Treffer in der Luft fällt das Ziel schneller (Prozent pro Treffer).
const JUGGLE_GRAVITY_PERCENT := 15
## Kleiner Hüpfer, wenn ein Ziel in der Luft ohne eigenen Hochwurf getroffen wird.
const AIR_POP := 2.6
const GROUND_KNOCKDOWN_POP := 2.2

var id: int = 0
## 0 = Spieler, 1 = Gegner. Treffer nur zwischen verschiedenen Teams.
var team: int = 0
## Spieler-Slot 0-3, -1 bei Gegnern.
var slot: int = -1
var data: FighterData

var x: int = 0
var y: int = 0
var h: int = 0
var vx: int = 0
var vy: int = 0
var vh: int = 0
var facing: int = 1

var state: State = State.IDLE
## Zähler, dessen Bedeutung vom Zustand abhängt (Restframes).
var state_timer: int = 0
## Frames seit Eintritt in den aktuellen Zustand (für Darstellung).
var state_age: int = 0
var hp: int = 100

var attack: AttackData
var attack_frame: int = 0
## Ziele, die der laufende Angriff schon getroffen hat.
var hit_ids: Array[int] = []
var air_attack_used: bool = false

var hitstop: int = 0
var juggle: int = 0
var buffer_attack: int = 0
var buffer_jump: int = 0
var input: int = 0
var prev_input: int = 0
## Von der KI gesetzt: Blickrichtung erzwingen (0 = aus).
var face_override: int = 0

var combo_hits: int = 0
var combo_timer: int = 0
## Wurde in diesem Hitstop getroffen (für den weißen Treffer-Blitz).
var was_hit: bool = false

# In Festkomma umgerechnete Werte aus data.
var _walk_x: int
var _walk_y: int
var _air_x: int
var _jump_v: int
var _gravity: int


func _init(p_id: int, p_team: int, p_data: FighterData, p_x: int, p_y: int) -> void:
	id = p_id
	team = p_team
	data = p_data
	x = p_x
	y = p_y
	hp = data.max_hp
	_walk_x = World.fp(data.walk_speed_x)
	_walk_y = World.fp(data.walk_speed_y)
	_air_x = World.fp(data.air_speed_x)
	_jump_v = World.fp(data.jump_velocity)
	_gravity = World.fp(data.gravity)


# --- Abfragen ---------------------------------------------------------------

func is_airborne_state() -> bool:
	return state == State.JUMP or state == State.AIR_ATTACK or state == State.LAUNCHED


func is_hittable() -> bool:
	return state != State.KNOCKDOWN and state != State.GETUP and state != State.DEAD


## Kann gerade selbst handeln (laufen, angreifen).
func is_actionable() -> bool:
	return state == State.IDLE or state == State.WALK


func is_attacking() -> bool:
	return state == State.ATTACK or state == State.AIR_ATTACK


func is_alive() -> bool:
	return state != State.DEAD


## Hurtbox als [x0, x1, h0, h1] in Subpixeln.
func hurtbox() -> Array[int]:
	var half := data.body_width * World.FP / 2
	return [x - half, x + half, h, h + data.body_height * World.FP]


## Aktive Hitbox als [x0, x1, h0, h1] in Subpixeln.
func hitbox_rect(hb: HitboxData) -> Array[int]:
	var cx := x + facing * hb.offset_x * World.FP
	var half := hb.width * World.FP / 2
	var h0 := h + hb.offset_h * World.FP
	return [cx - half, cx + half, h0, h0 + hb.height * World.FP]


# --- Simulation -------------------------------------------------------------

func step(world: World) -> void:
	var pressed := input & ~prev_input
	prev_input = input
	if pressed & InputBits.ATTACK:
		buffer_attack = BUFFER_FRAMES
	if pressed & InputBits.JUMP:
		buffer_jump = BUFFER_FRAMES

	# Im Hitstop steht die Figur komplett still, auch der Puffer altert nicht.
	if hitstop > 0:
		hitstop -= 1
		return
	was_hit = false

	if combo_timer > 0:
		combo_timer -= 1
		if combo_timer == 0:
			combo_hits = 0

	state_age += 1
	match state:
		State.IDLE, State.WALK:
			_step_ground()
		State.ATTACK:
			_step_attack()
		State.JUMP:
			_step_jump()
		State.AIR_ATTACK:
			_step_air_attack()
		State.LAND:
			_count_down_to_idle()
		State.HITSTUN:
			vx = vx * 7 / 8
			_count_down_to_idle()
		State.LAUNCHED:
			pass
		State.KNOCKDOWN:
			vx = vx * 3 / 4
			state_timer -= 1
			if state_timer <= 0:
				if hp <= 0 and team != 0:
					_set_state(State.DEAD)
				else:
					if hp <= 0:
						hp = data.max_hp  # Prototyp: Spieler stehen mit voller Energie wieder auf.
					_set_state(State.GETUP)
					state_timer = data.getup_frames
		State.GETUP:
			_count_down_to_idle()
		State.DEAD:
			pass

	if buffer_attack > 0:
		buffer_attack -= 1
	if buffer_jump > 0:
		buffer_jump -= 1

	_apply_motion(world)


func _step_ground() -> void:
	if face_override != 0:
		facing = face_override
	var dx := InputBits.dir_x(input)
	var dy := InputBits.dir_y(input)
	if buffer_jump > 0:
		buffer_jump = 0
		_start_jump(dx, dy)
		return
	if buffer_attack > 0 and data.combo_start:
		buffer_attack = 0
		if dx != 0 and face_override == 0:
			facing = dx
		start_attack(data.combo_start)
		return
	vx = dx * _walk_x
	vy = dy * _walk_y
	if dx != 0 and face_override == 0:
		facing = dx
	var moving := dx != 0 or dy != 0
	var wanted := State.WALK if moving else State.IDLE
	if state != wanted:
		_set_state(wanted)


func _step_attack() -> void:
	attack_frame += 1
	if attack_frame >= attack.cancel_start and buffer_attack > 0:
		var follow := _pick_next(attack)
		if follow:
			buffer_attack = 0
			start_attack(follow)
			return
	if attack_frame >= attack.total_frames:
		attack = null
		_set_state(State.IDLE)
		return
	vx = facing * World.fp(attack.move_x) if attack_frame < attack.move_frames else 0
	vy = 0


func _pick_next(current: AttackData) -> AttackData:
	var forward := InputBits.dir_x(input) * facing
	var dy := InputBits.dir_y(input)
	if dy < 0 and current.next_up:
		return current.next_up
	if dy > 0 and current.next_down:
		return current.next_down
	if forward > 0 and current.next_forward:
		return current.next_forward
	return current.next


func _step_jump() -> void:
	var dx := InputBits.dir_x(input)
	if dx != 0:
		vx = dx * _air_x
		facing = dx
	if buffer_attack > 0 and not air_attack_used and data.air_attack:
		buffer_attack = 0
		air_attack_used = true
		start_attack(data.air_attack)


func _step_air_attack() -> void:
	attack_frame += 1
	if attack_frame >= attack.total_frames:
		attack = null
		_set_state(State.JUMP)


func _count_down_to_idle() -> void:
	state_timer -= 1
	if state_timer <= 0:
		vx = 0
		vy = 0
		_set_state(State.IDLE)


func start_attack(a: AttackData) -> void:
	attack = a
	attack_frame = 0
	hit_ids.clear()
	if a.is_air:
		_set_state(State.AIR_ATTACK)
	else:
		_set_state(State.ATTACK)
		vx = facing * World.fp(a.move_x) if a.move_frames > 0 else 0
		vy = 0


func _start_jump(dx: int, dy: int) -> void:
	_set_state(State.JUMP)
	air_attack_used = false
	vh = _jump_v
	vx = dx * _air_x
	vy = dy * _walk_y
	if dx != 0:
		facing = dx


func _set_state(s: State) -> void:
	state = s
	state_age = 0


func _apply_motion(world: World) -> void:
	x += vx
	y += vy
	if is_airborne_state() or h > 0:
		h += vh
		var g := _gravity
		if state == State.LAUNCHED:
			g += _gravity * juggle * JUGGLE_GRAVITY_PERCENT / 100
		vh -= g
		if h <= 0 and vh <= 0:
			h = 0
			vh = 0
			_on_land()
	world.clamp_fighter(self)


func _on_land() -> void:
	match state:
		State.JUMP:
			vx = 0
			vy = 0
			_set_state(State.LAND)
			state_timer = LAND_FRAMES
		State.AIR_ATTACK:
			attack = null
			vx = 0
			vy = 0
			_set_state(State.LAND)
			state_timer = AIR_ATTACK_LAND_FRAMES
		State.LAUNCHED:
			vx = vx / 2
			vy = 0
			juggle = 0
			_set_state(State.KNOCKDOWN)
			state_timer = data.knockdown_frames


## Wird von World aufgerufen, wenn ein Angriff dieses Ziel trifft.
func take_hit(attacker: Fighter, a: AttackData) -> void:
	hp = maxi(0, hp - a.damage)
	hitstop = a.hitstop
	was_hit = true
	attack = null
	buffer_attack = 0
	buffer_jump = 0
	var dir := attacker.facing
	facing = -dir
	var airborne := h > 0 or state == State.LAUNCHED
	if a.knockdown or airborne or a.knockback_h > 0.0 or hp == 0:
		if airborne:
			juggle += 1
		var lift := World.fp(a.knockback_h)
		if lift == 0:
			lift = World.fp(AIR_POP if airborne else GROUND_KNOCKDOWN_POP)
		elif lift < 0 and not airborne:
			lift = World.fp(GROUND_KNOCKDOWN_POP)  # Schmetterer am Boden: einfach umfallen
		vh = lift
		vx = dir * World.fp(a.knockback_x)
		vy = 0
		_set_state(State.LAUNCHED)
	else:
		vx = dir * World.fp(a.knockback_x)
		vy = 0
		_set_state(State.HITSTUN)
		state_timer = a.hitstun


func checksum_into(acc: PackedInt64Array) -> void:
	acc.append_array(PackedInt64Array([id, team, x, y, h, vx, vy, vh, facing, state, state_timer, hp,
		attack_frame, hitstop, juggle, buffer_attack, buffer_jump, combo_hits]))
