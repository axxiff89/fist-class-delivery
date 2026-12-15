class_name InputBits
## Eingaben eines Spielers für genau einen Tick als Bitmaske.
##
## Die Simulation sieht nur diese Zahlen, nie Geräte. Dadurch lassen sich
## Eingaben aufzeichnen, abspielen und später für Rollback-Netcode übertragen.

const LEFT := 1
const RIGHT := 2
const UP := 4
const DOWN := 8
const ATTACK := 16
const JUMP := 32
const SPECIAL := 64
const DODGE := 128
## Spott bzw. Koop-Taste (High-Five, Teamwurf, Wiederbeleben).
const TAUNT := 256


## -1 = links, 0 = neutral, 1 = rechts
static func dir_x(bits: int) -> int:
	return (1 if bits & RIGHT else 0) - (1 if bits & LEFT else 0)


## -1 = nach hinten (oben am Bildschirm), 0 = neutral, 1 = nach vorne (unten)
static func dir_y(bits: int) -> int:
	return (1 if bits & DOWN else 0) - (1 if bits & UP else 0)
