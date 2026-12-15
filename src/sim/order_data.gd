@tool
class_name OrderData
extends Resource
## Lieferauftrag: Bonusziel eines Levels, gibt Extra-Trinkgeld.

## no_damage_section: ein Abschnitt ohne Schaden (alle Spieler)
## combo: eine Combo mit mindestens target Treffern
## band_throws: target Gegner aufs Förderband werfen (Team)
## parries: target Paraden (Team)
@export_enum("no_damage_section", "combo", "band_throws", "parries") var kind: String = "combo"
@export var target: int = 1
@export var text: String = ""
@export var tips: int = 30
