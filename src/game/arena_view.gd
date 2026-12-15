class_name ArenaView
extends Node2D
## Platzhalter-Kulisse des Mega-Verteilzentrums von ZACK!
##
## Jeder Level-Abschnitt hat sein eigenes Aussehen (SectionData.kind).
## Gezeichnet wird nur, was gerade im Bild ist. Förderband und Greifarm-
## Markierungen bewegen sich, deshalb wird jedes Bild neu gezeichnet.

const WALL := Color("3b3552")
const WALL_DARK := Color("2b2140")
const FLOOR := Color("5a5368")
const FLOOR_LINE := Color("4a4358")
const SHELF := Color("6d4c3d")
const BOX := Color("c8924a")
const BOX_DARK := Color("9a6a33")
const SIGN := Color("e04848")
const HAZARD_Y := Color("f2c230")
const HAZARD_K := Color("2a2230")
const METAL := Color("6f7486")
const METAL_DARK := Color("4b4f60")
const BAND := Color("2c2a33")
const BAND_SLAT := Color("3e3b47")
const SKY := Color("1e2747")
const ASPHALT := Color("4a4854")

var world: World


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if world == null:
		return
	var view_x0 := world.camera_x / World.FP - 40
	var view_x1 := view_x0 + 720
	if world.level == null:
		_draw_section(&"hall", 0, world.level_w / World.FP, null, view_x0, view_x1)
		return
	var x := 0
	for i in world.level.sections.size():
		var s := world.level.sections[i]
		if x < view_x1 and x + s.length > view_x0:
			_draw_section(s.kind, x, s.length, s if i == world.section_index else null, view_x0, view_x1)
		x += s.length
	# Hinter dem Levelende: Wand
	draw_rect(Rect2(x, 0, 400, 360), WALL_DARK)


## active = Abschnitt, in dem gerade gekämpft wird (für Band und Arme).
func _draw_section(kind: StringName, x0: int, length: int, active: SectionData, vx0: int, vx1: int) -> void:
	var a := maxi(x0, vx0)
	var b := mini(x0 + length, vx1)
	var w := b - a
	var floor_y := World.FLOOR_MIN_Y / World.FP
	match kind:
		&"yard":
			_draw_yard(a, b, floor_y)
		&"elevator":
			_draw_elevator(x0, length, a, w, floor_y)
		_:
			draw_rect(Rect2(a, 0, w, floor_y), WALL)
			draw_rect(Rect2(a, 0, w, 24), WALL_DARK)
			draw_rect(Rect2(a, floor_y, w, 360 - floor_y), FLOOR)
			draw_rect(Rect2(a, floor_y, w, 3), Color("8a7f9e"))
			for fx in range(a - a % 32, b, 32):
				draw_rect(Rect2(fx, floor_y + 3, 1, 360 - floor_y), FLOOR_LINE)
			for fy in range(floor_y + 30, 360, 30):
				draw_rect(Rect2(a, fy, w, 1), FLOOR_LINE)
			match kind:
				&"dock":
					_draw_dock(x0, a, b, floor_y)
				&"sorting":
					_draw_sorting(x0, a, b, floor_y)
				_:
					_draw_shelves(a, b, floor_y)
	if active != null and active.conveyor_speed != 0.0:
		_draw_band(a, b, active)
	# Trennlinie zwischen Abschnitten: Tor-Pfosten
	if x0 >= vx0 and x0 > 0:
		draw_rect(Rect2(x0 - 6, 20, 12, floor_y - 20), METAL_DARK)
		_draw_hazard_stripes(x0 - 6, floor_y - 30, 12, 30)


func _draw_shelves(a: int, b: int, floor_y: int) -> void:
	var first := (a - 40) / 240 - 1
	for i in range(first, b / 240 + 1):
		var sx := i * 240 + 40
		if sx + 130 < a or sx > b:
			continue
		draw_rect(Rect2(sx, 50, 6, floor_y - 50), SHELF)
		draw_rect(Rect2(sx + 120, 50, 6, floor_y - 50), SHELF)
		for row in 3:
			var ry := 90 + row * 46
			draw_rect(Rect2(sx, ry, 126, 4), SHELF)
			for bx_i in 3:
				var bx := sx + 10 + bx_i * 38 + (absi(i + row + bx_i) % 3) * 3
				var bh := 22 + (absi(i * 7 + row * 3 + bx_i * 5) % 3) * 6
				draw_rect(Rect2(bx, ry - bh, 30, bh), BOX)
				draw_rect(Rect2(bx + 13, ry - bh, 4, bh), BOX_DARK)
	_draw_shelves_signs(a, b)


func _draw_shelves_signs(a: int, b: int) -> void:
	var font := ThemeDB.fallback_font
	for i in range(a / 480 - 1, b / 480 + 1):
		var sx := i * 480 + 180
		if sx + 84 < a or sx > b:
			continue
		draw_rect(Rect2(sx, 58, 84, 22), SIGN)
		draw_string(font, Vector2(sx + 14, 75), "ZACK!", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)


## Laderampe: Rolltore mit LKW-Heck dahinter, Warnstreifen an der Kante.
func _draw_dock(x0: int, a: int, b: int, floor_y: int) -> void:
	var font := ThemeDB.fallback_font
	for i in range((a - x0) / 200 - 1, (b - x0) / 200 + 1):
		var dx := x0 + i * 200 + 40
		if dx + 130 < a or dx > b or i < 0:
			continue
		draw_rect(Rect2(dx, 60, 130, floor_y - 60), Color("1b1626"))
		# halb offenes Tor
		draw_rect(Rect2(dx, 60, 130, 70), METAL)
		for r in 7:
			draw_rect(Rect2(dx, 62 + r * 10, 130, 2), METAL_DARK)
		# LKW-Heck mit Paketen
		draw_rect(Rect2(dx + 10, 135, 110, floor_y - 140), Color("d9d4c7"))
		for p in 3:
			draw_rect(Rect2(dx + 18 + p * 34, floor_y - 40, 28, 30), BOX)
		draw_string(font, Vector2(dx + 50, 54), "%d" % (i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, HAZARD_Y)
	_draw_hazard_stripes(a, floor_y - 8, b - a, 8)
	if x0 >= a - 300 and x0 + 60 < b:
		draw_rect(Rect2(x0 + 6, 26, 150, 20), SIGN)
		draw_string(font, Vector2(x0 + 12, 41), tr("WARENEINGANG"), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)


## Sortieranlage: Rutschen und Schienen unter der Decke.
func _draw_sorting(x0: int, a: int, b: int, floor_y: int) -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(a, 50, b - a, 6), METAL_DARK)
	for i in range((a - x0) / 160 - 1, (b - x0) / 160 + 1):
		var cx := x0 + i * 160 + 30
		if cx + 100 < a or cx > b or i < 0:
			continue
		# Rutsche
		var pts := PackedVector2Array([Vector2(cx, 60), Vector2(cx + 40, 60), Vector2(cx + 90, floor_y - 20), Vector2(cx + 50, floor_y - 20)])
		draw_colored_polygon(pts, METAL)
		draw_rect(Rect2(cx + 4, 40, 32, 20), METAL_DARK)
		var label: String = ["A-K", "L-R", "S-Z", "???"][absi(i) % 4]
		draw_string(font, Vector2(cx + 6, 55), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, HAZARD_Y)
		var bx := cx + 50 + ((world.tick_count / 3 + i * 17) % 40)
		draw_rect(Rect2(bx, 60 + (bx - cx - 50) * 2, 14, 12), BOX)
	# Greifarm-Ziele am Boden
	if world.level_phase == World.LevelPhase.FIGHT:
		for arm in world.arms:
			if arm.phase == GrabArm.Phase.AIM:
				var px := arm.x / World.FP
				var py := arm.y / World.FP
				var blink := (world.tick_count / 4) % 2 == 0 or arm.timer < 20
				var col := Color(0.9, 0.2, 0.2, 0.6 if blink else 0.3)
				draw_arc(Vector2(px, py), 18, 0, TAU, 20, col, 3)
				draw_line(Vector2(px - 8, py), Vector2(px + 8, py), col, 2)


## Lastenaufzug: Gitterkäfig, Metallboden, Stockwerksanzeige.
func _draw_elevator(x0: int, length: int, a: int, w: int, floor_y: int) -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(a, 0, w, floor_y), Color("2e2b38"))
	for gx in range(a - a % 24, a + w, 24):
		draw_rect(Rect2(gx, 0, 2, floor_y), METAL_DARK)
	for gy in range(10, floor_y, 24):
		draw_rect(Rect2(a, gy, w, 2), METAL_DARK)
	draw_rect(Rect2(a, floor_y, w, 360 - floor_y), METAL)
	for fx in range(a - a % 20, a + w, 20):
		draw_rect(Rect2(fx, floor_y, 10, 360 - floor_y), Color("666b7c"))
	_draw_hazard_stripes(a, floor_y, w, 6)
	# Anzeige: Stockwerk zählt hoch, während gekämpft wird
	var mid := x0 + length / 2
	var floor_no := 1 + (world.section_wave if world.level != null else 0)
	draw_rect(Rect2(mid - 40, 30, 80, 26), Color("111018"))
	draw_string(font, Vector2(mid - 36, 49), tr("ETAGE %d ▲") % floor_no, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("ff8844"))
	# Seil und Gegengewicht
	draw_rect(Rect2(x0 + 30, 0, 3, floor_y), Color("8c8c8c"))
	draw_rect(Rect2(x0 + length - 33, 0, 3, floor_y), Color("8c8c8c"))


## Verladehof: Nachthimmel, Container, LKW, Asphalt.
func _draw_yard(a: int, b: int, floor_y: int) -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(a, 0, b - a, floor_y), SKY)
	for i in range(a / 37, b / 37 + 1):
		var sx := i * 37 + (i * 13) % 17
		var sy := 10 + (i * 29) % 70
		draw_rect(Rect2(sx, sy, 1, 1), Color(1, 1, 1, 0.7))
	var colors := [Color("2f7d6d"), Color("b5473a"), Color("3a62a8"), Color("c99a2e")]
	for i in range(a / 150 - 1, b / 150 + 1):
		var cx := i * 150
		var c: Color = colors[absi(i) % colors.size()]
		var stack := 1 + absi(i * 7) % 3
		for k in stack:
			var cy := floor_y - 46 * (k + 1)
			draw_rect(Rect2(cx + 4, cy, 140, 44), c)
			for r in 9:
				draw_rect(Rect2(cx + 10 + r * 15, cy + 4, 3, 36), c.darkened(0.25))
		if absi(i) % 4 == 1:
			draw_string(font, Vector2(cx + 30, floor_y - 18), "ZACK!", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
	draw_rect(Rect2(a, floor_y, b - a, 360 - floor_y), ASPHALT)
	for lx in range(a - a % 80, b, 80):
		draw_rect(Rect2(lx, 300, 40, 3), Color("d8d3b0"))


func _draw_band(a: int, b: int, s: SectionData) -> void:
	var y0 := s.conveyor_y0
	var y1 := s.conveyor_y1
	draw_rect(Rect2(a, y0 - 4, b - a, y1 - y0 + 8), METAL_DARK)
	draw_rect(Rect2(a, y0, b - a, y1 - y0), BAND)
	var shift := int(world.tick_count * s.conveyor_speed) % 16
	for sx in range(a - a % 16 - 16, b + 16, 16):
		draw_rect(Rect2(sx + shift, y0 + 2, 3, y1 - y0 - 4), BAND_SLAT)
	# Pfeile in Laufrichtung
	var dir := -1 if s.conveyor_speed < 0 else 1
	for ax in range(a - a % 96, b, 96):
		var cx := ax + 48 + shift
		var cy := (y0 + y1) / 2
		var pts := PackedVector2Array([Vector2(cx + dir * 8, cy), Vector2(cx - dir * 4, cy - 6), Vector2(cx - dir * 4, cy + 6)])
		draw_colored_polygon(pts, Color(1, 0.85, 0.3, 0.35))


func _draw_hazard_stripes(x: int, y: int, w: int, h: int) -> void:
	draw_rect(Rect2(x, y, w, h), HAZARD_Y)
	for sx in range(x - x % 16, x + w, 16):
		var x0 := maxi(sx, x)
		var x1 := mini(sx + 8, x + w)
		if x1 > x0:
			draw_rect(Rect2(x0, y, x1 - x0, h), HAZARD_K)
