class_name EffectsView
extends Node2D
## Kurze Trefferfunken. Reine Darstellung, kein Spielzustand.

var _sparks: Array[Dictionary] = []


var _parries: Array[Dictionary] = []
## Kurze Texte über Figuren (High-Five, Wiederbelebt, ...).
var _labels: Array[Dictionary] = []
## Weißer Blitz über dem ganzen Bild (Super).
var flash: int = 0


func add_hit(pos: Vector2, strength: int) -> void:
	_sparks.append({"pos": pos, "t": 0, "size": 6 + strength * 2})


func clear() -> void:
	_sparks.clear()
	_parries.clear()
	_labels.clear()
	flash = 0
	queue_redraw()


func add_label(pos: Vector2, text: String, color: Color, size: int = 14) -> void:
	_labels.append({"pos": free_label_pos(pos, text, size), "t": 0, "text": text, "color": color, "size": size})


## Neue Texte nicht über frische alte legen: so weit nach oben stapeln, bis
## sie sich nicht mehr überdecken.
func free_label_pos(pos: Vector2, text: String, size: int) -> Vector2:
	var font := ThemeDB.fallback_font
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	for attempt in 6:
		var blocked := false
		for l in _labels:
			if l.t > 30:
				continue  # verblasst gleich
			var lw := font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.size).x
			var lpos: Vector2 = l.pos - Vector2(0, mini(l.t, 16))
			if absf(lpos.x - pos.x) < (lw + w) / 2 + 2 and absf(lpos.y - pos.y) < (l.size + size) / 2 + 1:
				blocked = true
				pos.y = lpos.y - (l.size + size) / 2 - 2
				break
		if not blocked:
			break
	return pos


func add_parry(pos: Vector2) -> void:
	_parries.append({"pos": pos, "t": 0})


func advance() -> void:
	for s in _sparks:
		s.t += 1
	for p in _parries:
		p.t += 1
	for l in _labels:
		l.t += 1
	if flash > 0:
		flash -= 1
	_labels = _labels.filter(func(l): return l.t < 50)
	_sparks = _sparks.filter(func(s): return s.t < 10)
	_parries = _parries.filter(func(p): return p.t < 45)
	queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	for l in _labels:
		var t: int = l.t
		var alpha := clampf((50 - t) / 15.0, 0.0, 1.0)
		var size: int = l.size
		var w := font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var pos: Vector2 = l.pos + Vector2(-w / 2, -mini(t, 16))
		var c: Color = l.color
		draw_string(font, pos + Vector2(1, 1), l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0.1, 0.1, 0.2, alpha))
		draw_string(font, pos, l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(c, alpha))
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
