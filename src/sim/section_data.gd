@tool
class_name SectionData
extends Resource
## Ein Abschnitt eines Levels: Weg zur Arena, dann Kampf mit festen Wellen.
##
## Die Arena ist der letzte Bildschirm des Abschnitts. Erreicht die Kamera
## sie, bleibt sie stehen, bis alle Wellen besiegt sind.

@export var title: String = "Abschnitt"
## Aussehen der Kulisse (dock, conveyor, sorting, elevator, yard).
@export var kind: StringName = &"dock"
## Länge in Pixeln, mindestens eine Bildschirmbreite (640).
@export var length: int = 640
@export var waves: Array[WaveData] = []
## Gegenstände, die in der Arena dieses Abschnitts herumliegen.
@export var items: Array[ItemData] = []

@export_group("Förderband")
## px/Tick, negativ = nach links. 0 = kein Band.
@export var conveyor_speed: float = 0.0
## Tiefenbereich des Bands in Pixeln.
@export var conveyor_y0: int = 0
@export var conveyor_y1: int = 0

@export_group("Greifarme")
@export var arms: int = 0
## Ticks zwischen zwei Griffen eines Arms.
@export var arm_interval: int = 200
## Treffer, den ein zupackender Arm auslöst.
@export var arm_attack: AttackData
