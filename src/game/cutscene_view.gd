class_name CutsceneView
extends CanvasLayer
## Kurze Zwischenszene: Hintergrund, Porträt, Name und Text, der Buchstabe
## für Buchstabe erscheint. Weiter mit Angriff/Enter, überspringen mit
## Esc/Start. Meldet das Ende über das Signal finished.

signal finished
## Eine neue Zeile beginnt (für die Brabbel-Stimme).
signal line_started(who: StringName, text: String)

const YELLOW := Color("ffd23f")
const OUTLINE := Color("1d1626")
const PANEL := Color(0.05, 0.03, 0.1, 0.92)
## Zeichen pro Frame
const TYPE_SPEED := 0.75

## Sprecher -> FighterData (für das Porträt aus dem Sprite-Sheet)
var portraits: Dictionary = {}
var lines: Array = []
var index: int = 0
var _shown: float = 0.0
var _age: int = 0
var _canvas: Control


func _ready() -> void:
	layer = 9
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_scene)
	add_child(_canvas)
	visible = false


func play(scene: Array) -> void:
	lines = scene
	index = 0
	_shown = 0.0
	_age = 0
	visible = not lines.is_empty()
	if lines.is_empty():
		finished.emit()
	else:
		line_started.emit(lines[0].who, current_text())


func is_playing() -> bool:
	return visible


func current_text() -> String:
	return tr(lines[index].text) if index < lines.size() else ""


## Angriff/Enter: Zeile fertig schreiben, sonst nächste Zeile.
func advance() -> void:
	if not visible:
		return
	if _shown < current_text().length():
		_shown = current_text().length()
		return
	index += 1
	_shown = 0.0
	if index >= lines.size():
		_end()
	else:
		line_started.emit(lines[index].who, current_text())


func skip() -> void:
	if visible:
		_end()


func _end() -> void:
	visible = false
	lines = []
	finished.emit()


func _process(_delta: float) -> void:
	if not visible:
		return
	_age += 1
	_shown = minf(_shown + TYPE_SPEED, current_text().length())
	_canvas.queue_redraw()


func _draw_scene() -> void:
	if index >= lines.size():
		return
	var line: Dictionary = lines[index]
	var c := _canvas
	match line.get("place", &"home"):
		&"yard":
			_draw_yard(c)
		_:
			_draw_home(c)
	# Textkasten
	var box := Rect2(12, 246, 616, 102)
	c.draw_rect(box.grow(2), OUTLINE)
	c.draw_rect(box, PANEL)
	c.draw_rect(Rect2(box.position.x, box.position.y, box.size.x, 2), YELLOW)
	# Porträt
	var pr := Rect2(20, 254, 86, 86)
	c.draw_rect(pr.grow(1), OUTLINE)
	c.draw_rect(pr, Color("2b2140"))
	_draw_portrait(c, line.who, pr)
	var font := ThemeDB.fallback_font
	c.draw_string(font, Vector2(118, 270), tr(Story.NAMES.get(line.who, "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, YELLOW)
	var text := current_text().substr(0, int(_shown))
	c.draw_multiline_string(font, Vector2(118, 290), text, HORIZONTAL_ALIGNMENT_LEFT, 498, 12, -1, Color.WHITE)
	if _shown >= current_text().length() and (_age / 20) % 2 == 0:
		c.draw_string(font, Vector2(606, 340), "▼", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, YELLOW)
	c.draw_string(font, Vector2(118, 342), tr("Weiter: Angriff / Enter   ·   Überspringen: Esc / Start"),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1, 1, 1, 0.45))
	c.draw_string(font, Vector2(560, 342), "%d/%d" % [index + 1, lines.size()], HORIZONTAL_ALIGNMENT_LEFT, -1, 9,
			Color(1, 1, 1, 0.45))


func _draw_portrait(c: CanvasItem, who: StringName, r: Rect2) -> void:
	var d: FighterData = portraits.get(who)
	if d != null and d.sprite != null:
		var sheet := d.sprite
		var src := sheet.region(sheet.frame_at(&"idle", 0))
		# Kopf und Oberkörper: oberer Teil des Bildes, Figur steht unten mittig
		var fh := sheet.frame_size.y
		var top := maxf(0.0, float(sheet.origin.y) - float(d.body_height) - 6.0)
		var crop := Rect2(src.position.x + (sheet.frame_size.x - fh * 0.55) / 2.0, src.position.y + top,
				fh * 0.55, fh * 0.55)
		c.draw_texture_rect_region(sheet.texture, r.grow(-3), crop)
		return
	# Schwester Gerda: Haube, Brille, freundliches Lächeln
	var cx := r.get_center().x
	c.draw_rect(Rect2(cx - 22, r.end.y - 26, 44, 26), Color("7cb8d9"))  # Kittel
	c.draw_rect(Rect2(cx - 4, r.end.y - 26, 8, 10), Color.WHITE)
	c.draw_rect(Rect2(cx - 16, r.position.y + 22, 32, 36).grow(1), OUTLINE)
	c.draw_rect(Rect2(cx - 16, r.position.y + 22, 32, 36), Color("f2c29c"))
	c.draw_rect(Rect2(cx - 18, r.position.y + 14, 36, 12), Color("8a5a3c"))  # Haare
	c.draw_rect(Rect2(cx - 14, r.position.y + 6, 28, 10).grow(1), OUTLINE)
	c.draw_rect(Rect2(cx - 14, r.position.y + 6, 28, 10), Color.WHITE)  # Haube
	c.draw_rect(Rect2(cx - 2, r.position.y + 8, 4, 6), Color("e04848"))
	c.draw_rect(Rect2(cx - 2 - 6, r.position.y + 10, 16, 2), Color("e04848"))
	for ex in [cx - 9, cx + 3]:
		c.draw_rect(Rect2(ex, r.position.y + 34, 7, 6), OUTLINE)
		c.draw_rect(Rect2(ex + 1, r.position.y + 35, 5, 4), Color("dfe8f2"))
		c.draw_rect(Rect2(ex + 3, r.position.y + 36, 2, 2), OUTLINE)
	c.draw_rect(Rect2(cx - 6, r.position.y + 48, 12, 2), Color("b04848"))


func _draw_home(c: CanvasItem) -> void:
	# Gemeinschaftsraum Haus Abendrot: Tapete, Fenster zur Dimensionskreuzung,
	# Uhr, Sessel, leerer Puddingkühlschrank, Fahrstuhl
	c.draw_rect(Rect2(0, 0, 640, 360), Color("4f6b5a"))
	for x in range(0, 640, 24):
		c.draw_rect(Rect2(x, 0, 10, 200), Color("587663"))
	c.draw_rect(Rect2(0, 200, 640, 160), Color("7a5236"))
	for x in range(0, 640, 40):
		c.draw_rect(Rect2(x, 200, 1, 160), Color("664430"))
	c.draw_rect(Rect2(0, 196, 640, 6), Color("3b2a1c"))
	# Fenster mit Dimensionswirbel
	var win := Rect2(60, 40, 130, 100)
	c.draw_rect(win.grow(4), Color("e8dcc0"))
	c.draw_rect(win, Color("2a1846"))
	for i in 5:
		var a := _age * 0.02 + i * 1.3
		c.draw_arc(win.get_center(), 10.0 + i * 9.0, a, a + 2.4, 16, Color("b07cf0", 0.8 - i * 0.12), 3.0)
	for s in [[78, 52], [170, 60], [100, 122], [160, 126], [120, 48]]:
		c.draw_rect(Rect2(s[0], s[1], 2, 2), Color.WHITE)
	c.draw_rect(Rect2(win.get_center().x - 1, win.position.y, 3, win.size.y), Color("e8dcc0"))
	c.draw_rect(Rect2(win.position.x, win.get_center().y - 1, win.size.x, 3), Color("e8dcc0"))
	# Uhr: 14:58
	var clock := Vector2(320, 60)
	c.draw_circle(clock, 20, OUTLINE)
	c.draw_circle(clock, 18, Color("f4efe1"))
	c.draw_line(clock, clock + Vector2(9, 3), OUTLINE, 2.0)
	c.draw_line(clock, clock + Vector2(-2, -15), OUTLINE, 2.0)
	# Sessel
	c.draw_rect(Rect2(230, 150, 90, 60).grow(1), OUTLINE)
	c.draw_rect(Rect2(230, 150, 90, 60), Color("a34a4a"))
	c.draw_rect(Rect2(240, 128, 70, 34), Color("b85a5a"))
	c.draw_rect(Rect2(236, 206, 6, 10), OUTLINE)
	c.draw_rect(Rect2(308, 206, 6, 10), OUTLINE)
	# Kühlschrank „PUDDING“
	var fr := Rect2(400, 70, 70, 136)
	c.draw_rect(fr.grow(1), OUTLINE)
	c.draw_rect(fr, Color("dfe8f2"))
	c.draw_rect(Rect2(fr.position.x, fr.position.y + 44, fr.size.x, 2), Color("9aa4b4"))
	c.draw_rect(Rect2(fr.end.x - 10, fr.position.y + 20, 4, 18), Color("9aa4b4"))
	c.draw_rect(Rect2(fr.position.x + 8, fr.position.y + 60, 54, 16), YELLOW)
	c.draw_string(ThemeDB.fallback_font, Vector2(fr.position.x + 11, fr.position.y + 73), "PUDDING",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 10, OUTLINE)
	# Fahrstuhl = Dimensionsportal
	var lift := Rect2(510, 50, 100, 150)
	c.draw_rect(lift.grow(3), Color("8a8f9e"))
	c.draw_rect(lift, Color("3a3550"))
	var glow := 0.4 + 0.2 * sin(_age * 0.08)
	c.draw_rect(Rect2(lift.get_center().x - 2, lift.position.y, 4, lift.size.y), Color("b07cf0", glow))
	c.draw_rect(Rect2(lift.position.x + 30, lift.position.y - 22, 40, 14), OUTLINE)
	c.draw_string(ThemeDB.fallback_font, Vector2(lift.position.x + 33, lift.position.y - 11), "∞ ▲▼",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("ff9b3d"))


func _draw_yard(c: CanvasItem) -> void:
	# Verladehof bei Nacht, der Stapler qualmt
	c.draw_rect(Rect2(0, 0, 640, 360), Color("1d1a33"))
	for s in [[40, 30], [120, 70], [300, 20], [460, 50], [580, 26], [520, 90], [210, 100]]:
		c.draw_rect(Rect2(s[0], s[1], 2, 2), Color(1, 1, 1, 0.7))
	var cols := [Color("b5473a"), Color("3f6fb0"), Color("c89a2c"), Color("2f7a62")]
	for i in 6:
		var cr := Rect2(i * 110 - 10, 110 + (i % 2) * 30, 100, 90 - (i % 2) * 30)
		c.draw_rect(cr, cols[i % cols.size()])
		for x in range(int(cr.position.x) + 8, int(cr.end.x) - 4, 12):
			c.draw_rect(Rect2(x, cr.position.y + 6, 3, cr.size.y - 12), Color(0, 0, 0, 0.18))
	c.draw_rect(Rect2(0, 200, 640, 160), Color("3e3b48"))
	for x in range(0, 640, 80):
		c.draw_rect(Rect2(x + 10, 228, 40, 4), Color("d8d0b8"))
	# kaputter Stapler
	c.draw_rect(Rect2(250, 160, 90, 40).grow(1), OUTLINE)
	c.draw_rect(Rect2(250, 160, 90, 40), Color("d98c2b"))
	c.draw_rect(Rect2(336, 110, 6, 92), Color("949aac"))
	c.draw_rect(Rect2(340, 196, 40, 4), Color("949aac"))
	for w in [264, 320]:
		c.draw_circle(Vector2(w, 202), 12, OUTLINE)
	for i in 3:
		var t := fmod(_age * 0.5 + i * 20.0, 60.0)
		c.draw_circle(Vector2(270 - t * 0.3, 150 - t), 6 + t * 0.15, Color(0.85, 0.85, 0.9, 0.5 - t / 140.0))
