class_name DetRng
extends RefCounted
## Deterministischer Zufallsgenerator (xorshift32).
##
## Godots eingebauter Zufall ist an die Plattform-Implementierung gebunden und
## lässt sich schwer zurückspulen. Dieser Generator hat nur einen int als
## Zustand, ist überall gleich und kann für Rollback einfach kopiert werden.

const MASK := 0xFFFFFFFF

var state: int = 0x2545F491


func _init(seed_value: int = 0x2545F491) -> void:
	state = seed_value & MASK
	if state == 0:
		state = 0x2545F491


func next_u32() -> int:
	var s := state
	s ^= (s << 13) & MASK
	s ^= s >> 17
	s ^= (s << 5) & MASK
	state = s & MASK
	return state


## Ganzzahl im geschlossenen Intervall [lo, hi].
func range_i(lo: int, hi: int) -> int:
	if hi <= lo:
		return lo
	return lo + next_u32() % (hi - lo + 1)
