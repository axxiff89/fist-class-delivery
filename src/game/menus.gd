class_name Menus
extends CanvasLayer
## Titel, Heldenauswahl, Laden, Optionen, Pause und Knöpfe unter dem
## Ergebnis. Bedienung mit Tastatur (Pfeile, Enter, Esc) oder Controller
## (Steuerkreuz, A, B) über Godots ui_*-Aktionen.
##
## Gibt nur Aktionen nach außen (Signal action), den Spielablauf steuert main.gd.

signal action(name: String)
## Bitte um einen Menü-Sound (blip, select, back).
signal ui_sound(name: StringName)

const YELLOW := Color("ffd23f")
const PANEL := Color(0.05, 0.03, 0.1, 0.88)
## So lange zählt die Heldenauswahl herunter, wenn alle bereit sind.
const LOBBY_COUNTDOWN := 45

var progress: Progress
var router: InputRouter
## Spielbare Helden (Basisdaten).
var heroes: Array[FighterData] = []
## Heldenauswahl je Slot: {"hero": int, "costume": int, "ready": bool, "prev": int} oder null.
var lobby_slots: Array = [null, null, null, null]
var lobby_countdown: int = -1

var _root: Control
var _lobby_view: LobbyView
## Bis zu diesem Frame kein Fokus-Klick (beim Öffnen eines Menüs).
var _quiet_until := 0


func _ready() -> void:
	layer = 10
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.theme = _make_theme()
	add_child(_root)


func clear() -> void:
	for c in _root.get_children():
		c.queue_free()
	_lobby_view = null


# --- Bildschirme ---------------------------------------------------------------

func show_title() -> void:
	clear()
	_dim(0.55)
	_label("FIST CLASS DELIVERY", Vector2(0, 46), 640, 34, YELLOW)
	_label(tr("Haus Abendrot liefert zurück."), Vector2(0, 92), 640, 12, Color.WHITE)
	_label(tr("Trinkgeld: %d") % progress.tips, Vector2(0, 340), 632, 10, YELLOW, HORIZONTAL_ALIGNMENT_RIGHT)
	_buttons(Vector2(240, 140), [
		[tr("Spielen"), "play"], [tr("Laden"), "shop"], [tr("Optionen"), "options"], [tr("Beenden"), "quit"],
	])


## Laden mit drei Seiten: Kostüme, Hausverbesserungen (Freischaltbaum) und
## Extras (Modifikatoren). focus: Aktion des Knopfs mit dem Fokus.
func show_shop(page: String = "costumes", focus: String = "") -> void:
	clear()
	_dim(0.8)
	_label(tr("LADEN"), Vector2(0, 14), 640, 20, YELLOW)
	_label(tr("Trinkgeld: %d") % progress.tips, Vector2(0, 40), 640, 12, YELLOW)
	var tabs := [["costumes", tr("Kostüme")], ["house", tr("Haus Abendrot")], ["extras", tr("Extras")]]
	var tab_entries := []
	for t in tabs:
		tab_entries.append([("▸ " if t[0] == page else "") + t[1], "shop_page:%s" % t[0]])
	var info := _label("", Vector2(20, 316), 600, 10, Color(1, 1, 1, 0.75))
	var tab_buttons := _grid(Vector2(110, 60), tab_entries, 3, 136, 6, focus, info)
	var entries: Array = []
	match page:
		"house":
			for b in Progress.BRANCHES.size():
				_label(tr(Progress.BRANCHES[b]), Vector2(84 + b * 186, 90), 150, 11, Color("7cc46a"))
			for tier in [1, 2, 3]:
				for b in Progress.BRANCHES.size():
					for id in Progress.UPGRADES:
						var u: Dictionary = Progress.UPGRADES[id]
						if u.branch != b or u.tier != tier:
							continue
						var state: String
						if progress.has_upgrade(id):
							state = "✓"
						elif Progress.upgrade_requirement(id) != &"" and not progress.has_upgrade(Progress.upgrade_requirement(id)):
							state = "🔒"
						else:
							state = tr("%d TG") % u.price
						entries.append(["%s  (%s)" % [tr(u.name), state], "upgrade:%s" % id, tr(u.text)])
			_grid(Vector2(84, 108), entries, 3, 150, 12, focus, info)
		"extras":
			for id in Progress.MODIFIERS:
				var m: Dictionary = Progress.MODIFIERS[id]
				var state: String
				if not id in progress.owned_modifiers:
					state = tr("%d Trinkgeld") % m.price
				else:
					state = tr("an") if id in progress.active_modifiers else tr("aus")
				entries.append(["%s (%s)" % [tr(m.name), state], "modifier:%s" % id, tr(m.text)])
			_grid(Vector2(170, 108), entries, 1, 300, 4, focus, info)
		_:
			for hi in heroes.size():
				var hero := heroes[hi]
				for c in hero.costumes:
					var state: String
					if not progress.owns_costume(hero, c.id):
						state = tr("%d TG") % c.price
					elif progress.selected_costume.get(Progress.hero_key(hero), &"") == c.id:
						state = tr("angezogen")
					else:
						state = tr("gekauft")
					entries.append(["%s: %s (%s)" % [tr(hero.display_name), tr(c.display_name), state],
							"costume:%d:%s" % [hi, c.id], tr("Kaufen, anziehen oder ausziehen: Enter / A")])
			_grid(Vector2(40, 96), entries, 2, 276, 3, focus, info)
	_grid(Vector2(250, 290), [[tr("Zurück"), "back", ""]], 1, 140, 4, focus, info)
	if focus == "" and tab_buttons.size() > 0:
		# Fokus auf die gewählte Seite, damit man direkt umschalten kann
		for b in tab_buttons:
			if b.text.begins_with("▸"):
				b.call_deferred("grab_focus")


## Knopfraster. entries: [Text, Aktion, Beschreibung]. Die Beschreibung des
## fokussierten Knopfs erscheint in info. Gibt die Knöpfe zurück.
func _grid(pos: Vector2, entries: Array, columns: int, width: int, gap: int, focus: String, info: Label) -> Array[Button]:
	var grid := GridContainer.new()
	grid.columns = columns
	grid.position = pos
	grid.add_theme_constant_override("h_separation", gap * 3)
	grid.add_theme_constant_override("v_separation", gap)
	_quiet_until = Engine.get_process_frames() + 2
	_root.add_child(grid)
	var out: Array[Button] = []
	for e in entries:
		var b := _button(e[0], e[1])
		b.custom_minimum_size = Vector2(width, 22)
		b.clip_text = true
		b.add_theme_font_size_override("font_size", 10)
		var text: String = e[2] if e.size() > 2 else ""
		b.focus_entered.connect(func(): info.text = text)
		grid.add_child(b)
		out.append(b)
		if e[1] == focus:
			b.call_deferred("grab_focus")
	return out


const SHAKE_NAMES := ["aus", "schwach", "normal"]


## focus: Aktion des Knopfs, der den Fokus bekommt (sonst der erste).
func show_options(focus: String = "") -> void:
	clear()
	_dim(0.75)
	_label(tr("OPTIONEN"), Vector2(0, 22), 640, 22, YELLOW)
	var lang := "Deutsch" if TranslationServer.get_locale().begins_with("de") else "English"
	_buttons(Vector2(200, 62), [
		[tr("Sprache: %s") % lang, "language"],
		[tr("Vollbild: %s") % (tr("an") if progress.fullscreen else tr("aus")), "fullscreen"],
		[tr("Musik: %s") % _percent(progress.music_volume), "music_volume"],
		[tr("Effekte: %s") % _percent(progress.sfx_volume), "sfx_volume"],
		[tr("Stimmen: %s") % _percent(progress.voice_volume), "voice_volume"],
		[tr("Heldensprüche: %s") % (tr("an") if progress.hero_barks else tr("aus")), "hero_barks"],
		[tr("Bildschirmwackeln: %s") % tr(SHAKE_NAMES[progress.screen_shake]), "screen_shake"],
		[tr("Schadenszahlen: %s") % (tr("an") if progress.damage_numbers else tr("aus")), "damage_numbers"],
		[tr("Tastenbelegung"), "controls"],
		[tr("Zurück"), "options_back"],
	], 240, 2, focus)


const ACTION_NAMES := {
	&"left": "Links", &"right": "Rechts", &"up": "Hoch", &"down": "Runter", &"attack": "Angriff",
	&"jump": "Sprung", &"dodge": "Ausweichen", &"special": "Spezial", &"taunt": "Spott / Koop",
}


## Tastenbelegung. waiting: Aktion, für die gerade eine Taste erwartet wird.
func show_controls(focus: String = "", waiting: StringName = &"") -> void:
	clear()
	_dim(0.8)
	_label(tr("TASTENBELEGUNG"), Vector2(0, 8), 640, 18, YELLOW)
	var entries := []
	for a: StringName in InputRouter.ACTIONS:
		var key_text := " / ".join((router.keys[a] as Array).map(func(k): return tr(InputRouter.key_name(k))))
		var pad_text := tr("Stick / Steuerkreuz") if InputRouter.is_direction(a) else InputRouter.button_name(router.pad[a])
		entries.append(["%s:  %s  ·  %s" % [tr(ACTION_NAMES[a]), key_text, pad_text], "bind:%s" % a])
	entries.append([tr("Standard wiederherstellen"), "reset_bindings"])
	entries.append([tr("Zurück"), "controls_back"])
	var hint := tr("Aktion wählen, dann neue Taste oder Controller-Knopf drücken.")
	if waiting != &"":
		hint = tr("Neue Taste oder Knopf für „%s“ drücken … (Esc: abbrechen)") % tr(ACTION_NAMES[waiting])
	_label(hint, Vector2(0, 32), 640, 10, YELLOW if waiting != &"" else Color(1, 1, 1, 0.6))
	_buttons(Vector2(150, 50), entries, 340, 1, focus)


## reason: wer oder was pausiert hat (z. B. "P2 hat pausiert").
func show_pause(reason: String = "", focus: String = "") -> void:
	clear()
	_dim(0.6)
	_label(tr("PAUSE"), Vector2(0, 70), 640, 26, Color.WHITE)
	if reason != "":
		_label(reason, Vector2(0, 104), 640, 11, YELLOW)
	_buttons(Vector2(240, 130), [
		[tr("Weiter"), "resume"], [tr("Optionen"), "pause_options"], [tr("Neu starten"), "restart"],
		[tr("Zum Titel"), "to_title"],
	], 160, 6, focus)


func show_game_over() -> void:
	clear()
	_dim(0.65)
	_label(tr("LIEFERUNG GESCHEITERT"), Vector2(0, 70), 640, 26, Color("e04848"))
	_label(tr("Zustellung nicht möglich. Eine Benachrichtigungskarte liegt im Briefkasten."),
			Vector2(0, 110), 640, 11, Color(1, 1, 1, 0.85))
	_label(tr("Weitermachen halbiert das Trinkgeld dieses Levels."), Vector2(0, 128), 640, 10, YELLOW)
	_buttons(Vector2(240, 160), [
		[tr("Weitermachen"), "continue"], [tr("Neu starten"), "restart"], [tr("Zum Titel"), "to_title"],
	])


func show_results_buttons() -> void:
	clear()
	var row := HBoxContainer.new()
	row.position = Vector2(170, 316)
	row.size = Vector2(300, 28)
	row.add_theme_constant_override("separation", 12)
	_root.add_child(row)
	var first: Button = null
	for e in [[tr("Nochmal"), "restart"], [tr("Zum Titel"), "to_title"]]:
		var b := _button(e[0], e[1])
		b.custom_minimum_size = Vector2(144, 26)
		row.add_child(b)
		if first == null:
			first = b
	_quiet_until = Engine.get_process_frames() + 2
	first.call_deferred("grab_focus")


func show_lobby() -> void:
	clear()
	lobby_slots = [null, null, null, null]
	lobby_countdown = -1
	_dim(0.7)
	_label(tr("WER LIEFERT HEUTE?"), Vector2(0, 22), 640, 20, YELLOW)
	_lobby_view = LobbyView.new()
	_lobby_view.menus = self
	_lobby_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_lobby_view)


func hide_all() -> void:
	clear()


# --- Heldenauswahl ----------------------------------------------------------------

## Kostüm-Auswahl eines Helden: "" (Standard) und alle gekauften Kostüme.
func costume_options(hero: FighterData) -> Array[StringName]:
	var out: Array[StringName] = [&""]
	for c in hero.costumes:
		if progress.owns_costume(hero, c.id):
			out.append(c.id)
	return out


func lobby_hero(slot: int) -> FighterData:
	var s = lobby_slots[slot]
	if s == null:
		return heroes[slot % heroes.size()]
	return heroes[s.hero]


func lobby_costume(slot: int) -> StringName:
	var s = lobby_slots[slot]
	if s == null:
		return &""
	var opts := costume_options(lobby_hero(slot))
	return opts[clampi(s.costume, 0, opts.size() - 1)]


func _default_costume(hero: FighterData) -> int:
	var current: StringName = progress.selected_costume.get(Progress.hero_key(hero), &"")
	return maxi(costume_options(hero).find(current), 0)


## Ein Tick der Heldenauswahl: Beitreten, Kostüm wählen, bereit melden.
## Gibt true zurück, wenn das Spiel starten soll.
func lobby_tick(router: InputRouter) -> bool:
	for slot in router.poll_joins():
		ui_sound.emit(&"select")
		var hi := slot % heroes.size()
		lobby_slots[slot] = {"hero": hi, "costume": _default_costume(heroes[hi]), "ready": false, "prev": 0xFFFF}
	var joined := 0
	var ready := 0
	for slot in World.MAX_PLAYERS:
		var s = lobby_slots[slot]
		if s == null:
			continue
		var bits := router.read_device(router.slot_device[slot])
		var pressed: int = bits & ~s.prev
		s.prev = bits
		if not s.ready and pressed & (InputBits.UP | InputBits.DOWN):
			var step := -1 if pressed & InputBits.UP else 1
			s.hero = (s.hero + step + heroes.size()) % heroes.size()
			s.costume = _default_costume(heroes[s.hero])
			ui_sound.emit(&"blip")
		var n := costume_options(heroes[s.hero]).size()
		if not s.ready and pressed & (InputBits.LEFT | InputBits.RIGHT) and n > 1:
			s.costume = (s.costume + (n - 1 if pressed & InputBits.LEFT else 1)) % n
			ui_sound.emit(&"blip")
		if pressed & (InputBits.ATTACK | InputBits.JUMP) and not s.ready:
			s.ready = true
			ui_sound.emit(&"select")
		if pressed & InputBits.DODGE:
			ui_sound.emit(&"back")
			if s.ready:
				s.ready = false
			else:
				lobby_slots[slot] = null
				router.slot_device[slot] = InputRouter.NONE
				continue
		joined += 1
		if s.ready:
			ready += 1
	if joined > 0 and ready == joined:
		if lobby_countdown < 0:
			lobby_countdown = LOBBY_COUNTDOWN
		lobby_countdown -= 1
		if lobby_countdown <= 0:
			return true
	else:
		lobby_countdown = -1
	if _lobby_view != null:
		_lobby_view.queue_redraw()
	return false


# --- Bausteine ----------------------------------------------------------------------

func _dim(alpha: float) -> void:
	var r := ColorRect.new()
	r.color = Color(0.04, 0.02, 0.08, alpha)
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(r)


func _label(text: String, pos: Vector2, width: int, size: int, color: Color,
		align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = Vector2(width, size + 8)
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	_root.add_child(l)
	return l


func _button(text: String, act: String) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(func():
		ui_sound.emit(&"back" if act in ["back", "to_title", "resume"] else &"select")
		action.emit(act))
	b.focus_entered.connect(func():
		if Engine.get_process_frames() > _quiet_until:
			ui_sound.emit(&"blip"))
	return b


func _percent(v: int) -> String:
	return "%d %%" % v if v > 0 else tr("aus")


## Senkrechte Knopfliste, der erste bekommt den Fokus.
func _buttons(pos: Vector2, entries: Array, width: int = 160, gap: int = 6, focus: String = "") -> void:
	var box := VBoxContainer.new()
	box.position = pos
	box.size = Vector2(width, 0)
	box.add_theme_constant_override("separation", gap)
	_quiet_until = Engine.get_process_frames() + 2
	_root.add_child(box)
	var first: Button = null
	for e in entries:
		var b := _button(e[0], e[1])
		b.custom_minimum_size = Vector2(width, 24 if gap >= 6 else 20)
		box.add_child(b)
		if first == null or e[1] == focus:
			first = b
	if first != null:
		first.call_deferred("grab_focus")


func _make_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 12
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("2b2140")
	normal.border_color = Color("4a4358")
	normal.set_border_width_all(1)
	normal.set_content_margin_all(4)
	var focus := normal.duplicate()
	focus.bg_color = Color("4a3a6a")
	focus.border_color = YELLOW
	focus.set_border_width_all(2)
	var hover := focus.duplicate()
	t.set_stylebox("normal", "Button", normal)
	t.set_stylebox("hover", "Button", hover)
	t.set_stylebox("pressed", "Button", focus)
	t.set_stylebox("focus", "Button", focus)
	t.set_color("font_color", "Button", Color.WHITE)
	t.set_color("font_focus_color", "Button", YELLOW)
	t.set_color("font_hover_color", "Button", YELLOW)
	return t
