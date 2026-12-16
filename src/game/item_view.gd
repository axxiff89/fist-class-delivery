class_name ItemView
extends Node2D
## Gegenstand am Boden oder in der Hand eines Helden. Kleine Pixel-Grafiken
## direkt gezeichnet (Rollator, Eilpaket, Pudding).

const OUTLINE := Color("1d1626")
const METAL := Color("c8ccd8")
const METAL_DARK := Color("7d8396")
const RED := Color("d03636")
const BOX := Color("c8924a")
const BOX_DARK := Color("9c6a32")
const TAPE := Color("e8d6b0")
const YELLOW := Color("ffd23f")

var item: Item
var world: World


func sync() -> void:
	position = Vector2(item.x / World.FP, item.y / World.FP)
	z_index = item.y / World.FP + (1 if item.holder_id != 0 else 0)
	queue_redraw()


func _draw() -> void:
	var lift := item.h / World.FP
	var holder := world.fighter_by_id(item.holder_id) if item.holder_id != 0 else null
	var facing := 1
	var at := Vector2(0, -lift)
	if holder != null:
		facing = holder.facing
		match item.data.id:
			&"walker":
				at = Vector2(facing * 16, -lift)
				if holder.attack != null and holder.attack.id == &"item_walker_slam" and holder.attack_frame >= 4 \
						and holder.attack_frame < 14:
					at = Vector2(facing * 6, -lift - holder.data.body_height + 6)  # über dem Kopf
			_:
				at = Vector2(facing * 12, -lift - holder.data.body_height * 2 / 5)
	else:
		_ellipse(Vector2.ZERO, item.data.width / 2 + 2, 3, Color(0, 0, 0, 0.35))
		# Leichtes Glitzern, damit man liegende Sachen sieht
		if (item.age / 30) % 4 == 0:
			var g := Vector2(item.data.width / 2 - 2, -lift - item.data.height - 2)
			draw_rect(Rect2(g.x - 2, g.y, 5, 1), Color.WHITE)
			draw_rect(Rect2(g.x, g.y - 2, 1, 5), Color.WHITE)
	draw_item(self, item.data.id, at, facing)


## Zeichnet einen Gegenstand mit dem Fußpunkt at (unten Mitte).
static func draw_item(ci: CanvasItem, kind: StringName, at: Vector2, facing: int) -> void:
	var x := at.x
	var y := at.y
	match kind:
		&"walker":
			# Rollator: zwei Räder, Rahmen, Korb, Griffe mit roten Bremsen
			var f := float(facing)
			for wx in [x - 8 * f, x + 8 * f]:
				ci.draw_rect(Rect2(wx - 3, y - 6, 6, 6), OUTLINE)
				ci.draw_rect(Rect2(wx - 1, y - 4, 2, 2), METAL_DARK)
			ci.draw_rect(Rect2(x - 9, y - 21, 2, 16), OUTLINE)
			ci.draw_rect(Rect2(x + 7, y - 21, 2, 16), OUTLINE)
			ci.draw_rect(Rect2(x - 8, y - 20, 1, 14), METAL)
			ci.draw_rect(Rect2(x + 8, y - 20, 1, 14), METAL)
			ci.draw_rect(Rect2(x - 9, y - 12, 18, 1), METAL_DARK)
			# Korb
			ci.draw_rect(Rect2(x - 7, y - 17, 14, 6), OUTLINE)
			ci.draw_rect(Rect2(x - 6, y - 16, 12, 4), Color("3f5a8c"))
			for k in range(-5, 6, 3):
				ci.draw_rect(Rect2(x + k, y - 16, 1, 4), Color("6d8ac4"))
			# Griffe hinten oben
			var gx := x - 9 * f
			ci.draw_rect(Rect2(gx - 2, y - 24, 4, 4), OUTLINE)
			ci.draw_rect(Rect2(gx - 1, y - 23, 2, 2), RED)
		&"parcel":
			var r := Rect2(x - 7, y - 12, 14, 12)
			ci.draw_rect(r.grow(1), OUTLINE)
			ci.draw_rect(r, BOX)
			ci.draw_rect(Rect2(r.position.x, r.position.y, 14, 3), Color("e0ac62"))
			ci.draw_rect(Rect2(x - 1, r.position.y, 3, 12), TAPE)
			ci.draw_rect(Rect2(x + 3, y - 7, 3, 3), YELLOW)  # Eil-Aufkleber
			ci.draw_rect(Rect2(r.position.x, r.end.y - 1, 14, 1), BOX_DARK)
		&"pudding":
			# Becher mit Vanillepudding, Sahnehaube und Kirsche
			ci.draw_rect(Rect2(x - 6, y - 8, 12, 8).grow(1), OUTLINE)
			ci.draw_rect(Rect2(x - 6, y - 8, 12, 8), Color("f4efe1"))
			ci.draw_rect(Rect2(x - 5, y - 7, 10, 4), Color("f2c14e"))
			ci.draw_rect(Rect2(x - 4, y - 11, 8, 3).grow(1), OUTLINE)
			ci.draw_rect(Rect2(x - 4, y - 11, 8, 3), Color.WHITE)
			ci.draw_rect(Rect2(x - 1, y - 14, 3, 3), RED)
		_:
			ci.draw_rect(Rect2(x - 5, y - 10, 10, 10), YELLOW)


func _ellipse(at: Vector2, rx: int, ry: int, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 12:
		var a := TAU * i / 12.0
		pts.append(at + Vector2(roundf(cos(a) * rx), roundf(sin(a) * ry)))
	draw_colored_polygon(pts, col)
