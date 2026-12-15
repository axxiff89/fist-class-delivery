class_name InputRouter
extends RefCounted
## Liest Tastatur und bis zu 4 Controller und macht daraus InputBits je Slot.
##
## Beitreten: Auf einem noch freien Gerät Angriff oder Sprung drücken.
## Die Tastatur zählt als ein Gerät.
##
## Belegung Tastatur: WASD/Pfeile laufen, J Angriff, K/Leertaste Sprung,
## L Ausweichen, I Spezial, O Spott/Koop. Super = I + K.
## Belegung Controller (Xbox-Namen): Stick/Steuerkreuz laufen, X Angriff,
## A Sprung, B Ausweichen, Y Spezial, RB Spott/Koop. Super = Y + A.

const KEYBOARD := -1
const NONE := -2
const STICK_DEADZONE := 0.5

## Gerät je Slot: KEYBOARD, eine Joypad-ID oder NONE.
var slot_device: Array[int] = [NONE, NONE, NONE, NONE]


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
	if _key(KEY_A) or _key(KEY_LEFT):
		b |= InputBits.LEFT
	if _key(KEY_D) or _key(KEY_RIGHT):
		b |= InputBits.RIGHT
	if _key(KEY_W) or _key(KEY_UP):
		b |= InputBits.UP
	if _key(KEY_S) or _key(KEY_DOWN):
		b |= InputBits.DOWN
	if _key(KEY_J):
		b |= InputBits.ATTACK
	if _key(KEY_K) or _key(KEY_SPACE):
		b |= InputBits.JUMP
	if _key(KEY_L):
		b |= InputBits.DODGE
	if _key(KEY_I):
		b |= InputBits.SPECIAL
	if _key(KEY_O):
		b |= InputBits.TAUNT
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
	if Input.is_joy_button_pressed(device, JOY_BUTTON_X):
		b |= InputBits.ATTACK
	if Input.is_joy_button_pressed(device, JOY_BUTTON_A):
		b |= InputBits.JUMP
	if Input.is_joy_button_pressed(device, JOY_BUTTON_B):
		b |= InputBits.DODGE
	if Input.is_joy_button_pressed(device, JOY_BUTTON_Y):
		b |= InputBits.SPECIAL
	if Input.is_joy_button_pressed(device, JOY_BUTTON_RIGHT_SHOULDER):
		b |= InputBits.TAUNT
	return b


func device_name(slot: int) -> String:
	var device := slot_device[slot]
	if device == KEYBOARD:
		return "Tastatur"
	if device == NONE:
		return "-"
	return "Controller %d" % (device + 1)


static func _key(k: Key) -> bool:
	return Input.is_physical_key_pressed(k)
