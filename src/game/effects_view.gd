class_name EffectsView
extends Node2D
## Trefferfunken, Splitter, Staub, Styroporflocken und Schadenszahlen.
## Reine Darstellung, kein Spielzustand (eigener Zufall, nicht der der
## Simulation).

const GRAVITY := 0.22
const NUMBER_LIFE := 42
## Treffer auf dasselbe Ziel innerhalb dieser Zeit zählen in eine Zahl.
const NUMBER_MERGE := 24
const PEANUT := Color("f4efe1")
const DUST := Color("c9c2b8")

var _sparks: Array[Dictionary] = []
## pos, vel, life, max_life, color, size, floor (y), kind
var _particles: Array[Dictionary] = []
var _numbers: Array[Dictionary] = []
## Tempolinien hinter schweren Treffern
var _streaks: Array[Dictionary] = []
var show_numbers: bool = true
## Sprechblasen über Figuren: {fighter, text, t}
var _bubbles: Array[Dictionary] = []
const BUBBLE_LIFE := 170
const BUBBLE_W := 170
var _rng := RandomNumberGenerator.new()


var _parries: Array[Dictionary] = []
## Kurze Texte über Figuren (High-Five, Wiederbelebt, ...).
var _labels: Array[Dictionary] = []
## Weißer Blitz über dem ganzen Bild (Super).
var flash: int = 0


func add_hit(pos: Vector2, strength: int) -> void:
	_sparks.append({"pos": pos, "t": 0, "size": 6 + strength * 2})


## Ein Treffer mit allem Drum und Dran. dir = Schlagrichtung (-1/1),
## floor_y = Bodenhöhe des Ziels (dort prallen Splitter ab).
func add_impact(pos: Vector2, dir: int, strength: int, heavy: bool, ko: bool, color: Color, floor_y: float) -> void:
	add_hit(pos, strength)
	var n := 2 + strength / 3 + (3 if heavy else 0)
	for i in n:
		var c := Color("fff3a0") if i % 3 == 0 else (color.lightened(0.2) if i % 3 == 1 else Color.WHITE)
		_particles.append({"pos": pos, "vel": Vector2(dir * _rng.randf_range(0.6, 2.4 + strength * 0.12)
				+ _rng.randf_range(-0.6, 0.6), _rng.randf_range(-2.8, -0.6)),
				"life": 0, "max_life": _rng.randi_range(16, 26), "color": c, "size": 2,
				"floor": floor_y, "kind": "chip"})
	if heavy and dir != 0:
		_streaks.append({"pos": pos, "dir": dir, "t": 0})
	if ko:
		# Styroporflocken aus dem ZACK!-Paketlager
		for i in 12:
			var a := _rng.randf_range(-PI * 0.9, -PI * 0.1)
			var speed := _rng.randf_range(1.0, 3.2)
			_particles.append({"pos": pos, "vel": Vector2(cos(a) * speed + dir * 0.8, sin(a) * speed),
					"life": 0, "max_life": _rng.randi_range(40, 60), "color": PEANUT, "size": 3,
					"floor": floor_y, "kind": "peanut"})


## Staubwolke am Boden (Aufprall, schwere Landung).
func add_dust(feet: Vector2, amount: int) -> void:
	for i in amount * 2:
		var side := -1.0 if i % 2 == 0 else 1.0
		_particles.append({"pos": feet + Vector2(side * _rng.randf_range(2, 10), -1),
				"vel": Vector2(side * _rng.randf_range(0.4, 1.4), _rng.randf_range(-0.5, -0.1)),
				"life": 0, "max_life": _rng.randi_range(14, 22), "color": DUST, "size": 3,
				"floor": feet.y, "kind": "dust"})


## Schadenszahl. Schnelle Folgetreffer auf dasselbe Ziel werden addiert.
func add_number(pos: Vector2, value: int, color: Color, target: int) -> void:
	if not show_numbers:
		return
	for n in _numbers:
		if n.target == target and n.t < NUMBER_MERGE:
			n.value += value
			n.t = 0
			n.pos = pos
			n.color = color
			return
	_numbers.append({"pos": pos, "value": value, "color": color, "target": target, "t": 0})


## Sprechblase über einer Figur (ersetzt eine vorige derselben Figur).
func add_bubble(f: Fighter, text: String) -> void:
	_bubbles = _bubbles.filter(func(b): return b.fighter != f)
	_bubbles.append({"fighter": f, "text": text, "t": 0})


func clear() -> void:
	_bubbles.clear()
	_particles.clear()
	_numbers.clear()
	_streaks.clear()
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
	for p in _particles:
		p.life += 1
		var v: Vector2 = p.vel
		match p.kind:
			"dust":
				v *= 0.9
			"peanut":
				v.y += GRAVITY * 0.5
				v.x *= 0.98
			_:
				v.y += GRAVITY
		p.pos += v
		if p.pos.y > p.floor and v.y > 0:
			p.pos.y = p.floor
			v = Vector2(v.x * 0.5, -v.y * 0.35) if p.kind != "dust" else v
		p.vel = v
	_particles = _particles.filter(func(p): return p.life < p.max_life)
	for n in _numbers:
		n.t += 1
	_numbers = _numbers.filter(func(n): return n.t < NUMBER_LIFE)
	for b in _bubbles:
		b.t += 1
	_bubbles = _bubbles.filter(func(b): return b.t < BUBBLE_LIFE)
	for st in _streaks:
		st.t += 1
	_streaks = _streaks.filter(func(st): return st.t < 8)
	_labels = _labels.filter(func(l): return l.t < 50)
	_sparks = _sparks.filter(func(s): return s.t < 10)
	_parries = _parries.filter(func(p): return p.t < 45)
	queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	for b in _bubbles:
		_draw_bubble(font, b)
	for st in _streaks:
		# Tempolinien gegen die Schlagrichtung
		var t: int = st.t
		var base: Vector2 = st.pos
		for k in 4:
			var y := base.y - 9 + k * 6
			var x0: float = base.x - st.dir * (10 + t * 3 + (k % 2) * 6)
			var length := 14 - t
			draw_rect(Rect2(minf(x0, x0 - st.dir * length), y, absf(length), 1), Color(1, 1, 1, 0.8 - t * 0.1))
	for p in _particles:
		var alpha := clampf(float(p.max_life - p.life) / 8.0, 0.0, 1.0)
		var pos: Vector2 = p.pos.floor()
		var size: int = p.size
		match p.kind:
			"dust":
				var grow: int = size + p.life / 5
				draw_rect(Rect2(pos.x - grow / 2, pos.y - grow, grow, grow), Color(p.color, alpha * 0.7))
			"peanut":
				# kleine "S"-Flocke, kippt hin und her
				var flip: bool = (p.life / 6) % 2 == 0
				draw_rect(Rect2(pos.x - 1, pos.y - 2, 3, 2), Color(p.color, alpha))
				draw_rect(Rect2(pos.x + (1 if flip else -2), pos.y, 2, 2), Color(Color("d9cfb8"), alpha))
			_:
				draw_rect(Rect2(pos.x - 1, pos.y - 1, size, size), Color(p.color, alpha))
	for n in _numbers:
		var t: int = n.t
		var alpha := clampf((NUMBER_LIFE - t) / 12.0, 0.0, 1.0)
		var size := 10 + maxi(0, 6 - t) + mini(n.value / 10, 4)  # springt kurz groß auf
		var text := str(n.value)
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var pos: Vector2 = n.pos + Vector2(-w / 2, -mini(t, 20) * 0.6)
		for o in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
			draw_string(font, pos + o, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0.1, 0.08, 0.15, alpha))
		draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(n.color, alpha))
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


func _draw_bubble(font: Font, b: Dictionary) -> void:
	var f: Fighter = b.fighter
	var top := f.data.body_height + (24 if f.data.look == &"forklift" else 6)
	var anchor := Vector2(f.x / World.FP, (f.y - f.h) / World.FP - top)
	var size := 10
	var text_size := font.get_multiline_string_size(b.text, HORIZONTAL_ALIGNMENT_CENTER, BUBBLE_W, size)
	var w := text_size.x + 12
	var h := text_size.y + 8
	# Im Bild halten
	var cam_left := get_viewport().get_canvas_transform().affine_inverse().origin.x
	var x0 := clampf(anchor.x - w / 2, cam_left + 4, cam_left + 636 - w)
	var rect := Rect2(x0, anchor.y - h - 6, w, h)
	rect.position.y = maxf(rect.position.y, 52)
	var pop := minf(1.0, b.t / 5.0)
	var alpha := clampf((BUBBLE_LIFE - b.t) / 20.0, 0.0, 1.0)
	if pop < 1.0:
		rect = rect.grow(-(1.0 - pop) * 6)
	var tail := PackedVector2Array([Vector2(anchor.x - 4, rect.end.y - 1), Vector2(anchor.x + 4, rect.end.y - 1),
			Vector2(anchor.x, minf(rect.end.y + 7, anchor.y + 6))])
	draw_rect(rect.grow(1), Color(0.11, 0.09, 0.15, alpha))
	draw_colored_polygon(tail, Color(0.11, 0.09, 0.15, alpha))
	draw_rect(rect, Color(1, 1, 1, alpha))
	draw_multiline_string(font, Vector2(rect.position.x + 6, rect.position.y + 4 + size), b.text,
			HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 12, size, -1, Color(0.12, 0.08, 0.15, alpha))
