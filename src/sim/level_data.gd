@tool
class_name LevelData
extends Resource
## Ein Level: Abschnitte von links nach rechts.

@export var title: String = "Level"
@export var sections: Array[SectionData] = []
## Drei Lieferaufträge (Bonusziele).
@export var orders: Array[OrderData] = []


func total_length() -> int:
	var n := 0
	for s in sections:
		n += s.length
	return n
