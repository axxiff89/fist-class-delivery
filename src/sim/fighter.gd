class_name Fighter
extends RefCounted
## Eine Figur in der Simulation (Held oder Gegner).
##
## Positionen und Geschwindigkeiten sind Ganzzahlen in Subpixeln
## (World.FP Subpixel = 1 Pixel). So rechnet jede Maschine exakt gleich,
## was später Rollback-Netcode ermöglicht.
##   x = links/rechts, y = Tiefe (Bodenposition), h = Höhe über dem Boden.

enum State {
	IDLE, WALK, JUMP, ATTACK, AIR_ATTACK, LAND, HITSTUN, LAUNCHED, KNOCKDOWN, GETUP, DEAD,
	DODGE, GRAB, GRABBED, RECOVER,
	TAUNT, HIGH_FIVE, TEAM_CARRY, CARRIED, REVIVE, DOWNED,
	BLOCK,
}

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

## Parade: so lange taumelt der Angreifer, so lange ist der Parierende geschützt.
const PARRY_STAGGER := 50
const PARRY_INVULN := 24
const PARRY_HITSTOP := 8

## Griff: maximale Haltedauer, Knie-Stöße bis zum automatischen Wurf.
const GRAB_HOLD_FRAMES := 120
const GRAB_MAX_STRIKES := 3
const GRAB_START_DELAY := 6
const THROW_RECOVERY := 16
const GRAB_RELEASE_RECOVERY := 10

## Schild: Einfrieren beider Seiten bei einem geblockten Treffer.
const BLOCK_HITSTOP := 4

## Premium-Upgrade: mehr Schaden (Prozent) und Panzerung gegen leichte Treffer.
const BUFF_DAMAGE_PERCENT := 150
const BUFF_ARMOR_BELOW := 6

## Super-Leiste: Größe eines Segments und Zuwachs.
const SUPER_MAX := 100
const PARRY_METER := 20
## Koop
const HIGH_FIVE_FRAMES := 30
const HIGH_FIVE_METER := 10
const CARRY_MAX_FRAMES := 90
const TEAM_THROW_INVULN := 40
const TEAM_THROW_LAND := 6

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
## Frames seit Eintritt in den aktuellen Zustand.
var state_age: int = 0
var hp: int = 100
var energy: int = 0
var _energy_timer: int = 0
var super_meter: int = 0
## Premium-Upgrade vom Verkäufer (Restdauer in Ticks).
var buff_timer: int = 0

var attack: AttackData
var attack_frame: int = 0
## Ziele, die der laufende Angriff (oder dieser Wurfkörper) schon getroffen hat.
var hit_ids: Array[int] = []
var air_attack_used: bool = false
## Vom Förderband versandt (zählt als K.o.).
var shipped: bool = false
## Slot des Spielers, der zuletzt getroffen hat (für K.o.-Gutschrift), -1 = keiner.
var last_hit_by: int = -1
var ko_credited: bool = false
## Gesamter erlittener Schaden (für "ohne Schaden"-Aufträge).
var damage_taken: int = 0
## Modifikator "Zerbrechliche Ware": jeder Treffer ist tödlich (Boss: dreifach).
var fragile: bool = false

var hitstop: int = 0
## Unverwundbar nach einer Parade.
var invuln_timer: int = 0
var juggle: int = 0
var buffer_attack: int = 0
var buffer_jump: int = 0
var buffer_dodge: int = 0
var buffer_special: int = 0
var buffer_super: int = 0
var buffer_taunt: int = 0
var input: int = 0
var prev_input: int = 0
## Von der KI gesetzt: Blickrichtung erzwingen (0 = aus).
var face_override: int = 0

## Griff
var grab_target: Fighter
var grabbed_by: Fighter
var grab_strikes: int = 0
var grab_cooldown: int = 0
## Wurfkörper: Wer geworfen wurde, trifft beim Fliegen eigene Teamkollegen.
var thrown_attack: AttackData
var thrown_by: Fighter
## Welches Team der Wurfkörper trifft (eigene Kollegen bei Gegnern, Gegner beim Teamwurf).
var thrown_target_team: int = 0
## Landet auf den Füßen statt am Boden (Teamwurf).
var thrown_safe: bool = false

## Koop
var carry_target: Fighter
var carried_by: Fighter
var revive_target: Fighter
## Verbleibende Leben (nur Spieler, inklusive dem aktuellen).
var lives: int = 0
## Flieger bleiben so viele Ticks am Boden (Fritz' Kaffeepause).
var grounded_timer: int = 0
## Schaden des letzten Treffers (nur für die Anzeige der Schadenszahlen).
var last_damage: int = 0
## Gegenstand in der Hand (nur Helden).
var held_item: Item
## Super-Leisten-Aufbau in Prozent (Hausverbesserung Turbo-Hörgerät)
var meter_percent: int = 100
## Für Doppelpack-Treffer: wer zuletzt getroffen hat und wann (Tick).
var last_hitter_id: int = 0
var last_hit_tick: int = -1000
var team_hit_tick: int = -1000
## Lebensenergie in Prozent der FighterData (Koop-Skalierung der Gegner).
var hp_percent: int = 100
## Volle Lebensenergie inklusive Skalierung.
var max_hp: int = 0
## Eingehender Schaden in Prozent (Solo-Hilfe für Spieler).
var damage_taken_percent: int = 100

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
	x = p_x
	y = p_y
	set_data(p_data)
	hp = max_hp
	energy = data.max_energy


## Tauscht die Werte der Figur aus (z. B. beim Phasenwechsel des Bosses).
## Lebensenergie bleibt erhalten.
## Lebensenergie auf percent % der Grundwerte setzen und auffüllen.
func scale_hp(percent: int) -> void:
	hp_percent = percent
	max_hp = data.max_hp * hp_percent / 100
	hp = max_hp


func set_data(p_data: FighterData) -> void:
	data = p_data
	max_hp = data.max_hp * hp_percent / 100
	_walk_x = World.fp(data.walk_speed_x)
	_walk_y = World.fp(data.walk_speed_y)
	_air_x = World.fp(data.air_speed_x)
	_jump_v = World.fp(data.jump_velocity)
	_gravity = World.fp(data.gravity)


# --- Abfragen ---------------------------------------------------------------

func is_airborne_state() -> bool:
	return state == State.JUMP or state == State.AIR_ATTACK or state == State.LAUNCHED


## Kann von Angriffen getroffen werden (Paraden prüft World vorher extra).
func is_hittable() -> bool:
	if state == State.KNOCKDOWN or state == State.GETUP or state == State.DEAD:
		return false
	if state == State.DOWNED or state == State.CARRIED:
		return false
	if invuln_timer > 0:
		return false
	if state == State.DODGE and state_age < data.dodge_invuln_frames:
		return false
	if is_attacking() and attack != null and attack_frame < attack.invuln_frames:
		return false
	return true


## Dash wurde gerade erst gestartet: Ein Treffer jetzt wird zur Parade.
func is_parrying() -> bool:
	return state == State.DODGE and state_age < data.parry_window


## Kann gerade selbst handeln (laufen, angreifen).
func is_actionable() -> bool:
	return state == State.IDLE or state == State.WALK


func is_attacking() -> bool:
	return state == State.ATTACK or state == State.AIR_ATTACK


func is_alive() -> bool:
	return state != State.DEAD


## Steht noch im Spiel (nicht besiegt und nicht am Boden liegend).
func is_standing() -> bool:
	return state != State.DEAD and state != State.DOWNED


func add_meter(amount: int) -> void:
	if data.super_attack == null:
		return
	if team == 0 and meter_percent != 100 and amount > 0:
		amount = amount * meter_percent / 100
	super_meter = clampi(super_meter + amount, 0, super_cap())


## Größe der ganzen Super-Leiste (Segmente per Level-up).
func super_cap() -> int:
	return SUPER_MAX * maxi(data.super_segments, 1)


## Blockt diesen Angriff mit dem Schild? Nur von vorne, nur im Stehen/Laufen.
func can_guard_against(attacker: Fighter, a: AttackData) -> bool:
	if not data.front_guard or a.guard_break or h > 0:
		return false
	if state != State.IDLE and state != State.WALK and state != State.BLOCK:
		return false
	var from := 1 if attacker.x >= x else -1
	return from == facing


func block(attacker: Fighter) -> void:
	_set_state(State.BLOCK)
	state_timer = data.block_frames
	hitstop = BLOCK_HITSTOP
	vx = -facing * World.fp(1.5)
	vy = 0


## Kann gepackt werden: steht am Boden und greift gerade nicht an.
func is_grabbable() -> bool:
	if data.heavy:
		return false
	return h == 0 and invuln_timer == 0 and (state == State.IDLE or state == State.WALK \
			or state == State.HITSTUN or state == State.BLOCK)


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

## Tastendrücke erkennen und puffern. Läuft jeden Tick, auch im Hitstop und
## in Zeitlupen-Ticks, damit keine Eingabe verloren geht.
func latch_input() -> void:
	var pressed := input & ~prev_input
	prev_input = input
	if pressed & InputBits.ATTACK:
		buffer_attack = BUFFER_FRAMES
	if pressed & InputBits.JUMP:
		buffer_jump = BUFFER_FRAMES
	if pressed & InputBits.DODGE:
		buffer_dodge = BUFFER_FRAMES
	if pressed & InputBits.SPECIAL:
		buffer_special = BUFFER_FRAMES
	if pressed & InputBits.TAUNT:
		buffer_taunt = BUFFER_FRAMES
	# Super = Spezial + Sprung gleichzeitig
	var combo := InputBits.SPECIAL | InputBits.JUMP
	if (pressed & combo) and (input & combo) == combo:
		buffer_super = BUFFER_FRAMES
		buffer_special = 0
		buffer_jump = 0


func step(world: World) -> void:
	# Im Hitstop steht die Figur komplett still, auch der Puffer altert nicht.
	if hitstop > 0:
		hitstop -= 1
		return
	was_hit = false
	if invuln_timer > 0:
		invuln_timer -= 1
	if grounded_timer > 0:
		grounded_timer -= 1
	if buff_timer > 0:
		buff_timer -= 1
	_regen_energy()

	if combo_timer > 0:
		combo_timer -= 1
		if combo_timer == 0:
			combo_hits = 0

	state_age += 1
	match state:
		State.IDLE, State.WALK:
			_step_ground(world)
		State.ATTACK:
			_step_attack(world)
		State.JUMP:
			_step_jump()
		State.AIR_ATTACK:
			_step_air_attack()
		State.LAND, State.RECOVER:
			_count_down_to_idle()
		State.HITSTUN, State.BLOCK:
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
				elif hp <= 0:
					match world.on_player_down(self):
						World.Down.WAIT:
							_set_state(State.DOWNED)
							vx = 0
						World.Down.OUT:
							knock_out()
						_:
							respawn_from_downed()
				else:
					_set_state(State.GETUP)
					state_timer = data.getup_frames
		State.GETUP:
			_count_down_to_idle()
		State.DODGE:
			_step_dodge()
		State.GRAB:
			_step_grab(world)
		State.GRABBED:
			if grabbed_by == null or grabbed_by.state != State.GRAB or grabbed_by.grab_target != self:
				grabbed_by = null
				_set_state(State.IDLE)
		State.TAUNT:
			if state_age == data.taunt_frames - 10:
				add_meter(data.taunt_meter)
			if state_age >= data.taunt_frames:
				_set_state(State.IDLE)
		State.HIGH_FIVE:
			_count_down_to_idle()
		State.TEAM_CARRY:
			_step_carry(world)
		State.CARRIED:
			_step_carried()
		State.REVIVE:
			_step_revive(world)
		State.DOWNED, State.DEAD:
			pass

	if buffer_attack > 0:
		buffer_attack -= 1
	if buffer_jump > 0:
		buffer_jump -= 1
	if buffer_dodge > 0:
		buffer_dodge -= 1
	if buffer_special > 0:
		buffer_special -= 1
	if buffer_super > 0:
		buffer_super -= 1
	if buffer_taunt > 0:
		buffer_taunt -= 1

	if state != State.GRABBED and state != State.CARRIED:
		_apply_motion(world)


func _regen_energy() -> void:
	if energy >= data.max_energy:
		_energy_timer = 0
		return
	_energy_timer += 1
	if _energy_timer >= data.energy_regen_ticks:
		_energy_timer = 0
		energy += 1


func _step_ground(world: World) -> void:
	# Fällt gerade von oben herein (Lastenaufzug): erst landen.
	if h > 0 and not is_flyer():
		vx = 0
		vy = 0
		return
	if face_override != 0:
		facing = face_override
	var dx := InputBits.dir_x(input)
	var dy := InputBits.dir_y(input)
	if buffer_super > 0 and _try_super(world, dx):
		return
	if buffer_jump > 0:
		buffer_jump = 0
		_start_jump(dx, dy)
		return
	if buffer_dodge > 0 and data.can_dodge:
		buffer_dodge = 0
		_start_dodge(dx, dy)
		return
	if buffer_special > 0 and held_item != null and held_item.data.throw_attack != null:
		buffer_special = 0
		if dx != 0 and face_override == 0:
			facing = dx
		start_attack(held_item.data.throw_attack)
		return
	if buffer_special > 0 and _try_special(dx, dy):
		return
	if buffer_attack > 0 and held_item != null and held_item.data.attack != null:
		buffer_attack = 0
		if dx != 0 and face_override == 0:
			facing = dx
		held_item.uses -= 1
		start_attack(held_item.data.attack)
		return
	if buffer_attack > 0 and team == 0 and held_item == null:
		var item := world.find_item(self)
		if item != null:
			buffer_attack = 0
			world.pick_up(self, item)
			return
	if buffer_attack > 0 and data.combo_start:
		buffer_attack = 0
		if dx != 0 and face_override == 0:
			facing = dx
		start_attack(data.combo_start)
		return
	if buffer_taunt > 0 and data.can_coop:
		buffer_taunt = 0
		vx = 0
		vy = 0
		_set_state(State.TAUNT)
		return
	if data.can_grab and dx != 0:
		var target := world.find_grab_target(self, dx)
		if target != null:
			_start_grab(target)
			return
	vx = dx * _walk_x
	vy = dy * _walk_y
	if dx != 0 and face_override == 0:
		facing = dx
	var moving := dx != 0 or dy != 0
	var wanted := State.WALK if moving else State.IDLE
	if state != wanted:
		_set_state(wanted)


func _step_attack(world: World) -> void:
	attack_frame += 1
	if attack_frame == attack.projectile_frame:
		var p := world.spawn_projectile(self, attack)
		if held_item != null and attack == held_item.data.throw_attack:
			p.item = held_item.data
			world.consume_item(self)
	if attack_frame == attack.buff_frame:
		world.apply_buff(self, attack)
	if attack.rehit_interval > 0 and attack_frame % attack.rehit_interval == 0:
		hit_ids.clear()
	if attack_frame >= attack.cancel_start:
		# Abbrechen in Super, Spezial oder Ausweichen, sonst nächste Combo-Stufe.
		if buffer_super > 0 and _try_super(world, 0):
			return
		if buffer_special > 0 and _try_special(0, InputBits.dir_y(input)):
			return
		if buffer_dodge > 0 and data.can_dodge:
			buffer_dodge = 0
			_start_dodge(InputBits.dir_x(input), InputBits.dir_y(input))
			return
		if buffer_attack > 0 and not _item_worn_out():
			var follow := _pick_next(attack)
			if follow:
				buffer_attack = 0
				if held_item != null and _is_item_attack(attack):
					held_item.uses -= 1
				start_attack(follow)
				return
	if attack_frame >= attack.total_frames:
		if attack.auto_next:
			start_attack(attack.auto_next)
			return
		var worn := _item_worn_out()
		attack = null
		_set_state(State.IDLE)
		if worn:
			world.break_item(self)
		return
	var moving := attack_frame >= attack.move_start and attack_frame < attack.move_frames
	vx = facing * World.fp(attack.move_x) if moving else 0
	vy = 0
	if moving and attack.move_zigzag != 0.0:
		var leg := (attack_frame / maxi(attack.zigzag_period, 1)) % 2
		vy = World.fp(attack.move_zigzag) * (1 if leg == 0 else -1)


func _item_worn_out() -> bool:
	return held_item != null and _is_item_attack(attack) and held_item.uses <= 0


## Gehört der Angriff zur Kette des getragenen Gegenstands?
func _is_item_attack(a: AttackData) -> bool:
	if held_item == null or a == null:
		return false
	var cur := held_item.data.attack
	for i in 6:
		if cur == null:
			return false
		if cur == a:
			return true
		cur = cur.next
	return false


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


func _try_special(dx: int, dy: int = 0) -> bool:
	var sp := data.special
	if dy < 0 and data.special_up != null:
		sp = data.special_up
	if sp == null or energy < sp.energy_cost:
		return false
	buffer_special = 0
	buffer_attack = 0
	energy -= sp.energy_cost
	if dx != 0 and face_override == 0:
		facing = dx
	start_attack(sp)
	return true


func _try_super(world: World, dx: int) -> bool:
	var sup := data.super_attack
	buffer_super = 0
	if sup == null or super_meter < SUPER_MAX:
		return false
	super_meter -= SUPER_MAX
	buffer_attack = 0
	buffer_special = 0
	if dx != 0 and face_override == 0:
		facing = dx
	start_attack(sup)
	world.events.append({"type": "super", "x": x, "y": y, "h": h + data.body_height * World.FP, "fighter": id})
	return true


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
		vx = facing * World.fp(a.move_x) if a.move_frames > 0 and a.move_start == 0 else 0
		vy = 0


func _start_jump(dx: int, dy: int) -> void:
	_set_state(State.JUMP)
	air_attack_used = false
	vh = _jump_v
	vx = dx * _air_x
	vy = dy * _walk_y
	if dx != 0:
		facing = dx


# --- Ausweichen und Parieren ------------------------------------------------

## Dash in Stick-Richtung, ohne Richtung nach hinten. Blickrichtung bleibt.
func _start_dodge(dx: int, dy: int) -> void:
	attack = null
	if dx == 0 and dy == 0:
		dx = -facing
	var speed := World.fp(data.dodge_speed)
	vx = dx * speed
	vy = dy * speed / 2
	_set_state(State.DODGE)


func _step_dodge() -> void:
	if state_age >= data.dodge_frames:
		vx = 0
		vy = 0
		_set_state(State.IDLE)
	elif state_age >= data.dodge_invuln_frames:
		vx = vx * 3 / 4
		vy = vy * 3 / 4


## Wird von World aufgerufen, wenn dieser Fighter einen Angriff pariert.
func parry(attacker: Fighter) -> void:
	_set_state(State.IDLE)
	vx = 0
	vy = 0
	invuln_timer = PARRY_INVULN
	hitstop = PARRY_HITSTOP
	facing = 1 if attacker.x >= x else -1
	add_meter(PARRY_METER)
	if data.parry_counter != null:
		start_attack(data.parry_counter)


## Wird von World aufgerufen, wenn der eigene Angriff pariert wurde.
func get_parried() -> void:
	attack = null
	buffer_attack = 0
	_release_grab()
	_set_state(State.HITSTUN)
	state_timer = PARRY_STAGGER
	vx = -facing * World.fp(1.0)
	vy = 0
	hitstop = PARRY_HITSTOP


# --- Greifen und Werfen -----------------------------------------------------

func _start_grab(target: Fighter) -> void:
	attack = null
	vx = 0
	vy = 0
	facing = 1 if target.x >= x else -1
	grab_target = target
	grab_strikes = 0
	grab_cooldown = GRAB_START_DELAY
	buffer_attack = 0
	_set_state(State.GRAB)
	state_timer = GRAB_HOLD_FRAMES
	target._get_grabbed(self)
	_hold_target()


func _get_grabbed(by: Fighter) -> void:
	_release_grab()
	attack = null
	grabbed_by = by
	vx = 0
	vy = 0
	vh = 0
	h = 0
	buffer_attack = 0
	buffer_jump = 0
	facing = -by.facing
	_set_state(State.GRABBED)


func _hold_target() -> void:
	var t := grab_target
	var dist := (data.body_width + t.data.body_width) / 2 - 6
	t.x = x + facing * dist * World.FP
	t.y = y
	t.h = 0
	t.facing = -facing


func _step_grab(world: World) -> void:
	var t := grab_target
	if t == null or t.state != State.GRABBED or t.grabbed_by != self:
		grab_target = null
		_set_state(State.IDLE)
		return
	vx = 0
	vy = 0
	if grab_cooldown > 0:
		grab_cooldown -= 1
	state_timer -= 1
	if state_timer <= 0:
		# Gegner reißt sich los.
		_release_grab()
		t.vx = facing * World.fp(2.0)
		t._set_state(State.HITSTUN)
		t.state_timer = 8
		_set_state(State.RECOVER)
		state_timer = GRAB_RELEASE_RECOVERY
		return
	if grab_cooldown == 0 and buffer_attack > 0:
		buffer_attack = 0
		var forward := InputBits.dir_x(input) * facing
		if (forward != 0 or grab_strikes >= GRAB_MAX_STRIKES) and data.throw_attack:
			if forward < 0:
				facing = -facing  # Wurf nach hinten
			_throw(world)
			return
		if data.grab_strike:
			_grab_strike(world)
			if grab_target == null:
				return  # Knie-Stoß hat ausgeknockt, der Gegner ist schon geworfen.
	_hold_target()


func _grab_strike(world: World) -> void:
	var s := data.grab_strike
	var t := grab_target
	t.last_damage = mini(t.hp, s.damage)
	t.hp = maxi(0, t.hp - s.damage)
	t.hitstop = s.hitstop
	t.was_hit = true
	hitstop = s.hitstop
	grab_strikes += 1
	grab_cooldown = s.total_frames
	state_age = 0
	world.register_hit(self, t, s)
	if t.hp == 0 and data.throw_attack:
		_throw(world)


func _throw(world: World) -> void:
	var thr := data.throw_attack
	var t := grab_target
	grab_target = null
	t.grabbed_by = null
	t.x = x + facing * 12 * World.FP
	t.take_hit(self, thr)
	t.thrown_attack = thr
	t.thrown_by = self
	t.thrown_target_team = t.team
	t.thrown_safe = false
	t.hit_ids.clear()
	hitstop = thr.hitstop
	world.register_hit(self, t, thr)
	_set_state(State.RECOVER)
	state_timer = THROW_RECOVERY


## Lässt einen gepackten Gegner los (z. B. weil man selbst getroffen wird).
func _release_grab() -> void:
	if grab_target != null:
		if grab_target.grabbed_by == self:
			grab_target.grabbed_by = null
		grab_target = null


# --- Koop: High-Five, Teamwurf, Wiederbeleben ------------------------------

## Beide klatschen ab und teilen sich ihre Lebensenergie.
func high_five_with(other: Fighter) -> void:
	var total := hp + other.hp
	hp = mini(max_hp, total / 2)
	other.hp = mini(other.max_hp, total - total / 2)
	for f in [self, other]:
		f.vx = 0
		f.vy = 0
		f._set_state(State.HIGH_FIVE)
		f.state_timer = HIGH_FIVE_FRAMES
		f.add_meter(HIGH_FIVE_METER)
	facing = 1 if other.x >= x else -1
	other.facing = -facing


## Hebt einen Mitspieler über den Kopf.
func start_carry(ally: Fighter) -> void:
	carry_target = ally
	vx = 0
	vy = 0
	_set_state(State.TEAM_CARRY)
	state_timer = CARRY_MAX_FRAMES
	ally._release_grab()
	ally.attack = null
	ally.carried_by = self
	ally.vx = 0
	ally.vy = 0
	ally.vh = 0
	ally.buffer_jump = 0
	ally.buffer_attack = 0
	ally._set_state(State.CARRIED)
	_hold_carried()


func _hold_carried() -> void:
	var t := carry_target
	t.x = x
	t.y = y + World.FP  # knapp davor zeichnen
	t.h = h + (data.body_height - 12) * World.FP
	t.facing = facing


func _step_carry(world: World) -> void:
	var t := carry_target
	if t == null or t.state != State.CARRIED or t.carried_by != self:
		carry_target = null
		_set_state(State.IDLE)
		return
	# Mit Mitspieler auf den Schultern langsam laufen
	var dx := InputBits.dir_x(input)
	var dy := InputBits.dir_y(input)
	vx = dx * _walk_x / 2
	vy = dy * _walk_y / 2
	if dx != 0:
		facing = dx
	state_timer -= 1
	if buffer_attack > 0:
		buffer_attack = 0
		_team_throw(world)
		return
	if state_timer <= 0:
		# Wieder absetzen
		_release_carry()
		t.h = 0
		t.x = x + facing * 20 * World.FP
		t._set_state(State.IDLE)
		_set_state(State.IDLE)
		return
	# Position wird nach der eigenen Bewegung in World nachgezogen.


## Nach der Bewegung aufrufen, damit der Getragene exakt mitwandert.
func sync_carried() -> void:
	if state == State.TEAM_CARRY and carry_target != null:
		_hold_carried()


func _team_throw(world: World) -> void:
	var t := carry_target
	_release_carry()
	t.thrown_attack = data.team_throw_attack
	t.thrown_by = self
	t.thrown_target_team = 1 - team
	t.thrown_safe = true
	t.invuln_timer = TEAM_THROW_INVULN
	t.hit_ids.clear()
	t.juggle = 0
	t.vx = facing * World.fp(data.team_throw_speed)
	t.vh = World.fp(data.team_throw_lift)
	t.vy = 0
	t.facing = facing
	t._set_state(State.LAUNCHED)
	_set_state(State.RECOVER)
	state_timer = THROW_RECOVERY
	world.events.append({"type": "team_throw", "x": x, "y": y, "h": t.h, "fighter": id})


func _step_carried() -> void:
	if carried_by == null or carried_by.state != State.TEAM_CARRY or carried_by.carry_target != self:
		carried_by = null
		_set_state(State.JUMP)  # fällt herunter
		air_attack_used = true
		return
	if buffer_jump > 0:
		# Abspringen
		buffer_jump = 0
		var holder := carried_by
		holder._release_carry()
		_start_jump(InputBits.dir_x(input), InputBits.dir_y(input))


func _release_carry() -> void:
	if carry_target != null:
		if carry_target.carried_by == self:
			carry_target.carried_by = null
		carry_target = null


func start_revive(ally: Fighter) -> void:
	revive_target = ally
	vx = 0
	vy = 0
	_set_state(State.REVIVE)
	state_timer = data.revive_frames


func _step_revive(world: World) -> void:
	var t := revive_target
	if t == null or t.state != State.DOWNED:
		revive_target = null
		_set_state(State.IDLE)
		return
	state_timer -= 1
	if state_timer <= 0:
		t.hp = t.max_hp / 2
		t._set_state(State.GETUP)
		t.state_timer = t.data.getup_frames
		revive_target = null
		_set_state(State.IDLE)
		world.events.append({"type": "revive", "x": t.x, "y": t.y, "h": t.data.body_height * World.FP, "fighter": t.id})


## Steht mit voller Energie wieder auf (verbrauchtes Leben, Weitermachen).
func respawn_from_downed() -> void:
	hp = max_hp
	vx = 0
	_set_state(State.GETUP)
	state_timer = data.getup_frames
	invuln_timer = World.RESPAWN_INVULN


## Spieler ohne Leben: bleibt liegen, bis weitergemacht wird.
func knock_out() -> void:
	hp = 0
	vx = 0
	_set_state(State.DEAD)


# --- Bewegung ---------------------------------------------------------------

## Vom Förderband in den Versand getragen: sofort K.o. und bald weg.
func ship() -> void:
	shipped = true
	hp = 0
	vx = 0
	if state != State.DEAD:
		_set_state(State.DEAD)
	state_age = maxi(state_age, World.DEAD_REMOVE_FRAMES - 20)


func _set_state(s: State) -> void:
	state = s
	state_age = 0


func is_flyer() -> bool:
	return data.hover_height > 0


## Flieger halten ihre Höhe, solange sie nicht abgeschossen wurden.
func _is_hovering() -> bool:
	if not is_flyer() or grounded_timer > 0:
		return false
	return state in [State.IDLE, State.WALK, State.ATTACK, State.HITSTUN, State.BLOCK, State.GETUP]


func _apply_motion(world: World) -> void:
	if _is_hovering():
		x += vx
		y += vy
		var target_h := data.hover_height * World.FP
		h += (target_h - h) / 6
		vh = 0
		world.clamp_fighter(self)
		return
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
			vy = 0
			juggle = 0
			thrown_attack = null
			thrown_by = null
			if thrown_safe:
				# Teamwurf: landet auf den Füßen
				thrown_safe = false
				vx = 0
				_set_state(State.LAND)
				state_timer = TEAM_THROW_LAND
				return
			vx = vx / 2
			_set_state(State.KNOCKDOWN)
			state_timer = data.knockdown_frames


## Wird aufgerufen, wenn ein Angriff dieses Ziel trifft.
## dir = Richtung des Rückstoßes (0 = Blickrichtung des Angreifers).
func take_hit(attacker: Fighter, a: AttackData, dir: int = 0) -> void:
	if dir == 0:
		dir = attacker.facing
	var damage := a.damage
	if attacker != self and attacker.buff_timer > 0:
		damage = damage * BUFF_DAMAGE_PERCENT / 100
	if data.damage_percent < 100 and damage > 0:
		damage = maxi(1, damage * data.damage_percent / 100)
	# Geschosse und Maschinen treffen mit attacker == self
	if attacker == self and data.hazard_damage_percent < 100 and damage > 0:
		damage = maxi(1, damage * data.hazard_damage_percent / 100)
	if damage_taken_percent < 100 and damage > 0:
		damage = maxi(1, damage * damage_taken_percent / 100)
	if fragile and damage > 0:
		damage = damage * 3 if data.heavy else hp
	var before := hp
	hp = maxi(0, hp - damage)
	damage_taken += before - hp
	last_damage = before - hp
	add_meter(damage / 2)
	hitstop = a.hitstop
	was_hit = true
	# Schwergewicht (Boss): nur Schaden, keine Trefferreaktion. Erst der
	# letzte Treffer wirft ihn um.
	if data.heavy and hp > 0:
		return
	# Rüstung während eigener Angriffe (Bruno): leichte Treffer prallen ab.
	if data.attack_armor > 0 and is_attacking() and h == 0 and hp > 0 and not a.knockdown \
			and a.knockback_h <= 0.0 and a.damage < data.attack_armor:
		return
	# Premium-Panzerung: leichte Treffer am Boden unterbrechen nicht.
	if buff_timer > 0 and h == 0 and hp > 0 and not a.knockdown and a.knockback_h <= 0.0 \
			and a.damage < BUFF_ARMOR_BELOW and state != State.LAUNCHED:
		return
	_release_grab()
	_release_carry()
	grabbed_by = null
	revive_target = null
	thrown_safe = false
	attack = null
	buffer_attack = 0
	buffer_jump = 0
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
		attack_frame, hitstop, juggle, buffer_attack, buffer_jump, buffer_dodge, buffer_special,
		combo_hits, energy, invuln_timer, grab_strikes, grab_cooldown,
		grab_target.id if grab_target else 0, 1 if thrown_attack else 0,
		super_meter, buffer_super, buffer_taunt, buff_timer, thrown_target_team, 1 if thrown_safe else 0,
		carry_target.id if carry_target else 0, revive_target.id if revive_target else 0, lives, grounded_timer,
		max_hp, damage_taken_percent, held_item.id if held_item else 0, last_hitter_id, last_hit_tick, team_hit_tick]))
