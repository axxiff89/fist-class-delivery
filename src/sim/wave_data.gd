@tool
class_name WaveData
extends Resource
## Eine Gegnerwelle innerhalb eines Level-Abschnitts.

## Gegner dieser Welle, in Spawn-Reihenfolge (abwechselnd links/rechts).
@export var enemies: Array[FighterData] = []
## Gegner springen von oben ins Bild statt vom Rand hereinzulaufen.
@export var drop_in: bool = false
## Statt der Gegner erscheint der Boss (World.boss_phases).
@export var boss: bool = false
## Wartezeit vor der Welle in Ticks, nachdem die vorige besiegt ist.
@export var delay: int = 60
