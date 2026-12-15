@tool
class_name LevelUpData
extends Resource
## Was ein Held bei einem Stufenaufstieg bekommt.

@export var level: int = 2
## Text für die Anzeige ("+20 Lebensenergie").
@export var text: String = ""
@export var max_hp_bonus: int = 0
## Schaltet den zweiten Spezialangriff frei (Spezial + oben).
@export var special_up: AttackData
## Neue Gesamtzahl an Super-Segmenten (0 = unverändert).
@export var super_segments: int = 0
