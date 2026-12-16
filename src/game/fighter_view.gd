class_name FighterView
extends Node2D
## Darstellung einer Figur: Pixel-Art-Sprite, wenn die Figur ein Sprite-Sheet
## hat, sonst Platzhalter aus Rechtecken.
##
## Liest nur den Zustand der Simulation, ändert ihn nie.

const PLAYER_COLORS: Array[Color] = [
	Color("e8a33d"), Color("4fb3d9"), Color("7cc46a"), Color("e06fa8"),
]
const OUTLINE := Color("1d1626")
const SKIN := Color("f1c9a5")
const PALETTE_SWAP := preload("res://src/game/shaders/palette_swap.gdshader")

var fighter: Fighter
var debug_draw: bool = false
## Nur bei Figuren mit Sprite-Sheet: das Sprite und eine Ebene darüber für
## Beschriftungen (Spielernummer, Lebensbalken, Hitboxen).
var sprite: Sprite2D
var overlay: Node2D


func sync() -> void:
	position = Vector2(fighter.x / World.FP, fighter.y / World.FP)
	z_index = fighter.y / World.FP
	if fighter.data.sprite != null:
		_sync_sprite()
	queue_redraw()


func _sync_sprite() -> void:
	var f := fighter
	var sheet := f.data.sprite
	if sprite == null:
		sprite = Sprite2D.new()
		sprite.centered = false
		sprite.region_enabled = true
		sprite.material = new_sprite_material()
		add_child(sprite)
		overlay = Node2D.new()
		overlay.draw.connect(_draw_overlay_layer)
		add_child(overlay)
	# Fritz wechselt mit der Phase auch das Sheet (Stapler, Regal, zu Fuß).
	if sprite.texture != sheet.texture:
		sprite.texture = sheet.texture
		sprite.offset = -Vector2(sheet.origin)
	sprite.region_rect = sheet.region(sheet.frame_for(f))
	sprite.flip_h = f.facing < 0
	# Im Hitstop zittert das getroffene Ziel (wirkt wie ein harter Aufprall).
	var jitter := 0
	if f.was_hit and f.hitstop > 0:
		jitter = (1 if f.hitstop % 2 == 0 else -1) * (2 if f.hitstop > 6 else 1)
	sprite.position = Vector2(jitter, -f.h / World.FP)
	sprite.visible = not _blink_out()
	sprite.modulate.a = 0.55 if (f.state == Fighter.State.DODGE and not f.is_hittable()) or _is_out() else 1.0
	var mat := sprite.material as ShaderMaterial
	apply_costume(mat, sheet, f.data.costume_color)
	mat.set_shader_parameter(&"flash", _flash())
	overlay.queue_redraw()


static func new_sprite_material() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = PALETTE_SWAP
	return mat


## Kostüm per Paletten-Tausch: die drei Kostümfarben des Sheets werden durch
## hell/mittel/dunkel der Kostümfarbe ersetzt (Alpha 0 = Originalfarben).
static func apply_costume(mat: ShaderMaterial, sheet: SpriteSheetData, costume: Color) -> void:
	var swap := costume.a > 0.0 and sheet.swap_colors.size() == 3
	mat.set_shader_parameter(&"swap", swap)
	if not swap:
		return
	var dst: Array[Color] = [costume.lightened(0.3), costume, costume.darkened(0.3)]
	var keys: Array[String] = ["light", "mid", "dark"]
	for i in 3:
		var src := sheet.swap_colors[i]
		mat.set_shader_parameter(StringName("src_" + keys[i]), Vector3(src.r, src.g, src.b))
		mat.set_shader_parameter(StringName("dst_" + keys[i]), Vector3(dst[i].r, dst[i].g, dst[i].b))


## Aufblitzen als Farbe (a = Stärke): Treffer weiß, Super gold, Premium-Upgrade
## goldener Schimmer, Unverwundbarkeit blinkt.
func _flash() -> Color:
	var f := fighter
	if f.was_hit and f.hitstop > 0:
		return Color(1, 1, 1, 0.85)
	if f.attack != null and f.data.super_attack != null \
			and (f.attack == f.data.super_attack or f.attack == f.data.super_attack.auto_next):
		return Color(1.0, 0.82, 0.25, 0.55 if (f.attack_frame / 2) % 2 == 0 else 0.15)
	if f.invuln_timer > 0 and (f.invuln_timer / 2) % 2 == 0:
		return Color(1, 1, 1, 0.45)
	if f.buff_timer > 0 and f.is_alive():
		return Color(1.0, 0.85, 0.3, 0.3 if (f.buff_timer / 6) % 2 == 0 else 0.1)
	return Color(1, 1, 1, 0)


## Besiegte Gegner blinken, bevor sie verschwinden.
func _blink_out() -> bool:
	var f := fighter
	return f.team != 0 and f.state == Fighter.State.DEAD and f.state_age > 16 and (f.state_age / 3) % 2 == 0


## Spieler ohne Leben liegen halb durchsichtig herum.
func _is_out() -> bool:
	return fighter.team == 0 and fighter.state == Fighter.State.DEAD


func _body_rect() -> Rect2:
	var lift := fighter.h / World.FP
	return Rect2(-fighter.data.body_width / 2, -lift - fighter.data.body_height,
			fighter.data.body_width, fighter.data.body_height)


func _draw_overlay_layer() -> void:
	var rect := _body_rect()
	if fighter.data.look == &"forklift":
		# Das Schutzdach des Staplers ragt über die Trefferfläche hinaus.
		rect = rect.grow_side(SIDE_TOP, 22)
	_draw_labels(overlay, rect)


func _base_color() -> Color:
	if fighter.slot >= 0:
		if fighter.data.costume_color.a > 0.0:
			return fighter.data.costume_color
		if fighter.data.look != &"":
			return fighter.data.color
		return PLAYER_COLORS[fighter.slot]
	return fighter.data.color


func _draw() -> void:
	var f := fighter
	var d := f.data
	var lift := f.h / World.FP
	var bw := d.body_width
	var bh := d.body_height

	# Schatten am Boden, kleiner je höher die Figur ist.
	var shadow_w := maxi(6, bw / 2 + 6 - lift / 12)
	_ellipse(Vector2.ZERO, shadow_w, 4, Color(0, 0, 0, 0.35))
	if sprite != null:
		# Das Hochregal gehört nicht zum Sheet, es steht unter dem Sprite.
		if d.look == &"shelf":
			_draw_shelf(Rect2(-bw / 2, -lift - bh, bw, bh), f, lift)
		return

	if _blink_out():
		return

	var color := _base_color()
	if f.was_hit and f.hitstop > 0:
		color = Color.WHITE
	elif (f.state == Fighter.State.DODGE and not f.is_hittable()) or _is_out():
		color.a = 0.55
	elif f.invuln_timer > 0 and (f.invuln_timer / 2) % 2 == 0:
		color = color.lightened(0.5)
	elif f.attack != null and f.data.super_attack != null \
			and (f.attack == f.data.super_attack or f.attack == f.data.super_attack.auto_next):
		color = Color("ffd23f") if (f.attack_frame / 2) % 2 == 0 else color.lightened(0.3)

	var body: Rect2
	match f.state:
		Fighter.State.KNOCKDOWN, Fighter.State.DEAD, Fighter.State.DOWNED, Fighter.State.CARRIED:
			body = Rect2(-bh / 2, -lift - bw * 2 / 3, bh, bw * 2 / 3)
		Fighter.State.LAUNCHED:
			body = Rect2(-bh * 2 / 5, -lift - bw - 10, bh * 4 / 5, bw)
		Fighter.State.LAND, Fighter.State.GETUP, Fighter.State.RECOVER, Fighter.State.REVIVE:
			var squash := bh * 4 / 5
			body = Rect2(-bw / 2 - 2, -lift - squash, bw + 4, squash)
		Fighter.State.DODGE:
			var low := bh * 3 / 4
			body = Rect2(-bw / 2 - 3, -lift - low, bw + 6, low)
		Fighter.State.GRABBED:
			# Zappelt im Griff
			var wiggle := 1 if (f.state_age / 4) % 2 == 0 else -1
			body = Rect2(-bw / 2 + wiggle, -lift - bh + 6, bw, bh - 6)
		_:
			body = Rect2(-bw / 2, -lift - bh, bw, bh)

	if f.state == Fighter.State.DODGE:
		# Nachbild hinter dem Dash
		var trail := body
		trail.position.x -= signf(f.vx) * 10
		draw_rect(trail, Color(color, 0.25))
	draw_rect(body.grow(1), Color(OUTLINE, color.a))
	draw_rect(body, color)
	_draw_head(body, f)
	match f.data.look:
		&"forklift":
			if f.state != Fighter.State.DEAD:
				_draw_forklift(body, f, color)
		&"shelf":
			_draw_shelf(body, f, lift)
		&"foot":
			_draw_clipboard(body, f)
		&"hilde", &"bruno", &"dex":
			_draw_hero_props(body, f)
	if f.buff_timer > 0 and f.is_alive():
		# Goldener Rahmen = Premium-Upgrade
		var glow := Color("ffd23f") if (f.buff_timer / 6) % 2 == 0 else Color("fff3a0")
		draw_rect(body.grow(3), glow, false, 2.0)
	if f.data.ai_role == 1 and f.is_alive():
		_draw_tie(body, f)
	if f.is_flyer() and lift > 0:
		_draw_rotors(body, f)
	if f.data.front_guard and f.state in [Fighter.State.IDLE, Fighter.State.WALK, Fighter.State.BLOCK, Fighter.State.ATTACK]:
		_draw_shield(body, f)
	if f.state == Fighter.State.GRAB:
		_draw_grab(body, f, color)
	_draw_coop(body, f, color)

	if f.is_attacking() and f.attack != null:
		for hb in f.attack.hitboxes:
			if hb.is_active(f.attack_frame):
				var r := _local_rect(f.hitbox_rect(hb))
				# "Faust" am äußeren Ende der Trefferzone
				var fist_x := r.end.x - 10 if r.get_center().x >= 0 else r.position.x
				var fist := Rect2(fist_x, r.get_center().y - 4, 10, 8)
				draw_rect(fist.grow(1), OUTLINE)
				draw_rect(fist, color.lightened(0.4))
	_draw_labels(self, body)


## Alles, was über der Figur liegt: Ankündigung, Lebensbalken, Spielernummer,
## Koop-Hinweise und Hitboxen. ci ist die Zeichenfläche (bei Sprites die
## Ebene über dem Sprite).
func _draw_labels(ci: CanvasItem, body: Rect2) -> void:
	var f := fighter
	var d := f.data
	var lift := f.h / World.FP
	var bh := -int(body.position.y) - lift
	var font := ThemeDB.fallback_font
	# Gegner kündigen ihren Schlag an.
	if f.is_attacking() and f.attack != null and f.team != 0 \
			and f.attack_frame < f.attack.first_active_frame() and (f.attack_frame / 3) % 2 == 0:
		var mark := Rect2(-2, -lift - bh - 18, 4, 10)
		ci.draw_rect(mark.grow(1), OUTLINE)
		ci.draw_rect(mark, Color("ffd23f"))

	if f.team != 0 and f.hp < f.max_hp and f.is_alive():
		var bar := Rect2(-14, -lift - bh - 8, 28, 3)
		ci.draw_rect(bar.grow(1), OUTLINE)
		ci.draw_rect(Rect2(bar.position, Vector2(28 * f.hp / f.max_hp, 3)), Color("e04848"))

	if f.slot >= 0:
		ci.draw_string(font, Vector2(-8, -lift - bh - 6), "P%d" % (f.slot + 1),
				HORIZONTAL_ALIGNMENT_LEFT, -1, 10, PLAYER_COLORS[f.slot])

	match f.state:
		Fighter.State.TAUNT:
			var bubble := Rect2(-14, body.position.y - 34, 30, 14)
			ci.draw_rect(bubble.grow(1), OUTLINE)
			ci.draw_rect(bubble, Color.WHITE)
			ci.draw_string(font, Vector2(bubble.position.x + 3, bubble.position.y + 11), "Pah!",
					HORIZONTAL_ALIGNMENT_LEFT, -1, 10, OUTLINE)
		Fighter.State.REVIVE:
			var bar := Rect2(-16, body.position.y - 10, 32, 4)
			ci.draw_rect(bar.grow(1), OUTLINE)
			var done := 1.0 - float(f.state_timer) / float(f.data.revive_frames)
			ci.draw_rect(Rect2(bar.position, Vector2(32 * done, 4)), Color("5fd068"))
		Fighter.State.DOWNED:
			if (f.state_age / 20) % 2 == 0:
				ci.draw_string(font, Vector2(-18, body.position.y - 6), "HILFE!",
						HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("ffd23f"))

	if debug_draw:
		_draw_debug(ci)


func _draw_forklift(body: Rect2, f: Fighter, color: Color) -> void:
	# Mast und Gabeln vorne, Räder unten, Fritz' Kopf in der Kabine
	var front := body.end.x if f.facing > 0 else body.position.x
	var dir := f.facing
	var mast := Rect2(front - (6 if dir > 0 else 0), body.position.y - 16, 6, body.size.y + 16)
	draw_rect(mast.grow(1), OUTLINE)
	draw_rect(mast, Color("5a5368"))
	var fork_x := front if dir > 0 else front - 26
	var fork_h := body.end.y - 10
	if f.state == Fighter.State.ATTACK and f.attack != null and f.attack.first_active_frame() > f.attack_frame:
		fork_h -= (f.attack_frame / 4) % 2 * 4  # Gabeln wippen beim Anlauf
	draw_rect(Rect2(fork_x, fork_h, 26, 4).grow(1), OUTLINE)
	draw_rect(Rect2(fork_x, fork_h, 26, 4), Color("c0c0d0"))
	if f.state == Fighter.State.ATTACK and f.attack != null and f.attack.first_active_frame() > f.attack_frame:
		# Funken an den Gabelspitzen: Gleich kommt die Ramme.
		var tip := fork_x + (26 if dir > 0 else 0)
		for i in 3:
			var k := (f.attack_frame * 7 + i * 13) % 11
			var sx := tip + dir * (k % 5) - 2
			var sy := fork_h - 3 + (k % 7) - 3
			var col := Color("fff3a0") if (f.attack_frame + i) % 2 == 0 else Color("ff9b3d")
			draw_rect(Rect2(sx, sy, 2, 2), col)
	for wx in [body.position.x + 12, body.end.x - 12]:
		draw_rect(Rect2(wx - 7, body.end.y - 7, 14, 14).grow(1), OUTLINE)
		draw_rect(Rect2(wx - 7, body.end.y - 7, 14, 14), Color("2b2140"))
	var cab := Rect2(body.get_center().x - 10, body.position.y - 18, 20, 18)
	draw_rect(cab.grow(1), OUTLINE)
	draw_rect(cab, Color("f1c9a5"))
	draw_rect(Rect2(cab.position.x, cab.position.y - 4, 20, 5), color.darkened(0.3))  # Mütze


func _draw_shelf(body: Rect2, f: Fighter, lift: int) -> void:
	# Hochregal unter Fritz: blaue Lochstützen, orange Traversen, Kartons
	if lift <= 2:
		return
	var w := body.size.x + 34
	var x0 := body.get_center().x - w / 2
	var upright := Color("3f5a8c")
	var beam := Color("d98c2b")
	for ux in [x0, x0 + w - 5]:
		draw_rect(Rect2(ux - 1, -lift - 1, 7, lift + 1), OUTLINE)
		draw_rect(Rect2(ux, -lift, 5, lift), upright)
		for hy in range(-lift + 4, -2, 6):
			draw_rect(Rect2(ux + 2, hy, 1, 2), OUTLINE)
	var mid := -lift / 2
	for by in [-lift, mid]:
		draw_rect(Rect2(x0, by - 1, w, 6), OUTLINE)
		draw_rect(Rect2(x0 + 1, by, w - 2, 4), beam)
		draw_rect(Rect2(x0 + 1, by + 3, w - 2, 1), beam.darkened(0.3))
	# Kartons auf der mittleren Ebene
	for bx in [x0 + 7, x0 + w - 29]:
		var box := Rect2(bx, mid - 14, 22, 14)
		draw_rect(box.grow(1), OUTLINE)
		draw_rect(box, Color("c8924a"))
		draw_rect(Rect2(box.position.x, box.position.y, 22, 3), Color("e0ac62"))
		draw_rect(Rect2(box.position.x + 9, box.position.y, 4, 14), Color("f2e6c8"))


func _draw_clipboard(body: Rect2, f: Fighter) -> void:
	if not f.is_alive() or f.state == Fighter.State.KNOCKDOWN:
		return
	var cx := body.end.x - 2 if f.facing > 0 else body.position.x - 10
	if f.is_attacking() and f.attack != null and f.attack.is_active(f.attack_frame):
		cx += f.facing * 14
	var clip := Rect2(cx, body.position.y + 30, 12, 16)
	draw_rect(clip.grow(1), OUTLINE)
	draw_rect(clip, Color("f4efe1"))
	draw_rect(Rect2(clip.position.x + 3, clip.position.y - 2, 6, 3), Color("9a9aa8"))


func _draw_tie(body: Rect2, f: Fighter) -> void:
	# Krawatte und beim Anpreisen eine Sprechblase mit Prozentzeichen
	var tx := body.get_center().x - 2
	draw_rect(Rect2(tx, body.position.y + 20, 4, 18), Color("e04848"))
	if f.state == Fighter.State.ATTACK and f.attack != null and f.attack.buff_frame >= 0:
		var bubble := Rect2(body.get_center().x - 10, body.position.y - 22, 20, 14)
		draw_rect(bubble.grow(1), OUTLINE)
		draw_rect(bubble, Color.WHITE)
		draw_string(ThemeDB.fallback_font, Vector2(bubble.position.x + 4, bubble.position.y + 11), "%",
				HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("e04848"))


func _draw_rotors(body: Rect2, f: Fighter) -> void:
	# Zwei Rotoren, die abwechselnd blinken
	var phase := (f.state_age / 2) % 2
	for side: int in [-1, 1]:
		var cx: float = body.get_center().x + side * (body.size.x / 2 - 2)
		draw_rect(Rect2(cx - 1, body.position.y - 6, 2, 6), OUTLINE)
		var w := 14 if phase == 0 else 8
		draw_rect(Rect2(cx - w / 2, body.position.y - 8, w, 2), Color("d8d8e8"))
	# Paketklaue unten
	draw_rect(Rect2(body.get_center().x - 5, body.end.y, 10, 3), OUTLINE)


func _draw_shield(body: Rect2, f: Fighter) -> void:
	# Schild mit Telefonhörer-Symbol vor dem Körper
	var sx := body.end.x - 2 if f.facing > 0 else body.position.x - 6
	if f.state == Fighter.State.ATTACK and f.attack != null and f.attack.is_active(f.attack_frame):
		sx += f.facing * 10
	var shield := Rect2(sx, body.position.y + 14, 8, body.size.y - 22)
	var c := Color("d8d8e8") if f.state != Fighter.State.BLOCK else Color.WHITE
	draw_rect(shield.grow(1), OUTLINE)
	draw_rect(shield, c)
	draw_rect(Rect2(shield.position.x + 2, shield.position.y + 10, 4, 12), Color("9a7fc2"))


func _draw_coop(body: Rect2, f: Fighter, color: Color) -> void:
	if f.state in [Fighter.State.TAUNT, Fighter.State.HIGH_FIVE, Fighter.State.TEAM_CARRY]:
		# Arm nach oben
		var side := 1 if f.facing > 0 else -1
		var ax := body.end.x - 7 if side > 0 else body.position.x + 1
		var arm := Rect2(ax, body.position.y - 14, 6, 18)
		draw_rect(arm.grow(1), OUTLINE)
		draw_rect(arm, color.darkened(0.15))


func _draw_grab(body: Rect2, f: Fighter, color: Color) -> void:
	# Arme greifen nach vorne, nach einem Knie-Stoß kurz das Knie
	var arm_x := body.end.x if f.facing > 0 else body.position.x - 12
	var arm := Rect2(arm_x, body.position.y + 26, 12, 6)
	draw_rect(arm.grow(1), OUTLINE)
	draw_rect(arm, color.darkened(0.15))
	if f.grab_strikes > 0 and f.state_age < 6:
		var knee_x := body.end.x - 4 if f.facing > 0 else body.position.x - 6
		var knee := Rect2(knee_x, body.position.y + body.size.y * 0.55, 10, 10)
		draw_rect(knee.grow(1), OUTLINE)
		draw_rect(knee, color.lightened(0.4))


## Erkennungszeichen der Helden, bis es Sprites gibt.
func _draw_hero_props(body: Rect2, f: Fighter) -> void:
	var lying := f.state in [Fighter.State.KNOCKDOWN, Fighter.State.DEAD, Fighter.State.LAUNCHED,
			Fighter.State.DOWNED, Fighter.State.CARRIED]
	if lying:
		return
	var front := body.end.x if f.facing > 0 else body.position.x
	var cx := body.get_center().x
	match f.data.look:
		&"hilde":
			# Grauer Dutt, Brille, Handtasche
			draw_rect(Rect2(cx - 6, body.position.y - 6, 12, 8).grow(1), OUTLINE)
			draw_rect(Rect2(cx - 6, body.position.y - 6, 12, 8), Color("d8d8e0"))
			draw_rect(Rect2(body.position.x + 3, body.position.y + 1, body.size.x - 6, 4), Color("d8d8e0"))
			var bag := Rect2(front + (2 if f.facing > 0 else -14), body.position.y + 38, 12, 12)
			if f.is_attacking():
				bag.position.x += f.facing * 10
				bag.position.y -= 6
			draw_rect(bag.grow(1), OUTLINE)
			draw_rect(bag, Color("8a3a5a"))
		&"bruno":
			# Strickjacke mit Knöpfen, Fell am Kopf
			var jacket := Rect2(body.position.x + 2, body.position.y + 24, body.size.x - 4, body.size.y - 44)
			draw_rect(jacket, Color("c2a46a") if f.data.costume_color.a == 0.0 else f.data.costume_color.lightened(0.2))
			for i in 3:
				draw_rect(Rect2(cx - 1, jacket.position.y + 8 + i * 12, 3, 3), Color("3b2a20"))
			draw_rect(Rect2(body.position.x + 3, body.position.y + 1, body.size.x - 6, 5), Color("3b2a20"))
		&"dex":
			# Kappe mit Schirm, Kurier-Tasche
			draw_rect(Rect2(body.position.x + 2, body.position.y - 2, body.size.x - 4, 7), Color("e04848"))
			var visor_x := body.end.x - 2 if f.facing > 0 else body.position.x - 8
			draw_rect(Rect2(visor_x, body.position.y + 2, 10, 3), Color("b83030"))
			draw_rect(Rect2(cx - 2, body.position.y + 22, 4, 30), Color("3b2a20"))
			draw_rect(Rect2(body.position.x - 2, body.position.y + 48, 14, 12), Color("c8924a"))


func _draw_head(body: Rect2, f: Fighter) -> void:
	if f.state in [Fighter.State.KNOCKDOWN, Fighter.State.DEAD, Fighter.State.LAUNCHED]:
		var hx := body.end.x - 12 if f.facing < 0 else body.position.x
		draw_rect(Rect2(hx, body.position.y + 2, 12, body.size.y - 4), SKIN)
		return
	var head := Rect2(body.position.x + 3, body.position.y + 3, body.size.x - 6, 16)
	draw_rect(head, SKIN)
	var eye_x := head.end.x - 6 if f.facing > 0 else head.position.x + 2
	draw_rect(Rect2(eye_x, head.position.y + 5, 4, 4), OUTLINE)


func _draw_debug(ci: CanvasItem) -> void:
	var f := fighter
	ci.draw_rect(_local_rect(f.hurtbox()), Color(0.2, 1, 0.3, 0.9), false, 1.0)
	# Tiefenband der Hurtbox am Boden
	var dd := f.data.body_depth
	ci.draw_rect(Rect2(-f.data.body_width / 2, -dd, f.data.body_width, dd * 2), Color(0.2, 0.9, 1, 0.6), false, 1.0)
	if f.is_attacking() and f.attack != null:
		for hb in f.attack.hitboxes:
			var r := _local_rect(f.hitbox_rect(hb))
			var active := hb.is_active(f.attack_frame)
			ci.draw_rect(r, Color(1, 0.2, 0.2, 0.95 if active else 0.3), false, 1.0)
			if active:
				ci.draw_rect(Rect2(r.position.x, -hb.depth, r.size.x, hb.depth * 2), Color(1, 0.4, 0.2, 0.5), false, 1.0)


## Wandelt [x0, x1, h0, h1] (Subpixel, Weltkoordinaten) in ein lokales Rechteck.
func _local_rect(r: Array[int]) -> Rect2:
	var x0 := (r[0] - fighter.x) / World.FP
	var x1 := (r[1] - fighter.x) / World.FP
	var h0 := r[2] / World.FP
	var h1 := r[3] / World.FP
	return Rect2(x0, -h1, x1 - x0, h1 - h0)


func _ellipse(center: Vector2, rx: int, ry: int, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 16:
		var a := TAU * i / 16.0
		pts.append(center + Vector2(roundf(cos(a) * rx), roundf(sin(a) * ry)))
	draw_colored_polygon(pts, color)
