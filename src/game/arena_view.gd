class_name ArenaView
extends Node2D
## Platzhalter-Kulisse: Halle im Mega-Verteilzentrum von ZACK!

const WALL := Color("3b3552")
const WALL_DARK := Color("2b2140")
const FLOOR := Color("5a5368")
const FLOOR_LINE := Color("4a4358")
const SHELF := Color("6d4c3d")
const BOX := Color("c8924a")
const BOX_DARK := Color("9a6a33")
const SIGN := Color("e04848")


func _ready() -> void:
	queue_redraw()


func _draw() -> void:
	var w := World.LEVEL_W / World.FP
	var floor_y := World.FLOOR_MIN_Y / World.FP
	draw_rect(Rect2(-200, 0, w + 400, floor_y), WALL)
	draw_rect(Rect2(-200, 0, w + 400, 24), WALL_DARK)
	draw_rect(Rect2(-200, floor_y, w + 400, 360 - floor_y), FLOOR)
	draw_rect(Rect2(-200, floor_y, w + 400, 3), Color("8a7f9e"))

	# Hochregale mit Paketen
	for i in range(0, w / 240 + 1):
		var sx := i * 240 + 40
		draw_rect(Rect2(sx, 50, 6, floor_y - 50), SHELF)
		draw_rect(Rect2(sx + 120, 50, 6, floor_y - 50), SHELF)
		for row in 3:
			var ry := 90 + row * 46
			draw_rect(Rect2(sx, ry, 126, 4), SHELF)
			for b in 3:
				var bx := sx + 10 + b * 38 + ((i + row + b) % 3) * 3
				var bh := 22 + ((i * 7 + row * 3 + b * 5) % 3) * 6
				draw_rect(Rect2(bx, ry - bh, 30, bh), BOX)
				draw_rect(Rect2(bx + 13, ry - bh, 4, bh), BOX_DARK)

	# ZACK!-Schilder
	var font := ThemeDB.fallback_font
	for i in range(0, w / 480 + 1):
		var x := i * 480 + 180
		draw_rect(Rect2(x, 58, 84, 22), SIGN)
		draw_string(font, Vector2(x + 14, 75), "ZACK!", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)

	# Bodenfugen
	for x in range(0, w, 32):
		draw_rect(Rect2(x, floor_y + 3, 1, 360 - floor_y), FLOOR_LINE)
	for y in range(floor_y + 30, 360, 30):
		draw_rect(Rect2(-200, y, w + 400, 1), FLOOR_LINE)
