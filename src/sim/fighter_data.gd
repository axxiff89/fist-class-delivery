@tool
class_name FighterData
extends Resource
## Werte einer Figur (Held oder Gegner). Geschwindigkeiten in px/Tick.

@export var display_name: String = "Figur"
@export var max_hp: int = 100

@export_group("Bewegung")
@export var walk_speed_x: float = 2.0
@export var walk_speed_y: float = 1.25
@export var air_speed_x: float = 2.2
@export var jump_velocity: float = 7.0
@export var gravity: float = 0.45

@export_group("Körper")
## Breite und Höhe der Hurtbox in Pixeln.
@export var body_width: int = 26
@export var body_height: int = 84
## Halbe Tiefe der Hurtbox (Teil des Tiefenbands).
@export var body_depth: int = 5
## Platzhalterfarbe, bis es Sprites gibt.
@export var color: Color = Color(0.85, 0.55, 0.3)

@export_group("Angriffe")
@export var combo_start: AttackData
@export var air_attack: AttackData

@export_group("Zu Boden")
@export var knockdown_frames: int = 36
@export var getup_frames: int = 24
