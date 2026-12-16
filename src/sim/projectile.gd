class_name Projectile
extends RefCounted
## Ein Geschoss (z. B. ein Paket der Lieferdrohne).
##
## Fliegt mit eigener Schwerkraft, trifft Figuren des anderen Teams und
## zerplatzt am Boden. Zurückschlagbare Geschosse wechseln bei einem Treffer
## durch einen Spieler das Team und fliegen zum Werfer zurück.

## So viele Ticks braucht ein zurückgeschlagenes Geschoss zum Werfer.
const REFLECT_TICKS := 16
const MAX_AGE := 300

var id: int = 0
var team: int = 1
## Wer es geworfen hat (Ziel beim Zurückschlagen).
var owner_id: int = 0
## Wer es zurückgeschlagen hat (bekommt Combo und Super-Leiste).
var reflector_id: int = 0
var x: int = 0
var y: int = 0
var h: int = 0
var vx: int = 0
var vy: int = 0
var vh: int = 0
var gravity: int = 0
## Kantenlänge in Pixeln (würfelförmig).
var size: int = 14
var impact: AttackData
var reflect_impact: AttackData
var reflectable: bool = true
var reflected: bool = false
var alive: bool = true
var age: int = 0
## Geworfener Gegenstand (nur für die Darstellung), sonst null.
var item: ItemData


## Trefferbox als [x0, x1, h0, h1] in Subpixeln.
func box() -> Array[int]:
	var half := size * World.FP / 2
	return [x - half, x + half, h, h + size * World.FP]


func step() -> void:
	age += 1
	x += vx
	y += vy
	h += vh
	vh -= gravity
	if age > MAX_AGE:
		alive = false


## Wo das Geschoss den Boden erreicht ([x, y] in Subpixeln), wenn nichts
## dazwischenkommt. Für die Vorwarnung; ändert nichts am Zustand.
func predict_landing() -> Vector2i:
	var px := x
	var py := y
	var ph := h
	var pvh := vh
	for i in MAX_AGE - age:
		if ph <= 0:
			break
		px += vx
		py += vy
		ph += pvh
		pvh -= gravity
	return Vector2i(px, py)


## Zurück zum Werfer (oder einfach weg, wenn es den nicht mehr gibt).
func reflect(by: Fighter, target: Fighter) -> void:
	team = by.team
	reflected = true
	reflector_id = by.id
	if reflect_impact:
		impact = reflect_impact
	if target != null and target.is_alive():
		var aim_h := target.h + target.data.body_height * World.FP / 2
		vx = (target.x - x) / REFLECT_TICKS
		vy = (target.y - y) / REFLECT_TICKS
		vh = (aim_h - h) / REFLECT_TICKS
		gravity = 0
	else:
		vx = by.facing * World.fp(5.0)
		vy = 0
		vh = World.fp(3.0)


func checksum_into(acc: PackedInt64Array) -> void:
	acc.append_array(PackedInt64Array([id, team, owner_id, reflector_id, x, y, h, vx, vy, vh,
		gravity, 1 if reflected else 0, 1 if alive else 0, age]))
