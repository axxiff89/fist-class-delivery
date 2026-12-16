@tool
class_name ItemData
extends Resource
## Ein Gegenstand, der im Level liegt: Waffe (Rollator, Eilpaket) oder
## Stärkung (Pudding). Aufheben mit Angriff, solange man darauf steht.

@export var id: StringName = &"item"
@export var display_name: String = "Gegenstand"
## Erster Schlag mit dem Gegenstand in der Hand (Kette über next).
@export var attack: AttackData
## Werfen mit Spezial (Geschoss, der Gegenstand ist danach weg).
@export var throw_attack: AttackData
## So viele Schläge hält er, dann geht er kaputt.
@export var uses: int = 5
## > 0: wird beim Aufheben sofort gegessen und heilt so viel Energie.
@export var heal: int = 0
## Größe am Boden in Pixeln (für die Darstellung).
@export var width: int = 16
@export var height: int = 12
