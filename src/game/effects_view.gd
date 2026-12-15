class_name EffectsView
extends Node2D
## Kurze Trefferfunken. Reine Darstellung, kein Spielzustand.

var _sparks: Array[Dictionary] = []


func add_hit(pos: Vector2, strength: int) -> void:
	_sparks.append({"pos": pos, "t": 0, "size": 6 + strength * 2})


func advance() -> void:
	for s in _sparks:
		s.t += 1
	_sparks = _sparks.filter(func(s): return s.t < 10)
	queue_redraw()


func _draw() -> void:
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
