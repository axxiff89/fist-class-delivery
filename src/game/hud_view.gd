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
			draw_string(font, Vector2(x + 4, 16), "P%d  Beitreten:" % (slot + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, col)
			draw_string(font, Vector2(x + 4, 28), "J / X-Taste drücken", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1, 1, 1, 0.7))
			continue
		draw_string(font, Vector2(x + 4, 15), "P%d %s" % [slot + 1, p.data.display_name], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, col)
		if p.super_meter < Fighter.SUPER_MAX:
			draw_string(font, Vector2(x + 96, 15), router.device_name(slot), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1, 1, 1, 0.6))
		draw_rect(Rect2(x + 4, 20, 142, 8), Color("1d1626"))
		draw_rect(Rect2(x + 5, 21, 140 * p.hp / p.data.max_hp, 6), Color("5fd068"))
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
			draw_rect(Rect2(x + 5, 36, 140 * p.super_meter / Fighter.SUPER_MAX, 4), sc)
			if full:
				draw_string(font, Vector2(x + 110, 15), "SUPER!", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("ffd23f"))
		if p.combo_hits >= 2:
			draw_string(font, Vector2(x + 4, 58), "%d TREFFER" % p.combo_hits, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("ffd23f"))

	# Boss-Leiste unten
	var boss := world.boss
	if boss != null and boss.is_alive():
		draw_rect(Rect2(120, 318, 400, 22), Color(0, 0, 0, 0.55))
		draw_string(font, Vector2(126, 329), "FRITZ GABELMANN, LAGERLEITER", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("ffd23f"))
		draw_rect(Rect2(124, 331, 392, 6), Color("1d1626"))
		draw_rect(Rect2(125, 332, 390 * boss.hp / boss.data.max_hp, 4), Color("e04848"))
		for mark in [1, 2]:
			draw_rect(Rect2(125 + 390 * mark / 3, 330, 1, 8), Color.WHITE)
	if world.boss_defeated:
		draw_string(font, Vector2(0, 110), "PUDDING GERETTET!", HORIZONTAL_ALIGNMENT_CENTER, 640, 24, Color("ffd23f"))
	var where := "Welle %d" % world.wave_number
	var sec := world.current_section()
	if sec != null:
		where = "Abschnitt %d/%d %s   Welle %d/%d" % [world.section_index + 1, world.level.sections.size(),
			sec.title, mini(world.section_wave, sec.waves.size()), sec.waves.size()]
		# Weiter-Pfeil, solange es nach rechts geht
		if world.level_phase == World.LevelPhase.ADVANCE and (world.tick_count / 20) % 2 == 0:
			draw_string(font, Vector2(560, 190), "LOS ▶", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("ffd23f"))
	if _banner_t > 0:
		_banner_t -= 1
		var alpha := minf(1.0, _banner_t / 30.0)
		draw_rect(Rect2(0, 140, 640, 44), Color(0, 0, 0, 0.5 * alpha))
		draw_string(font, Vector2(0, 172), _banner, HORIZONTAL_ALIGNMENT_CENTER, 640, 24, Color(1, 0.82, 0.25, alpha))
	var info := "%s   Gegner %d   Angriffs-Tokens %d/%d" % [
		where, world.enemy_count(), world.tokens.holders.size(), world.tokens.max_tokens]
	draw_string(font, Vector2(6, 354), info, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1, 1, 1, 0.6))
	var help := "F1 Hitboxen%s  F2 Pause  F3 Einzelbild  F5 Neustart" % (" an" if debug_draw else "")
	draw_string(font, Vector2(0, 354), help, HORIZONTAL_ALIGNMENT_RIGHT, 634, 8, Color(1, 1, 1, 0.6))
	if flash > 0:
		flash -= 1
		draw_rect(Rect2(0, 0, 640, 360), Color(1, 1, 1, 0.08 * flash))
	if paused:
		draw_string(font, Vector2(0, 180), "PAUSE", HORIZONTAL_ALIGNMENT_CENTER, 640, 24, Color.WHITE)
