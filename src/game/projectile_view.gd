class_name ProjectileView
extends Node2D
## Platzhalter-Darstellung eines Geschosses (Paket mit Klebeband).

const OUTLINE := Color("1d1626")

var projectile: Projectile


func sync() -> void:
	position = Vector2(projectile.x / World.FP, projectile.y / World.FP)
	z_index = projectile.y / World.FP
	queue_redraw()


func _draw() -> void:
	var p := projectile
	var s := p.size
	var lift := p.h / World.FP
	# Schatten direkt darunter: dunkler und größer, je näher am Boden
	var sw := maxi(4, s / 2 + 4 - lift / 25)
	_ellipse(Vector2.ZERO, sw, 3, Color(0, 0, 0, 0.5))
	# Vorwarnung: blinkender Ring, wo ein feindliches Geschoss landen wird
	if p.team != 0 and not p.reflected and lift > 8:
		var land := p.predict_landing()
		var at := Vector2(land.x - p.x, land.y - p.y) / World.FP
		var blink := (p.age / 4) % 2 == 0
		var near := clampf(1.2 - lift / 200.0, 0.5, 1.0)
		var col := Color(1.0, 0.22, 0.18, near if blink else near * 0.55)
		var rw := s / 2 + 10
		_ellipse(at, rw, 6, Color(1.0, 0.2, 0.15, 0.22 * near))
		_ring(at, rw, 6, Color(0.1, 0.05, 0.1, 0.6 * near), 4.0)
		_ring(at, rw, 6, col, 2.0)
		draw_rect(Rect2(at.x - 5, at.y, 11, 1), col)
		draw_rect(Rect2(at.x, at.y - 3, 1, 7), col)
		# Fällt es senkrecht, zeigt eine gepunktete Linie die Bahn
		if absf(at.x) < 2 and lift > 30:
			for yy in range(-lift + 4, -4, 8):
				draw_rect(Rect2(-1, yy, 2, 3), Color(1, 1, 1, 0.35 * near))
	if p.item != null:
		ItemView.draw_item(self, p.item.id, Vector2(0, -lift), 1 if p.vx >= 0 else -1)
		return
	var box := Rect2(-s / 2, -lift - s, s, s)
	var c := Color("c8924a") if not p.reflected else Color("ffd23f")
	draw_rect(box.grow(1), OUTLINE)
	draw_rect(box, c)
	draw_rect(Rect2(box.position.x + s / 2 - 1, box.position.y, 3, s), Color("e8d6b0"))


func _ellipse(at: Vector2, rx: int, ry: int, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 12:
		var a := TAU * i / 12.0
		pts.append(at + Vector2(roundf(cos(a) * rx), roundf(sin(a) * ry)))
	draw_colored_polygon(pts, col)


func _ring(at: Vector2, rx: int, ry: int, col: Color, width: float) -> void:
	var pts := PackedVector2Array()
	for i in 17:
		var a := TAU * i / 16.0
		pts.append(at + Vector2(roundf(cos(a) * rx), roundf(sin(a) * ry)))
	draw_polyline(pts, col, width)
