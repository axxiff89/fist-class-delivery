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
	# Schatten zeigt, wo das Paket landet
	var sw := maxi(3, s / 2 + 2 - lift / 20)
	var pts := PackedVector2Array()
	for i in 12:
		var a := TAU * i / 12.0
		pts.append(Vector2(roundf(cos(a) * sw), roundf(sin(a) * 3)))
	draw_colored_polygon(pts, Color(0, 0, 0, 0.35))
	var box := Rect2(-s / 2, -lift - s, s, s)
	var c := Color("c8924a") if not p.reflected else Color("ffd23f")
	draw_rect(box.grow(1), OUTLINE)
	draw_rect(box, c)
	draw_rect(Rect2(box.position.x + s / 2 - 1, box.position.y, 3, s), Color("e8d6b0"))
