@tool
class_name HitboxData
extends Resource
## Eine Trefferzone eines Angriffs, aktiv in einem Frame-Bereich.
##
## Alle Maße in Pixeln, relativ zur Figur: offset_x zeigt in Blickrichtung,
## offset_h ist die Unterkante über dem Boden (bzw. über der aktuellen Höhe
## der Figur, damit Luftangriffe mitwandern).

## Erster aktiver Frame (0 = Startframe des Angriffs).
@export var frame_start: int = 3
## Letzter aktiver Frame (einschließlich).
@export var frame_end: int = 5
## Abstand der Zonenmitte zur Figurmitte in Blickrichtung.
@export var offset_x: int = 20
## Unterkante der Zone über dem Boden.
@export var offset_h: int = 40
@export var width: int = 28
@export var height: int = 18
## Halbe Breite des Tiefenbands. Ein Treffer zählt nur, wenn der Tiefenabstand
## höchstens depth + body_depth des Ziels beträgt.
@export var depth: int = 8


func is_active(frame: int) -> bool:
	return frame >= frame_start and frame <= frame_end
