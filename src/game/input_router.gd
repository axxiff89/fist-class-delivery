class_name InputRouter
extends RefCounted
## Liest Tastatur und bis zu 4 Controller und macht daraus InputBits je Slot.
##
## Beitreten: Auf einem noch freien Gerät Angriff oder Sprung drücken.
## Die Tastatur zählt als ein Gerät.
##
## Standardbelegung Tastatur: WASD/Pfeile laufen, J Angriff, K/Leertaste
## Sprung, L Ausweichen, I Spezial, O Spott/Koop. Super = Spezial + Sprung.
## Controller (Xbox-Namen): Stick/Steuerkreuz laufen, X Angriff, A Sprung,
## B Ausweichen, Y Spezial, RB Spott/Koop. Umbelegbar in den Optionen
## (keys/pad, gespeichert in Progress).

const ACTIONS: Array[StringName] = [&"left", &"right", &"up", &"down", &"attack", &"jump", &"dodge", &"special", &"taunt"]
const ACTION_BITS := {
	&"left": InputBits.LEFT, &"right": InputBits.RIGHT, &"up": InputBits.UP, &"down": InputBits.DOWN,
	&"attack": InputBits.ATTACK, &"jump": InputBits.JUMP, &"dodge": InputBits.DODGE,
	&"special": InputBits.SPECIAL, &"taunt": InputBits.TAUNT,
}
## Erste Taste = Haupttaste (umbelegbar), weitere bleiben als Zweitbelegung.
const DEFAULT_KEYS := {
	&"left": [KEY_A, KEY_LEFT], &"right": [KEY_D, KEY_RIGHT], &"up": [KEY_W, KEY_UP], &"down": [KEY_S, KEY_DOWN],
	&"attack": [KEY_J], &"jump": [KEY_K, KEY_SPACE], &"dodge": [KEY_L], &"special": [KEY_I], &"taunt": [KEY_O],
}
## Controller: Richtungen liegen fest auf Stick und Steuerkreuz.
const DEFAULT_PAD := {
	&"attack": JOY_BUTTON_X, &"jump": JOY_BUTTON_A, &"dodge": JOY_BUTTON_B,
	&"special": JOY_BUTTON_Y, &"taunt": JOY_BUTTON_RIGHT_SHOULDER,
}
## Pause, Menü und Debug-Tasten lassen sich nicht belegen.
const RESERVED_KEYS := [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_F1, KEY_F2, KEY_F3, KEY_F4, KEY_F5, KEY_F6]
const RESERVED_BUTTONS := [JOY_BUTTON_START, JOY_BUTTON_BACK, JOY_BUTTON_GUIDE,
	JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN]
const PAD_NAMES := {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_LEFT_STICK: "LS", JOY_BUTTON_RIGHT_STICK: "RS",
}

const KEYBOARD := -1
const NONE := -2
const STICK_DEADZONE := 0.5

## Gerät je Slot: KEYBOARD, eine Joypad-ID oder NONE.
var slot_device: Array[int] = [NONE, NONE, NONE, NONE]
## Aktion -> Liste von Tasten (physical keycodes)
var keys: Dictionary = default_keys()
## Aktion -> Controller-Knopf
var pad: Dictionary = default_pad()


## Prüft, ob ein freies Gerät beitreten will. Gibt die neuen Slots zurück.
func poll_joins() -> Array[int]:
	var joined: Array[int] = []
	var candidates: Array[int] = [KEYBOARD]
	candidates.append_array(Input.get_connected_joypads())
	for device in candidates:
		if slot_device.has(device):
			continue
		var bits := read_device(device)
		if bits & (InputBits.ATTACK | InputBits.JUMP):
			var slot := slot_device.find(NONE)
			if slot == -1:
				break
			slot_device[slot] = device
			joined.append(slot)
	return joined


## Eingaben aller Slots. Ein abgezogener Controller liefert 0, der Slot bleibt belegt.
func read_all() -> Array[int]:
	var out: Array[int] = [0, 0, 0, 0]
	for slot in 4:
		var device := slot_device[slot]
		if device != NONE:
			out[slot] = read_device(device)
	return out


func read_device(device: int) -> int:
	if device == KEYBOARD:
		return _read_keyboard()
	return _read_joypad(device)


func _read_keyboard() -> int:
	var b := 0
	for action: StringName in keys:
		for k: int in keys[action]:
			if _key(k):
				b |= ACTION_BITS[action]
				break
	return b


func _read_joypad(device: int) -> int:
	if not Input.get_connected_joypads().has(device):
		return 0
	var b := 0
	var ax := Input.get_joy_axis(device, JOY_AXIS_LEFT_X)
	var ay := Input.get_joy_axis(device, JOY_AXIS_LEFT_Y)
	if ax < -STICK_DEADZONE or Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_LEFT):
		b |= InputBits.LEFT
	if ax > STICK_DEADZONE or Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_RIGHT):
		b |= InputBits.RIGHT
	if ay < -STICK_DEADZONE or Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_UP):
		b |= InputBits.UP
	if ay > STICK_DEADZONE or Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_DOWN):
		b |= InputBits.DOWN
	for action: StringName in pad:
		if Input.is_joy_button_pressed(device, pad[action]):
			b |= ACTION_BITS[action]
	return b


# --- Tastenbelegung --------------------------------------------------------------

static func default_keys() -> Dictionary:
	var d := {}
	for a: StringName in DEFAULT_KEYS:
		d[a] = (DEFAULT_KEYS[a] as Array).duplicate()
	return d


static func default_pad() -> Dictionary:
	return DEFAULT_PAD.duplicate()


static func is_direction(action: StringName) -> bool:
	return action in [&"left", &"right", &"up", &"down"]


## Neue Haupttaste für eine Aktion. Gehört die Taste schon einer anderen
## Aktion, bekommt die dafür die bisherige Haupttaste (Tausch).
func bind_key(action: StringName, keycode: int) -> bool:
	if keycode in RESERVED_KEYS or not keys.has(action):
		return false
	var own: Array = keys[action]
	var old: int = own[0]
	if old == keycode:
		return true
	for a: StringName in keys:
		var list: Array = keys[a]
		if a != action and keycode in list:
			list[list.find(keycode)] = old
			keys[a] = _unique(list)
	own.erase(keycode)  # war vielleicht schon Zweitbelegung
	own[0] = keycode
	keys[action] = _unique(own)
	return true


## Neuer Controller-Knopf. Bei Doppelbelegung wird getauscht.
func bind_pad(action: StringName, button: int) -> bool:
	if button in RESERVED_BUTTONS or not pad.has(action):
		return false
	var old: int = pad[action]
	for a: StringName in pad:
		if a != action and pad[a] == button:
			pad[a] = old
	pad[action] = button
	return true


static func _unique(list: Array) -> Array:
	var out := []
	for k in list:
		if not k in out:
			out.append(k)
	return out


static func key_name(keycode: int) -> String:
	match keycode:
		KEY_SPACE:
			return "Leertaste"
		KEY_LEFT:
			return "←"
		KEY_RIGHT:
			return "→"
		KEY_UP:
			return "↑"
		KEY_DOWN:
			return "↓"
	return OS.get_keycode_string(keycode)


## Knopfnamen wie auf dem Xbox-Controller.
static func button_name(button: int) -> String:
	return PAD_NAMES.get(button, "Knopf %d" % button)


func device_name(slot: int) -> String:
	var device := slot_device[slot]
	if device == KEYBOARD:
		return "Tastatur"
	if device == NONE:
		return "-"
	return "Controller %d" % (device + 1)


static func _key(k: Key) -> bool:
	return Input.is_physical_key_pressed(k)
