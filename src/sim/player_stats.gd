class_name PlayerStats
extends RefCounted
## Was ein Spieler in einem Level geschafft hat. Grundlage für Erfahrung
## und Trinkgeld am Levelende.

## Stilpunkte pro Treffer: die laufende Combo-Länge, höchstens so viel.
const STYLE_CAP := 20

var kos: int = 0
var parries: int = 0
var max_combo: int = 0
var style: int = 0
var band_throws: int = 0
var shipped: int = 0
var tips: int = 0


## Erfahrung aus diesem Level (ohne Lieferaufträge).
func xp() -> int:
	return kos * 10 + style / 10 + parries * 15 + band_throws * 5 + shipped * 5


func checksum_into(acc: PackedInt64Array) -> void:
	acc.append_array(PackedInt64Array([kos, parries, max_combo, style, band_throws, shipped, tips]))
