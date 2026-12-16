class_name HudView
extends Node2D
## Lebensbalken, Combo-Zähler und Hilfetexte. Liest nur den Spielzustand.

var world: World
var router: InputRouter
var debug_draw: bool = false
var paused: bool = false
## Weißer Blitz beim Super (Frames).
var flash: int = 0
## Großer Schriftzug (Abschnittsname), Restdauer in Frames.
var _banner := ""
var _banner_t := 0
## Stufe je Slot (zur Anzeige).
var levels: Array[int] = [1, 1, 1, 1]
## Ergebnisbildschirm (leer = keiner).
var results: Array[Dictionary] = []
var _results_tips := 0
## Lieferaufträge zu Levelbeginn groß zeigen, Restdauer in Frames.
var _orders_t := 0
## Im Pausemenü: Auftragstafel ausblenden (läuft danach weiter).
var hide_orders := false
const ORDERS_INTRO_FRAMES := 420

const RANKS := [[35, "S"], [20, "A"], [10, "B"], [5, "C"], [2, "D"]]


func show_results(res: Array[Dictionary], total_tips: int) -> void:
	results = res
	_results_tips = total_tips


static func combo_rank(hits: int) -> String:
	for r in RANKS:
		if hits >= r[0]:
			return r[1]
	return ""


func show_orders() -> void:
	_orders_t = ORDERS_INTRO_FRAMES


func show_banner(text: String) -> void:
	_banner = text
	_banner_t = 150


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if world == null:
		return
	var font := ThemeDB.fallback_font
	if world.slowmo_timer > 0:
		draw_rect(Rect2(0, 0, 640, 360), Color(0.4, 0.6, 1.0, 0.08))
	for slot in World.MAX_PLAYERS:
		var x := 6 + slot * 158
		var p := world.players[slot]
		var col := FighterView.PLAYER_COLORS[slot]
		draw_rect(Rect2(x, 4, 150, 40), Color(0, 0, 0, 0.45))
		if p == null:
			draw_string(font, Vector2(x + 4, 16), tr("P%d  Beitreten:") % (slot + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, col)
			draw_string(font, Vector2(x + 4, 28), tr("J / X-Taste drücken"), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1, 1, 1, 0.7))
			continue
		draw_string(font, Vector2(x + 4, 15), tr("P%d %s St.%d") % [slot + 1, tr(p.data.display_name), levels[slot]], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, col)
		var name_w := font.get_string_size(tr("P%d %s St.%d") % [slot + 1, tr(p.data.display_name), levels[slot]],
				HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		var dev := tr(router.device_name(slot))
		var dev_w := font.get_string_size(dev, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		if p.super_meter < Fighter.SUPER_MAX and name_w + dev_w + 8 < 142:
			draw_string(font, Vector2(x + 146 - dev_w, 15), dev, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1, 1, 1, 0.6))
		draw_rect(Rect2(x + 4, 20, 142, 8), Color("1d1626"))
		draw_rect(Rect2(x + 5, 21, 140 * p.hp / p.max_hp, 6), Color("5fd068"))
		# Energie für Spezialangriffe, Markierung = Kosten eines Spezials
		draw_rect(Rect2(x + 4, 29, 142, 5), Color("1d1626"))
		draw_rect(Rect2(x + 5, 30, 140 * p.energy / p.data.max_energy, 3), Color("4f9fe0"))
		if p.data.special != null:
			var cost := p.data.special.energy_cost
			var ready := p.energy >= cost
			draw_rect(Rect2(x + 5 + 140 * cost / p.data.max_energy, 29, 1, 5), Color.WHITE if ready else Color(1, 1, 1, 0.35))
		# Super-Leiste
		if p.data.super_attack != null:
			draw_rect(Rect2(x + 4, 35, 142, 6), Color("1d1626"))
			var full := p.super_meter >= Fighter.SUPER_MAX
			var blink := full and (world.tick_count / 8) % 2 == 0
			var sc := Color("fff3a0") if blink else Color("ffd23f")
			var cap := p.super_cap()
			draw_rect(Rect2(x + 5, 36, 140 * p.super_meter / cap, 4), sc)
			for seg in range(1, cap / Fighter.SUPER_MAX):
				draw_rect(Rect2(x + 5 + 140 * seg * Fighter.SUPER_MAX / cap, 35, 1, 6), Color.WHITE)
			if full:
				draw_string(font, Vector2(x + 110, 15), tr("SUPER!"), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("ffd23f"))
		# Leben als kleine Herzen unter der Leiste
		for k in p.lives:
			_heart(Vector2(x + 4 + k * 9, 46), Color("e06fa8"))
		if p.lives == 0:
			draw_string(font, Vector2(x + 4, 54), tr("RAUS"), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("e04848"))
		if p.combo_hits >= 2:
			draw_string(font, Vector2(x + 4, 68), tr("%d TREFFER %s") % [p.combo_hits, combo_rank(p.combo_hits)],
					HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("ffd23f"))

	if not results.is_empty():
		# Ergebnisbildschirm: nichts anderes darüber oder darunter zeichnen
		_draw_results(font)
		return
	# Boss-Leiste unten
	var boss := world.boss
	if boss != null and boss.is_alive():
		draw_rect(Rect2(120, 318, 400, 22), Color(0, 0, 0, 0.55))
		draw_string(font, Vector2(126, 329), tr("FRITZ GABELMANN, LAGERLEITER"), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("ffd23f"))
		draw_rect(Rect2(124, 331, 392, 6), Color("1d1626"))
		draw_rect(Rect2(125, 332, 390 * boss.hp / boss.max_hp, 4), Color("e04848"))
		for mark in [1, 2]:
			draw_rect(Rect2(125 + 390 * mark / 3, 330, 1, 8), Color.WHITE)
	if world.boss_defeated:
		draw_string(font, Vector2(0, 110), tr("PUDDING GERETTET!"), HORIZONTAL_ALIGNMENT_CENTER, 640, 24, Color("ffd23f"))
	var where := tr("Welle %d") % world.wave_number
	var sec := world.current_section()
	if sec != null:
		where = tr("Abschnitt %d/%d %s   Welle %d/%d") % [world.section_index + 1, world.level.sections.size(),
			tr(sec.title), mini(world.section_wave, sec.waves.size()), sec.waves.size()]
		# Weiter-Pfeil, solange es nach rechts geht
		if world.level_phase == World.LevelPhase.ADVANCE and (world.tick_count / 20) % 2 == 0:
			draw_string(font, Vector2(560, 190), tr("LOS ▶"), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("ffd23f"))
	# Lieferaufträge, solange man zur nächsten Arena läuft
	if sec != null and world.level_phase == World.LevelPhase.ADVANCE and _orders_t == 0:
		for i in world.level.orders.size():
			var done := world.orders_done[i]
			draw_string(font, Vector2(8, 300 + i * 12), "%s %s" % ["[x]" if done else "[ ]", tr(world.level.orders[i].text)],
					HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("7cc46a") if done else Color(1, 1, 1, 0.75))
	if _orders_t > 0 and not hide_orders and world.level != null and not world.level.orders.is_empty():
		_orders_t -= 1
		var a := minf(1.0, _orders_t / 30.0)
		var n := world.level.orders.size()
		var box := Rect2(150, 54, 340, 26 + n * 13)
		draw_rect(box, Color(0.05, 0.03, 0.1, 0.75 * a))
		draw_rect(box, Color(1, 0.82, 0.25, 0.6 * a), false, 1.0)
		draw_string(font, Vector2(box.position.x, 68), tr("LIEFERAUFTRÄGE – Bonus-Trinkgeld"),
				HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 11, Color(1, 0.82, 0.25, a))
		for i in n:
			var o = world.level.orders[i]
			draw_string(font, Vector2(box.position.x + 12, 84 + i * 13), "[ ] %s (+%d)" % [tr(o.text), o.tips],
					HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 24, 10, Color(1, 1, 1, 0.9 * a))
	if _banner_t > 0:
		_banner_t -= 1
		var alpha := minf(1.0, _banner_t / 30.0)
		draw_rect(Rect2(0, 140, 640, 44), Color(0, 0, 0, 0.5 * alpha))
		draw_string(font, Vector2(0, 172), _banner, HORIZONTAL_ALIGNMENT_CENTER, 640, 24, Color(1, 0.82, 0.25, alpha))
	var info := tr("%s   Gegner %d   Angriffs-Tokens %d/%d") % [
		where, world.enemy_count(), world.tokens.holders.size(), world.tokens.max_tokens]
	draw_string(font, Vector2(6, 354), info, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1, 1, 1, 0.6))
	var help := tr("F1 Hitboxen%s  F2 Pause  F3 Einzelbild  F5 Neustart") % (tr(" an") if debug_draw else "")
	draw_string(font, Vector2(0, 354), help, HORIZONTAL_ALIGNMENT_RIGHT, 634, 8, Color(1, 1, 1, 0.6))
	if flash > 0:
		flash -= 1
		draw_rect(Rect2(0, 0, 640, 360), Color(1, 1, 1, 0.08 * flash))
	if paused:
		draw_string(font, Vector2(0, 180), tr("PAUSE"), HORIZONTAL_ALIGNMENT_CENTER, 640, 24, Color.WHITE)


## Pixel-Herz, 7x6.
func _heart(pos: Vector2, color: Color) -> void:
	var rows := [".##.##.", "#######", "#######", ".#####.", "..###..", "...#..."]
	for y in rows.size():
		for x in rows[y].length():
			if rows[y][x] == "#":
				draw_rect(Rect2(pos + Vector2(x, y), Vector2.ONE), color)


func _draw_results(font: Font) -> void:
	draw_rect(Rect2(0, 0, 640, 360), Color(0.05, 0.03, 0.1, 0.55))
	draw_rect(Rect2(40, 48, 560, 262), Color(0.05, 0.03, 0.1, 0.95))
	draw_string(font, Vector2(40, 72), tr("LIEFERUNG ABGESCHLOSSEN"), HORIZONTAL_ALIGNMENT_CENTER, 560, 18, Color("ffd23f"))
	var col_w := 560 / maxi(results.size(), 1)
	for i in results.size():
		var r: Dictionary = results[i]
		var st: PlayerStats = r.stats
		var x := 40 + i * col_w + 12
		var w := col_w - 20
		var c := FighterView.PLAYER_COLORS[r.slot]
		var lines := [
			"P%d %s" % [r.slot + 1, tr(r.hero)],
			tr("K.o.: %d   Paraden: %d") % [st.kos, st.parries],
			tr("Längste Combo: %d %s") % [st.max_combo, combo_rank(st.max_combo)],
			tr("Bandwürfe: %d   Versandt: %d") % [st.band_throws, st.shipped],
			tr("Erfahrung: +%d") % r.xp,
			tr("Trinkgeld: +%d") % r.tips,
		]
		var y := 94
		for k in lines.size():
			y = _wrapped(font, lines[k], x, y, w, 10, 12, c if k == 0 else Color.WHITE)
		y += 6
		var lvl_text := tr("Stufe %d") % r.level
		if r.level > r.old_level:
			lvl_text = tr("STUFE %d ERREICHT!") % r.level
		y = _wrapped(font, lvl_text, x, y, w, 12, 14, Color("7cc46a"))
		var next := Progress.xp_to_next(r.total_xp)
		if next > 0:
			y = _wrapped(font, tr("noch %d bis Stufe %d") % [next, r.level + 1], x, y, w, 9, 11, Color(1, 1, 1, 0.6))
		for k in r.unlocked.size():
			y = _wrapped(font, tr(r.unlocked[k]), x, y + 2, w, 9, 11, Color("ffd23f"))
	if world.level != null:
		draw_line(Vector2(52, 246), Vector2(588, 246), Color(1, 1, 1, 0.15))
		for i in world.level.orders.size():
			var done := world.orders_done[i]
			draw_string(font, Vector2(56, 260 + i * 12), "%s %s (+%d)" % ["[x]" if done else "[ ]",
					tr(world.level.orders[i].text), world.level.orders[i].tips], HORIZONTAL_ALIGNMENT_LEFT, 380, 9,
					Color("7cc46a") if done else Color(1, 1, 1, 0.6))
	if world.continues > 0:
		draw_string(font, Vector2(56, 302), tr("Weitergemacht: %d× (Trinkgeld halbiert)") % world.continues,
				HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("e06fa8"))
	draw_string(font, Vector2(40, 302), tr("Trinkgeld gesamt: %d") % _results_tips,
			HORIZONTAL_ALIGNMENT_RIGHT, 548, 10, Color("ffd23f"))


## Text mit Zeilenumbruch in einer Spalte; gibt die nächste freie Zeile zurück.
func _wrapped(font: Font, text: String, x: int, y: int, width: int, size: int, line_h: int, color: Color) -> int:
	var words := text.split(" ")
	var line := ""
	for word in words:
		var test := word if line == "" else line + " " + word
		if line != "" and font.get_string_size(test, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
			draw_string(font, Vector2(x, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
			y += line_h
			line = word
		else:
			line = test
	if line != "":
		draw_string(font, Vector2(x, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
		y += line_h
	return y
