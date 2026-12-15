extends SceneTree
## Erzeugt die Start-Daten (Angriffe und Figuren) als .tres-Dateien.
##
## Nur einmal zum Anlegen gedacht. Danach sind die .tres-Dateien die Quelle
## und werden im Godot-Inspector bearbeitet. Ein erneuter Lauf überschreibt
## Änderungen! Aufruf:
##   godot --headless --path . --script res://tools/generate_data.gd


func _init() -> void:
	DirAccess.make_dir_recursive_absolute("res://data/attacks")
	DirAccess.make_dir_recursive_absolute("res://data/fighters")

	# --- Platzhalter-Held: Grund-Combo mit Richtungs-Finisher ---------------
	var fin_forward := _attack(&"hero_finisher_forward", 30, 12, [_hb(7, 10, 24, 30, 38, 22, 10)],
		{"damage": 10, "hitstop": 8, "hitstun": 30, "knockback_x": 5.0, "knockback_h": 3.5,
		"knockdown": true, "screen_shake": 3, "move_x": 2.0, "move_frames": 7})
	var fin_up := _attack(&"hero_finisher_up", 28, 12, [_hb(5, 8, 16, 40, 30, 40, 10)],
		{"damage": 8, "hitstop": 6, "hitstun": 30, "knockback_x": 0.5, "knockback_h": 8.0,
		"knockdown": true, "screen_shake": 2, "move_x": 1.0, "move_frames": 5})
	var fin_down := _attack(&"hero_finisher_down", 32, 14, [_hb(7, 10, 22, 6, 40, 30, 10)],
		{"damage": 11, "hitstop": 8, "hitstun": 30, "knockback_x": 1.5, "knockback_h": -6.0,
		"knockdown": true, "screen_shake": 4, "move_x": 1.0, "move_frames": 7})
	var jab3 := _attack(&"hero_jab_3", 18, 8, [_hb(4, 6, 22, 40, 34, 20, 8)],
		{"damage": 6, "hitstop": 4, "hitstun": 18, "knockback_x": 1.2, "move_x": 1.5, "move_frames": 4,
		"next": fin_forward, "next_up": fin_up, "next_down": fin_down})
	var jab2 := _attack(&"hero_jab_2", 14, 6, [_hb(3, 5, 20, 44, 30, 18, 8)],
		{"damage": 4, "hitstop": 3, "hitstun": 16, "knockback_x": 0.8, "move_x": 1.0, "move_frames": 3,
		"next": jab3})
	var jab1 := _attack(&"hero_jab_1", 14, 6, [_hb(3, 5, 20, 46, 30, 18, 8)],
		{"damage": 4, "hitstop": 3, "hitstun": 16, "knockback_x": 0.8, "move_x": 1.0, "move_frames": 3,
		"next": jab2})
	var jump_kick := _attack(&"hero_jump_kick", 26, 99, [_hb(4, 16, 18, 14, 30, 26, 10)],
		{"damage": 6, "hitstop": 5, "hitstun": 20, "knockback_x": 2.5, "knockback_h": 2.5,
		"is_air": true})

	# Spezial: Rundumschlag nach vorne und hinten, kurz unverwundbar.
	var special := _attack(&"hero_special_spin", 36, 99,
		[_hb(6, 14, 22, 20, 40, 44, 12), _hb(6, 14, -22, 20, 40, 44, 12)],
		{"damage": 12, "hitstop": 7, "hitstun": 30, "knockback_x": 4.0, "knockback_h": 5.0,
		"knockdown": true, "screen_shake": 3, "energy_cost": 34, "invuln_frames": 14,
		"radial_knockback": true, "guard_break": true})
	# Zweiter Spezial (Stufe 3): "Paketschleuder", Aufwärtshaken mit Hochwurf.
	var special_up := _attack(&"hero_special_up", 34, 99, [_hb(5, 10, 18, 30, 34, 60, 12)],
		{"damage": 12, "hitstop": 7, "hitstun": 30, "knockback_x": 0.8, "knockback_h": 9.0,
		"knockdown": true, "screen_shake": 3, "energy_cost": 30, "invuln_frames": 8,
		"guard_break": true, "move_x": 1.5, "move_frames": 6})
	_save(special_up, "res://data/attacks/hero_special_up.tres")
	# Griff: Knie-Stoß und Wurf. Ohne Hitboxen, werden direkt angewendet.
	var grab_strike := _attack(&"hero_grab_knee", 14, 99, [],
		{"damage": 4, "hitstop": 4, "hitstun": 0, "knockback_x": 0.0})
	var throw := _attack(&"hero_throw", 20, 99, [],
		{"damage": 10, "hitstop": 6, "hitstun": 30, "knockback_x": 5.5, "knockback_h": 4.5,
		"knockdown": true, "screen_shake": 3, "guard_break": true})

	# Super "Expresslieferung": Sturmlauf mit vielen Treffern, dann Druckwelle.
	var super_finish := _attack(&"hero_super_finish", 34, 99,
		[_hb(4, 9, 0, 0, 180, 100, 40)],
		{"damage": 16, "hitstop": 10, "hitstun": 40, "knockback_x": 4.5, "knockback_h": 7.0,
		"knockdown": true, "screen_shake": 6, "invuln_frames": 34, "builds_meter": false,
		"radial_knockback": true, "guard_break": true})
	var super_rush := _attack(&"hero_super_rush", 44, 99, [_hb(4, 40, 16, 0, 48, 80, 16)],
		{"damage": 3, "hitstop": 2, "hitstun": 50, "knockback_x": 5.5, "screen_shake": 1,
		"move_x": 5.0, "move_frames": 40, "rehit_interval": 6, "invuln_frames": 44,
		"builds_meter": false, "auto_next": super_finish, "guard_break": true})
	# Teamwurf: Wirkung des geworfenen Mitspielers auf Gegner.
	var team_throw := _attack(&"hero_team_throw_impact", 1, 99, [],
		{"damage": 14, "hitstop": 6, "hitstun": 30, "knockback_x": 4.0, "knockback_h": 4.0,
		"knockdown": true, "screen_shake": 3, "guard_break": true})

	# --- Packer: ein langsamer, gut lesbarer Schlag ---------------------------
	var packer_punch := _attack(&"packer_punch", 40, 99, [_hb(16, 19, 24, 40, 32, 20, 8)],
		{"damage": 8, "hitstop": 5, "hitstun": 20, "knockback_x": 2.5, "move_x": 1.5,
		"move_frames": 18})

	# --- Kundenservice-Bot: Schild vorne, langer Schildstoß -----------------
	var bot_bash := _attack(&"bot_shield_bash", 46, 99, [_hb(20, 24, 30, 20, 34, 50, 10)],
		{"damage": 10, "hitstop": 6, "hitstun": 24, "knockback_x": 4.0, "move_x": 1.5,
		"move_frames": 16, "screen_shake": 2})

	# --- Lieferdrohne: wirft Pakete aus der Luft ---------------------------
	var package_hit := _attack(&"drone_package_impact", 1, 99, [],
		{"damage": 8, "hitstop": 5, "hitstun": 20, "knockback_x": 2.0})
	var package_back := _attack(&"drone_package_reflected", 1, 99, [],
		{"damage": 18, "hitstop": 7, "hitstun": 30, "knockback_x": 3.0, "knockback_h": 4.0,
		"knockdown": true, "screen_shake": 2, "guard_break": true})
	var drone_drop := _attack(&"drone_drop", 50, 99, [],
		{"projectile_frame": 22, "projectile_impact": package_hit, "projectile_reflect": package_back,
		"projectile_offset_x": 6, "projectile_offset_h": 0, "projectile_vx": 3.0,
		"projectile_vh": 0.0, "projectile_gravity": 0.25, "projectile_size": 14})

	# --- Upselling-Verkäufer: verstärkt Kollegen ---------------------------
	var pitch := _attack(&"seller_pitch", 48, 99, [],
		{"buff_frame": 30, "buff_duration": 600, "buff_range": 260})

	# --- Boss Fritz Gabelmann --------------------------------------------
	var charge := _attack(&"fritz_forklift_charge", 96, 99, [_hb(34, 86, 36, 0, 40, 56, 14)],
		{"damage": 14, "hitstop": 6, "hitstun": 30, "knockback_x": 5.0, "knockback_h": 4.0,
		"knockdown": true, "screen_shake": 4, "move_x": 6.5, "move_start": 34, "move_frames": 86})
	var pallet_hit := _attack(&"fritz_pallet_impact", 1, 99, [],
		{"damage": 10, "hitstop": 6, "hitstun": 30, "knockback_x": 3.0, "knockback_h": 3.0,
		"knockdown": true, "screen_shake": 2})
	var pallet := _attack(&"fritz_pallet_throw", 44, 99, [],
		{"projectile_frame": 18, "projectile_impact": pallet_hit, "projectile_reflectable": false,
		"projectile_offset_x": 30, "projectile_offset_h": 50, "projectile_vx": 4.0,
		"projectile_vh": 4.0, "projectile_gravity": 0.3, "projectile_size": 22})
	var crate_hit := _attack(&"fritz_crate_impact", 1, 99, [],
		{"damage": 12, "hitstop": 6, "hitstun": 30, "knockback_x": 2.0, "knockback_h": 3.0,
		"knockdown": true, "screen_shake": 2})
	var crate_back := _attack(&"fritz_crate_reflected", 1, 99, [],
		{"damage": 25, "hitstop": 8, "hitstun": 30, "knockback_x": 0.0, "screen_shake": 4,
		"guard_break": true})
	var crate := _attack(&"fritz_crate_drop", 40, 99, [],
		{"projectile_frame": 16, "projectile_impact": crate_hit, "projectile_reflect": crate_back,
		"projectile_at_target": true, "projectile_offset_h": 220, "projectile_vx": 0.0,
		"projectile_vh": 0.0, "projectile_gravity": 0.35, "projectile_size": 20})
	var clip3 := _attack(&"fritz_clipboard_3", 26, 99, [_hb(7, 9, 24, 40, 34, 24, 10)],
		{"damage": 9, "hitstop": 6, "hitstun": 30, "knockback_x": 4.0, "knockback_h": 3.0,
		"knockdown": true, "screen_shake": 3, "move_x": 2.0, "move_frames": 6})
	var clip2 := _attack(&"fritz_clipboard_2", 16, 8, [_hb(4, 6, 22, 44, 30, 18, 9)],
		{"damage": 7, "hitstop": 4, "hitstun": 16, "knockback_x": 1.0, "move_x": 1.5,
		"move_frames": 4, "next": clip3})
	var clip1 := _attack(&"fritz_clipboard_1", 16, 8, [_hb(4, 6, 22, 44, 30, 18, 9)],
		{"damage": 7, "hitstop": 4, "hitstun": 16, "knockback_x": 1.0, "move_x": 1.5,
		"move_frames": 4, "next": clip2})

	var attacks := {
		"hero_finisher_forward": fin_forward, "hero_finisher_up": fin_up,
		"hero_finisher_down": fin_down, "hero_jab_3": jab3, "hero_jab_2": jab2,
		"hero_jab_1": jab1, "hero_jump_kick": jump_kick, "packer_punch": packer_punch,
		"hero_special_spin": special, "hero_grab_knee": grab_strike, "hero_throw": throw,
		"hero_super_finish": super_finish, "hero_super_rush": super_rush,
		"hero_team_throw_impact": team_throw, "bot_shield_bash": bot_bash,
		"drone_package_impact": package_hit, "drone_package_reflected": package_back,
		"drone_drop": drone_drop, "seller_pitch": pitch,
		"fritz_forklift_charge": charge, "fritz_pallet_impact": pallet_hit,
		"fritz_pallet_throw": pallet, "fritz_crate_impact": crate_hit,
		"fritz_crate_reflected": crate_back, "fritz_crate_drop": crate,
		"fritz_clipboard_3": clip3, "fritz_clipboard_2": clip2, "fritz_clipboard_1": clip1,
	}
	# Reihenfolge wichtig: Ziele von next/next_up/... zuerst speichern,
	# damit sie als externe Ressourcen referenziert werden.
	for key in ["hero_finisher_forward", "hero_finisher_up", "hero_finisher_down",
			"hero_jab_3", "hero_jab_2", "hero_jab_1", "hero_jump_kick", "packer_punch",
			"hero_special_spin", "hero_grab_knee", "hero_throw",
			"hero_super_finish", "hero_super_rush", "hero_team_throw_impact", "bot_shield_bash",
			"drone_package_impact", "drone_package_reflected", "drone_drop", "seller_pitch",
			"fritz_forklift_charge", "fritz_pallet_impact", "fritz_pallet_throw",
			"fritz_crate_impact", "fritz_crate_reflected", "fritz_crate_drop",
			"fritz_clipboard_3", "fritz_clipboard_2", "fritz_clipboard_1"]:
		_save(attacks[key], "res://data/attacks/%s.tres" % key)

	var hero := FighterData.new()
	hero.display_name = "Testfigur"
	hero.max_hp = 100
	hero.walk_speed_x = 2.0
	hero.walk_speed_y = 1.25
	hero.air_speed_x = 2.2
	hero.jump_velocity = 7.0
	hero.gravity = 0.42
	hero.body_width = 26
	hero.body_height = 84
	hero.body_depth = 5
	hero.color = Color("e8a33d")
	hero.combo_start = jab1
	hero.air_attack = jump_kick
	hero.special = special
	hero.can_dodge = true
	hero.can_grab = true
	hero.grab_strike = grab_strike
	hero.throw_attack = throw
	hero.super_attack = super_rush
	hero.can_coop = true
	hero.team_throw_attack = team_throw
	hero.level_ups.assign([
		_level_up(2, "+20 Lebensenergie", 20, null, 0),
		_level_up(3, "Neuer Move: Paketschleuder (Spezial + oben)", 0, special_up, 0),
		_level_up(4, "Zweites Segment der Super-Leiste", 0, null, 2),
	])
	hero.costumes.assign([
		_costume(&"rallye", "Rallye-Rot", 60, Color("d9453a")),
		_costume(&"nachtschicht", "Nachtschicht", 120, Color("4a6fa5")),
	])
	_save(hero, "res://data/fighters/test_hero.tres")

	var packer := FighterData.new()
	packer.display_name = "Packer"
	packer.max_hp = 40
	packer.walk_speed_x = 1.4
	packer.walk_speed_y = 0.8
	packer.jump_velocity = 6.0
	packer.gravity = 0.42
	packer.body_width = 30
	packer.body_height = 76
	packer.body_depth = 5
	packer.color = Color("7a8fa6")
	packer.combo_start = packer_punch
	_save(packer, "res://data/fighters/packer.tres")

	var bot := FighterData.new()
	bot.display_name = "Kundenservice-Bot"
	bot.max_hp = 70
	bot.walk_speed_x = 1.0
	bot.walk_speed_y = 0.7
	bot.gravity = 0.5
	bot.body_width = 34
	bot.body_height = 80
	bot.body_depth = 6
	bot.color = Color("9a7fc2")
	bot.combo_start = bot_bash
	bot.front_guard = true
	bot.block_frames = 12
	bot.ai_strike_range = 44
	bot.ai_turn_delay = 45
	bot.knockdown_frames = 44
	_save(bot, "res://data/fighters/service_bot.tres")

	var drone := FighterData.new()
	drone.display_name = "Lieferdrohne"
	drone.max_hp = 30
	drone.walk_speed_x = 1.3
	drone.walk_speed_y = 0.9
	drone.gravity = 0.45
	drone.body_width = 34
	drone.body_height = 26
	drone.body_depth = 6
	drone.color = Color("5e9e8f")
	drone.combo_start = drone_drop
	drone.hover_height = 92
	drone.ai_strike_range = 90
	drone.knockdown_frames = 50
	drone.getup_frames = 30
	_save(drone, "res://data/fighters/delivery_drone.tres")

	var seller := FighterData.new()
	seller.display_name = "Upselling-Verkäufer"
	seller.max_hp = 35
	seller.walk_speed_x = 1.7
	seller.walk_speed_y = 1.1
	seller.body_width = 26
	seller.body_height = 80
	seller.body_depth = 5
	seller.color = Color("3f7fbf")
	seller.combo_start = pitch
	seller.ai_role = 1
	seller.ai_keep_distance = 170
	seller.ai_flee_range = 110
	seller.stay_on_screen = true
	_save(seller, "res://data/fighters/upselling_seller.tres")

	# Boss: eine FighterData je Phase, Lebensenergie läuft durch
	var f1 := FighterData.new()
	f1.display_name = "Fritz Gabelmann"
	f1.max_hp = 300
	f1.walk_speed_x = 1.6
	f1.walk_speed_y = 1.0
	f1.body_width = 72
	f1.body_height = 70
	f1.body_depth = 10
	f1.color = Color("d98c2b")
	f1.combo_start = charge
	f1.special = pallet
	f1.heavy = true
	f1.front_guard = true
	f1.block_frames = 8
	f1.stay_on_screen = true
	f1.look = &"forklift"
	f1.knockdown_frames = 60
	_save(f1, "res://data/fighters/fritz_1_forklift.tres")

	var f2 := FighterData.new()
	f2.display_name = "Fritz Gabelmann"
	f2.max_hp = 300
	f2.walk_speed_x = 2.6
	f2.walk_speed_y = 1.2
	f2.body_width = 40
	f2.body_height = 80
	f2.body_depth = 10
	f2.color = Color("d98c2b")
	f2.combo_start = clip1
	f2.special = crate
	f2.heavy = true
	f2.hover_height = 60
	f2.stay_on_screen = true
	f2.look = &"shelf"
	_save(f2, "res://data/fighters/fritz_2_shelf.tres")

	var f3 := FighterData.new()
	f3.display_name = "Fritz Gabelmann"
	f3.max_hp = 300
	f3.walk_speed_x = 2.3
	f3.walk_speed_y = 1.5
	f3.body_width = 28
	f3.body_height = 86
	f3.body_depth = 6
	f3.color = Color("8a6d4a")
	f3.combo_start = clip1
	f3.ai_strike_range = 32
	f3.stay_on_screen = true
	f3.look = &"foot"
	f3.knockdown_frames = 40
	f3.getup_frames = 18
	_save(f3, "res://data/fighters/fritz_3_foot.tres")

	# --- Level: Mega-Verteilzentrum ------------------------------------------
	var arm_grab := _attack(&"sorting_arm_grab", 1, 99, [],
		{"damage": 10, "hitstop": 6, "hitstun": 20, "knockdown": true, "knockback_x": 1.0, "knockback_h": 8.0})
	_save(arm_grab, "res://data/attacks/sorting_arm_grab.tres")

	var lvl := LevelData.new()
	lvl.title = "Mega-Verteilzentrum"
	var dock := _section("Laderampe", &"dock", 1120, [
		_wave([packer, packer], false, 40),
		_wave([packer, packer, packer], false, 60),
	])
	var hall := _section("Förderband-Halle", &"conveyor", 1120, [
		_wave([packer, packer, packer], false, 40),
		_wave([packer, packer, drone], false, 60),
		_wave([packer, drone, packer, packer], false, 60),
	])
	hall.conveyor_speed = -0.8
	hall.conveyor_y0 = 262
	hall.conveyor_y1 = 304
	var sorting := _section("Sortieranlage", &"sorting", 1120, [
		_wave([packer, bot, packer], false, 40),
		_wave([bot, packer, seller, packer], false, 60),
	])
	sorting.arms = 2
	sorting.arm_interval = 220
	sorting.arm_attack = arm_grab
	var lift := _section("Lastenaufzug", &"elevator", 640, [
		_wave([packer, packer, packer], true, 50),
		_wave([bot, packer, drone], true, 50),
		_wave([packer, seller, packer, packer], true, 50),
	])
	var yard := _section("Verladehof", &"yard", 960, [])
	var boss_wave := WaveData.new()
	boss_wave.boss = true
	boss_wave.delay = 30
	yard.waves.append(boss_wave)
	lvl.sections.assign([dock, hall, sorting, lift, yard])
	lvl.orders.assign([
		_order("no_damage_section", 1, "Ein Abschnitt ganz ohne Schaden", 40),
		_order("combo", 20, "Eine 20er-Combo", 30),
		_order("band_throws", 5, "5 Gegner aufs Förderband werfen", 40),
	])
	_save(lvl, "res://data/levels/distribution_center.tres")

	print("Daten erzeugt.")
	quit()


func _hb(f0: int, f1: int, ox: int, oh: int, w: int, hgt: int, d: int) -> HitboxData:
	var hb := HitboxData.new()
	hb.frame_start = f0
	hb.frame_end = f1
	hb.offset_x = ox
	hb.offset_h = oh
	hb.width = w
	hb.height = hgt
	hb.depth = d
	return hb


func _attack(id: StringName, total: int, cancel: int, hitboxes: Array, props: Dictionary) -> AttackData:
	var a := AttackData.new()
	a.id = id
	a.total_frames = total
	a.cancel_start = cancel
	var typed: Array[HitboxData] = []
	for hb in hitboxes:
		typed.append(hb)
	a.hitboxes = typed
	for k in props:
		a.set(k, props[k])
	return a


func _level_up(level: int, text: String, hp: int, sp: AttackData, segments: int) -> LevelUpData:
	var lu := LevelUpData.new()
	lu.level = level
	lu.text = text
	lu.max_hp_bonus = hp
	lu.special_up = sp
	lu.super_segments = segments
	return lu


func _costume(id: StringName, name: String, price: int, color: Color) -> CostumeData:
	var c := CostumeData.new()
	c.id = id
	c.display_name = name
	c.price = price
	c.color = color
	return c


func _order(kind: String, target: int, text: String, tips: int) -> OrderData:
	var o := OrderData.new()
	o.kind = kind
	o.target = target
	o.text = text
	o.tips = tips
	return o


func _wave(enemies: Array, drop_in: bool, delay: int) -> WaveData:
	var wv := WaveData.new()
	wv.enemies.assign(enemies)
	wv.drop_in = drop_in
	wv.delay = delay
	return wv


func _section(title: String, kind: StringName, length: int, waves: Array) -> SectionData:
	var s := SectionData.new()
	s.title = title
	s.kind = kind
	s.length = length
	s.waves.assign(waves)
	return s


func _save(res: Resource, path: String) -> void:
	var err := ResourceSaver.save(res, path)
	assert(err == OK, "Speichern fehlgeschlagen: %s" % path)
	res.take_over_path(path)
