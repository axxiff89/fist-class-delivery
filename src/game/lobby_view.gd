class_name LobbyView
extends Control
## Heldenauswahl: vier Plätze, je Spieler Held, Stufe, Kostüm und "bereit".

var menus: Menus
## Sprite-Vorschau je Platz (für Helden mit Sprite-Sheet).
var previews: Array[Sprite2D] = []


func _process(_delta: float) -> void:
	_update_previews()
	queue_redraw()


func _update_previews() -> void:
	if menus == null or menus.progress == null or menus.heroes.is_empty():
		return
	while previews.size() < World.MAX_PLAYERS:
		var sp := Sprite2D.new()
		sp.centered = false
		sp.region_enabled = true
		sp.material = FighterView.new_sprite_material()
		add_child(sp)
		previews.append(sp)
	for slot in World.MAX_PLAYERS:
		var sp := previews[slot]
		var hero: FighterData = menus.lobby_hero(slot) if menus.lobby_slots[slot] != null else null
		sp.visible = hero != null and hero.sprite != null
		if not sp.visible:
			continue
		var sheet := hero.sprite
		var c := menus.progress.find_costume(hero, menus.lobby_costume(slot))
		sp.texture = sheet.texture
		sp.region_rect = sheet.region(sheet.frame_loop(&"idle", Time.get_ticks_msec() * 60 / 1000))
		sp.offset = -Vector2(sheet.origin)
		sp.position = Vector2(14 + slot * 156 + 74, 56 + 158)
		FighterView.apply_costume(sp.material, sheet, c.color if c != null else Color(0, 0, 0, 0))


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var prog := menus.progress
	for slot in World.MAX_PLAYERS:
		var x := 14 + slot * 156
		var y := 56
		var col := FighterView.PLAYER_COLORS[slot]
		draw_rect(Rect2(x, y, 148, 214), Color(0, 0, 0, 0.5))
		draw_rect(Rect2(x, y, 148, 214), col, false, 1.0)
		draw_string(font, Vector2(x + 6, y + 16), "P%d" % (slot + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, col)
		var s = menus.lobby_slots[slot]
		if s == null:
			var t := (Time.get_ticks_msec() / 500) % 2 == 0
			draw_string(font, Vector2(x, y + 110), tr("J / X: beitreten"), HORIZONTAL_ALIGNMENT_CENTER, 148, 11,
					Color(1, 1, 1, 0.9 if t else 0.5))
			continue
		var hero := menus.lobby_hero(slot)
		var arrows := "▲▼ " if not s.ready else ""
		draw_string(font, Vector2(x + 6, y + 34), arrows + tr(hero.display_name), HORIZONTAL_ALIGNMENT_LEFT, 138, 13, Color.WHITE)
		draw_string(font, Vector2(x + 6, y + 48), tr("Stufe %d") % prog.level_of(hero), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("7cc46a"))
		draw_string(font, Vector2(x + 6, y + 60), tr(hero.tagline), HORIZONTAL_ALIGNMENT_LEFT, 138, 9, Color(1, 1, 1, 0.7))
		# Vorschau der Figur in Kostümfarbe
		var costume := menus.lobby_costume(slot)
		var c := prog.find_costume(hero, costume)
		if hero.sprite == null:
			var body := c.color if c != null else hero.color
			var bh := hero.body_height * 9 / 10
			var bx := x + 74 - hero.body_width / 2
			var by := y + 158 - bh
			draw_rect(Rect2(bx - 1, by - 1, hero.body_width + 2, bh + 2), FighterView.OUTLINE)
			draw_rect(Rect2(bx, by, hero.body_width, bh), body)
			draw_rect(Rect2(bx + 3, by + 3, hero.body_width - 6, 14), FighterView.SKIN)
		var cname := tr(c.display_name) if c != null else tr("Standard")
		var many := menus.costume_options(hero).size() > 1
		var line := ("◀ %s ▶" % cname) if many and not s.ready else cname
		draw_string(font, Vector2(x, y + 166), line, HORIZONTAL_ALIGNMENT_CENTER, 148, 11, Color.WHITE)
		if s.ready:
			draw_rect(Rect2(x + 4, y + 180, 140, 26), Color("2f7d3a"))
			draw_string(font, Vector2(x, y + 198), tr("BEREIT!"), HORIZONTAL_ALIGNMENT_CENTER, 148, 14, Color.WHITE)
		else:
			draw_string(font, Vector2(x, y + 190), tr("Angriff: bereit"), HORIZONTAL_ALIGNMENT_CENTER, 148, 9, Color(1, 1, 1, 0.7))
			draw_string(font, Vector2(x, y + 202), tr("Ausweichen: gehen"), HORIZONTAL_ALIGNMENT_CENTER, 148, 9, Color(1, 1, 1, 0.5))
	var info := tr("Oben/unten: Held   Links/rechts: Kostüm")
	draw_string(font, Vector2(0, 290), info, HORIZONTAL_ALIGNMENT_CENTER, 640, 10, Color(1, 1, 1, 0.6))
	for id in prog.active_modifiers:
		draw_string(font, Vector2(0, 306), tr("Modifikator: %s") % tr(Progress.MODIFIERS[id].name),
				HORIZONTAL_ALIGNMENT_CENTER, 640, 10, Color("e04848"))
	if menus.lobby_countdown >= 0:
		draw_string(font, Vector2(0, 330), tr("Los geht's!"), HORIZONTAL_ALIGNMENT_CENTER, 640, 16, Menus.YELLOW)
	else:
		draw_string(font, Vector2(0, 330), tr("Esc: zurück"), HORIZONTAL_ALIGNMENT_CENTER, 640, 9, Color(1, 1, 1, 0.5))
