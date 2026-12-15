class_name EffectsView
extends Node2D
## Kurze Trefferfunken. Reine Darstellung, kein Spielzustand.

var _sparks: Array[Dictionary] = []


var _parries: Array[Dictionary] = []


func add_hit(pos: Vector2, strength: int) -> void:
	_sparks.append({"pos": pos, "t": 0, "size": 6 + strength * 2})


func clear() -> void:
	_sparks.clear()
	_parries.clear()
	queue_redraw()


func add_parry(pos: Vector2) -> void:
	_parries.append({"pos": pos, "t": 0})


func advance() -> void:
	for s in _sparks:
		s.t += 1
	for p in _parries:
		p.t += 1
	_sparks = _sparks.filter(func(s): return s.t < 10)
	_parries = _parries.filter(func(p): return p.t < 45)
	queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	for p in _parries:
		var pos: Vector2 = p.pos
		var t: int = p.t
		if t < 14:
			# Ring, der sich ausdehnt
			var radius := 6.0 + t * 3.0
			draw_arc(pos, radius, 0.0, TAU, 20, Color(0.55, 0.85, 1.0, 1.0 - t / 14.0), 2.0)
		var alpha := clampf((45 - t) / 15.0, 0.0, 1.0)
		var text_pos := pos + Vector2(-26, -30 - mini(t, 12))
		draw_string(font, text_pos + Vector2(1, 1), "PARADE!", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.1, 0.1, 0.2, alpha))
		draw_string(font, text_pos, "PARADE!", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.6, 0.9, 1.0, alpha))
	for s in _sparks:
		var r: int = s.size - s.t / 2
		var c := Color(1, 0.95, 0.6) if s.t < 3 else Color(1, 0.7, 0.2)
		var p: Vector2 = s.pos
		draw_rect(Rect2(p.x - r, p.y - 1, r * 2, 2), c)
		draw_rect(Rect2(p.x - 1, p.y - r, 2, r * 2), c)
		var q := r * 2 / 3
		for k in range(-q, q + 1, 2):
			draw_rect(Rect2(p.x + k, p.y + k, 2, 2), c)
			draw_rect(Rect2(p.x + k, p.y - k, 2, 2), c)
