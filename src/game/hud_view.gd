class_name HudView
extends Node2D
## Lebensbalken, Combo-Zähler und Hilfetexte. Liest nur den Spielzustand.

var world: World
var router: InputRouter
var debug_draw: bool = false
var paused: bool = false


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if world == null:
		return
	var font := ThemeDB.fallback_font
	for slot in World.MAX_PLAYERS:
		var x := 6 + slot * 158
		var p := world.players[slot]
		var col := FighterView.PLAYER_COLORS[slot]
		draw_rect(Rect2(x, 4, 150, 30), Color(0, 0, 0, 0.45))
		if p == null:
			draw_string(font, Vector2(x + 4, 16), "P%d  Beitreten:" % (slot + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, col)
			draw_string(font, Vector2(x + 4, 28), "J / X-Taste drücken", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1, 1, 1, 0.7))
			continue
		draw_string(font, Vector2(x + 4, 15), "P%d %s" % [slot + 1, p.data.display_name], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, col)
		draw_string(font, Vector2(x + 96, 15), router.device_name(slot), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1, 1, 1, 0.6))
		draw_rect(Rect2(x + 4, 20, 142, 8), Color("1d1626"))
		draw_rect(Rect2(x + 5, 21, 140 * p.hp / p.data.max_hp, 6), Color("5fd068"))
		if p.combo_hits >= 2:
			draw_string(font, Vector2(x + 4, 50), "%d TREFFER" % p.combo_hits, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("ffd23f"))

	var info := "Welle %d   Gegner %d   Angriffs-Tokens %d/%d" % [
		world.wave_number, world.enemy_count(), world.tokens.holders.size(), world.tokens.max_tokens]
	draw_string(font, Vector2(6, 354), info, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1, 1, 1, 0.6))
	var help := "F1 Hitboxen%s  F2 Pause  F3 Einzelbild  F5 Neustart" % (" an" if debug_draw else "")
	draw_string(font, Vector2(0, 354), help, HORIZONTAL_ALIGNMENT_RIGHT, 634, 8, Color(1, 1, 1, 0.6))
	if paused:
		draw_string(font, Vector2(0, 180), "PAUSE", HORIZONTAL_ALIGNMENT_CENTER, 640, 24, Color.WHITE)
