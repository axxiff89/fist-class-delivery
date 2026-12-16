class_name Item
extends RefCounted
## Ein Gegenstand im Level. Liegt am Boden, fällt herunter oder wird von
## einem Helden getragen (holder_id). Reine Simulation, deterministisch.

var id: int = 0
var data: ItemData
var x: int = 0
var y: int = 0
var h: int = 0
var vh: int = 0
## Wer ihn trägt (Fighter.id) oder 0.
var holder_id: int = 0
var uses: int = 0
var alive: bool = true
var age: int = 0


func _init(p_id: int, p_data: ItemData, px: int, py: int, ph: int = 0) -> void:
	id = p_id
	data = p_data
	x = px
	y = py
	h = ph
	uses = p_data.uses


func is_free() -> bool:
	return alive and holder_id == 0 and h == 0


func checksum_into(acc: PackedInt64Array) -> void:
	acc.append_array(PackedInt64Array([id, x, y, h, vh, holder_id, uses, 1 if alive else 0, age]))
