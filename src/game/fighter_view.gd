class_name FighterView
extends Node2D
## Platzhalter-Darstellung einer Figur aus Rechtecken.
##
## Liest nur den Zustand der Simulation, ändert ihn nie. Wird später durch
## Sprites mit Animationen ersetzt.

const PLAYER_COLORS: Array[Color] = [
	Color("e8a33d"), Color("4fb3d9"), Color("7cc46a"), Color("e06fa8"),
]
const OUTLINE := Color("1d1626")
const SKIN := Color("f1c9a5")

var fighter: Fighter
var debug_draw: bool = false


func sync() -> void:
	position = Vector2(fighter.x / World.FP, fighter.y / World.FP)
	z_index = fighter.y / World.FP
	queue_redraw()


func _base_color() -> Color:
	if fighter.slot >= 0:
		return PLAYER_COLORS[fighter.slot]
	return fighter.data.color


func _draw() -> void:
	var f := fighter
	var d := f.data
	var lift := f.h / World.FP
	var bw := d.body_width
	var bh := d.body_height

	# Schatten am Boden, kleiner je höher die Figur ist.
	var shadow_w := maxi(6, bw / 2 + 6 - lift / 12)
	_ellipse(Vector2.ZERO, shadow_w, 4, Color(0, 0, 0, 0.35))

	if f.state == Fighter.State.DEAD and f.state_age > 16 and (f.state_age / 3) % 2 == 0:
		return

	var color := _base_color()
	if f.was_hit and f.hitstop > 0:
		color = Color.WHITE

	var body: Rect2
	match f.state:
		Fighter.State.KNOCKDOWN, Fighter.State.DEAD:
			body = Rect2(-bh / 2, -lift - bw * 2 / 3, bh, bw * 2 / 3)
		Fighter.State.LAUNCHED:
			body = Rect2(-bh * 2 / 5, -lift - bw - 10, bh * 4 / 5, bw)
		Fighter.State.LAND, Fighter.State.GETUP:
			var squash := bh * 4 / 5
			body = Rect2(-bw / 2 - 2, -lift - squash, bw + 4, squash)
		_:
			body = Rect2(-bw / 2, -lift - bh, bw, bh)

	draw_rect(body.grow(1), OUTLINE)
	draw_rect(body, color)
	_draw_head(body, f)

	if f.is_attacking() and f.attack != null:
		for hb in f.attack.hitboxes:
			if hb.is_active(f.attack_frame):
				var r := _local_rect(f.hitbox_rect(hb))
				# "Faust" am vorderen Ende der Trefferzone
				var fist_x := r.end.x - 10 if f.facing > 0 else r.position.x
				var fist := Rect2(fist_x, r.get_center().y - 4, 10, 8)
				draw_rect(fist.grow(1), OUTLINE)
				draw_rect(fist, color.lightened(0.4))
		# Gegner kündigen ihren Schlag an.
		if f.team != 0 and f.attack_frame < f.attack.first_active_frame() and (f.attack_frame / 3) % 2 == 0:
			var mark := Rect2(-2, -lift - bh - 18, 4, 10)
			draw_rect(mark.grow(1), OUTLINE)
			draw_rect(mark, Color("ffd23f"))

	if f.team != 0 and f.hp < d.max_hp and f.is_alive():
		var bar := Rect2(-14, -lift - bh - 8, 28, 3)
		draw_rect(bar.grow(1), OUTLINE)
		draw_rect(Rect2(bar.position, Vector2(28 * f.hp / d.max_hp, 3)), Color("e04848"))

	if f.slot >= 0:
		var font := ThemeDB.fallback_font
		draw_string(font, Vector2(-8, -lift - bh - 6), "P%d" % (f.slot + 1),
				HORIZONTAL_ALIGNMENT_LEFT, -1, 10, _base_color())

	if debug_draw:
		_draw_debug()


func _draw_head(body: Rect2, f: Fighter) -> void:
	if f.state in [Fighter.State.KNOCKDOWN, Fighter.State.DEAD, Fighter.State.LAUNCHED]:
		var hx := body.end.x - 12 if f.facing < 0 else body.position.x
		draw_rect(Rect2(hx, body.position.y + 2, 12, body.size.y - 4), SKIN)
		return
	var head := Rect2(body.position.x + 3, body.position.y + 3, body.size.x - 6, 16)
	draw_rect(head, SKIN)
	var eye_x := head.end.x - 6 if f.facing > 0 else head.position.x + 2
	draw_rect(Rect2(eye_x, head.position.y + 5, 4, 4), OUTLINE)


func _draw_debug() -> void:
	var f := fighter
	draw_rect(_local_rect(f.hurtbox()), Color(0.2, 1, 0.3, 0.9), false, 1.0)
	# Tiefenband der Hurtbox am Boden
	var dd := f.data.body_depth
	draw_rect(Rect2(-f.data.body_width / 2, -dd, f.data.body_width, dd * 2), Color(0.2, 0.9, 1, 0.6), false, 1.0)
	if f.is_attacking() and f.attack != null:
		for hb in f.attack.hitboxes:
			var r := _local_rect(f.hitbox_rect(hb))
			var active := hb.is_active(f.attack_frame)
			draw_rect(r, Color(1, 0.2, 0.2, 0.95 if active else 0.3), false, 1.0)
			if active:
				draw_rect(Rect2(r.position.x, -hb.depth, r.size.x, hb.depth * 2), Color(1, 0.4, 0.2, 0.5), false, 1.0)


## Wandelt [x0, x1, h0, h1] (Subpixel, Weltkoordinaten) in ein lokales Rechteck.
func _local_rect(r: Array[int]) -> Rect2:
	var x0 := (r[0] - fighter.x) / World.FP
	var x1 := (r[1] - fighter.x) / World.FP
	var h0 := r[2] / World.FP
	var h1 := r[3] / World.FP
	return Rect2(x0, -h1, x1 - x0, h1 - h0)


func _ellipse(center: Vector2, rx: int, ry: int, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 16:
		var a := TAU * i / 16.0
		pts.append(center + Vector2(roundf(cos(a) * rx), roundf(sin(a) * ry)))
	draw_colored_polygon(pts, color)
