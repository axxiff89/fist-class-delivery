@tool
class_name SpriteSheetData
extends Resource
## Pixel-Art-Sprite-Sheet einer Figur und welche Animation zu welchem
## Simulationszustand gehört. Wird von tools/generate_data.gd aus der
## JSON-Datei neben dem Sheet erzeugt (tools/sprites/make_*.py).

@export var texture: Texture2D
@export var frame_size: Vector2i = Vector2i(96, 96)
@export var columns: int = 10
## Fußpunkt im Einzelbild (liegt auf der Figurenposition).
@export var origin: Vector2i = Vector2i(48, 92)
## Name -> [erstes Bild, Anzahl, Bilder pro Sekunde]. Bei 1 Bild/s steuert
## der Zustand das Bild (z. B. Anlauf/Treffer/Erholung eines Angriffs).
@export var anims: Dictionary = {}
## Angriffs-ID -> Animation. Fehlt sie, gilt "attack" bzw. "air".
@export var attack_anims: Dictionary = {}
## Die drei Kostümfarben im Sheet (hell, mittel, dunkel), die der
## Paletten-Shader austauscht.
@export var swap_colors: PackedColorArray = PackedColorArray()

## Um den Scheitelpunkt eines Sprungs (|vh| darunter) das mittlere Bild.
const APEX_VH := 400


func region(frame: int) -> Rect2:
	return Rect2(Vector2((frame % columns) * frame_size.x, (frame / columns) * frame_size.y), frame_size)


func has_anim(anim: StringName) -> bool:
	return anims.has(anim)


func anim_length(anim: StringName) -> int:
	return int(anims[anim][1]) if anims.has(anim) else 0


## Bild Nummer index der Animation (wird auf die Länge begrenzt).
func frame_at(anim: StringName, index: int) -> int:
	var a: Array = anims.get(anim, anims.get(&"idle", [0, 1, 1]))
	return int(a[0]) + clampi(index, 0, int(a[1]) - 1)


## Laufende Animation: Bild nach vergangenen Ticks (60 pro Sekunde).
func frame_loop(anim: StringName, ticks: int) -> int:
	var a: Array = anims.get(anim, anims.get(&"idle", [0, 1, 1]))
	return int(a[0]) + (ticks * int(a[2]) / 60) % int(a[1])


## Welches Bild zeigt diese Figur gerade?
func frame_for(f: Fighter) -> int:
	match f.state:
		Fighter.State.IDLE:
			if f.grounded_timer > 0 and has_anim(&"break"):
				return frame_loop(&"break", f.state_age)  # Fritz' Kaffeepause
			return frame_loop(&"idle", f.state_age)
		Fighter.State.WALK:
			return frame_loop(&"walk", f.state_age)
		Fighter.State.JUMP:
			if anim_length(&"jump") >= 3:  # Absprung, Scheitel, Fall
				return frame_at(&"jump", 0 if f.vh > APEX_VH else (1 if f.vh > -APEX_VH else 2))
			return frame_at(&"jump", 0 if f.vh > 0 else 1)
		Fighter.State.ATTACK, Fighter.State.AIR_ATTACK:
			return _attack_frame(f)
		Fighter.State.LAND, Fighter.State.RECOVER, Fighter.State.REVIVE:
			return frame_at(&"land", 0 if f.state_age < 4 else 1)
		Fighter.State.BLOCK:
			if has_anim(&"block"):
				return frame_at(&"block", 0)
			return frame_at(&"hurt", 0 if f.state_age < 5 else 1)
		Fighter.State.HITSTUN:
			return frame_at(&"hurt", 0 if f.state_age < 5 else 1)
		Fighter.State.GRABBED:
			return frame_at(&"hurt", (f.state_age / 6) % 2)
		Fighter.State.LAUNCHED:
			return frame_at(&"launched", 0 if f.vh > 0 else 1)
		Fighter.State.KNOCKDOWN, Fighter.State.DEAD, Fighter.State.DOWNED, Fighter.State.CARRIED:
			return frame_at(&"down", 0)
		Fighter.State.GETUP:
			return frame_at(&"getup", 0 if f.state_age < f.data.getup_frames / 2 else 1)
		Fighter.State.DODGE:
			# Eintauchen, Ausweichen, Aufrichten
			var ph := 0 if f.state_age < 3 else (1 if f.state_age < f.data.dodge_frames - 5 else 2)
			return frame_at(&"dodge", ph)
		Fighter.State.GRAB, Fighter.State.TEAM_CARRY:
			return frame_at(&"grab", 0)
		Fighter.State.TAUNT, Fighter.State.HIGH_FIVE:
			return frame_loop(&"taunt", f.state_age)
	return frame_at(&"idle", 0)


func attack_anim(f: Fighter) -> StringName:
	var fallback := &"air" if f.state == Fighter.State.AIR_ATTACK else &"attack"
	if f.attack == null:
		return fallback
	var anim: StringName = attack_anims.get(f.attack.id, fallback)
	return anim if anims.has(anim) else fallback


func _attack_frame(f: Fighter) -> int:
	var anim := attack_anim(f)
	var a: Array = anims.get(anim, [0, 1, 1])
	if int(a[2]) > 1:
		return frame_loop(anim, f.attack_frame)
	if f.attack == null:
		return frame_at(anim, 0)
	return frame_at(anim, attack_phase(f.attack, f.attack_frame, int(a[1])))


## Welches Bild einer Angriffs-Animation mit n Bildern zu diesem Frame passt.
## 3 Bilder: Anlauf, Treffer, Erholung. 5 Bilder: Ausholen, Schwung,
## Treffer, Nachschwung, Erholung.
static func attack_phase(atk: AttackData, frame: int, n: int) -> int:
	var first := atk.first_active_frame()
	if n >= 5:
		if frame < first:
			return 0 if frame < first * 2 / 3 else 1
		var last := first
		for hb in atk.hitboxes:
			last = maxi(last, hb.frame_end)
		if frame <= last:
			return 2
		return 3 if frame < last + 1 + (atk.total_frames - last - 1) / 2 else 4
	var phase := 0
	if frame >= first:
		phase = 1 if atk.is_active(frame) or n < 3 else 2
	return phase
