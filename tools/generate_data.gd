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
	# 44 Frames Erholung nach der Ramme: Zeit, ihm in die Seite zu fallen.
	var charge := _attack(&"fritz_forklift_charge", 130, 99, [_hb(34, 86, 36, 0, 40, 56, 14)],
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
		"projectile_vh": 0.0, "projectile_gravity": 0.22, "projectile_size": 24})
	var clip3 := _attack(&"fritz_clipboard_3", 26, 99, [_hb(7, 9, 24, 40, 34, 24, 10)],
		{"damage": 9, "hitstop": 6, "hitstun": 30, "knockback_x": 4.0, "knockback_h": 3.0,
		"knockdown": true, "screen_shake": 3, "move_x": 2.0, "move_frames": 6})
	var clip2 := _attack(&"fritz_clipboard_2", 16, 8, [_hb(4, 6, 22, 44, 30, 18, 9)],
		{"damage": 7, "hitstop": 4, "hitstun": 16, "knockback_x": 1.0, "move_x": 1.5,
		"move_frames": 4, "next": clip3})
	# Wutanfall zu Fuß: kurzer Anlauf, dann quer über den Bildschirm
	var rage := _attack(&"fritz_rage_rush", 70, 99, [_hb(22, 52, 10, 10, 34, 60, 12)],
		{"damage": 12, "hitstop": 6, "hitstun": 30, "knockback_x": 4.5, "knockback_h": 4.0,
		"knockdown": true, "screen_shake": 3, "move_x": 7.0, "move_start": 22, "move_frames": 52})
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
		"fritz_rage_rush": rage,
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
			"fritz_clipboard_3", "fritz_clipboard_2", "fritz_clipboard_1", "fritz_rage_rush"]:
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

	_make_heroes(grab_strike, throw, team_throw)

	var items := _make_items()

	var packer := FighterData.new()
	packer.display_name = "Packer"
	packer.max_hp = 40
	# Manchmal fällt ein Eilpaket aus dem Arm
	packer.drop_item = items.parcel
	packer.drop_percent = 20
	packer.walk_speed_x = 1.4
	packer.walk_speed_y = 0.8
	packer.jump_velocity = 6.0
	packer.gravity = 0.42
	packer.body_width = 30
	packer.body_height = 76
	packer.body_depth = 5
	packer.color = Color("7a8fa6")
	packer.combo_start = packer_punch
	packer.sprite = _sprite_sheet("packer", {})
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
	bot.sprite = _sprite_sheet("service_bot", {})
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
	drone.sprite = _sprite_sheet("drone", {})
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
	seller.sprite = _sprite_sheet("seller", {})
	_save(seller, "res://data/fighters/upselling_seller.tres")

	# Boss: eine FighterData je Phase, Lebensenergie läuft durch
	var f1 := FighterData.new()
	f1.display_name = "Fritz Gabelmann"
	f1.voice = &"fritz"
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
	f1.sprite = _sprite_sheet("fritz_forklift", {
		&"fritz_forklift_charge": &"attack", &"fritz_pallet_throw": &"throw"})
	_save(f1, "res://data/fighters/fritz_1_forklift.tres")

	var f2 := FighterData.new()
	f2.display_name = "Fritz Gabelmann"
	f2.voice = &"fritz"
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
	f2.sprite = _sprite_sheet("fritz_shelf", {&"fritz_crate_drop": &"attack"})
	_save(f2, "res://data/fighters/fritz_2_shelf.tres")

	var f3 := FighterData.new()
	f3.display_name = "Fritz Gabelmann"
	f3.voice = &"fritz"
	f3.max_hp = 300
	f3.walk_speed_x = 2.3
	f3.walk_speed_y = 1.5
	f3.body_width = 28
	f3.body_height = 86
	f3.body_depth = 6
	f3.color = Color("8a6d4a")
	f3.combo_start = clip1
	f3.special = rage
	# In Rage: nimmt weniger Schaden, leichte Treffer unterbrechen seine Angriffe nicht
	f3.damage_percent = 60
	f3.attack_armor = 8
	f3.ai_strike_range = 32
	f3.stay_on_screen = true
	f3.look = &"foot"
	f3.knockdown_frames = 40
	f3.getup_frames = 18
	f3.sprite = _sprite_sheet("fritz_foot", {&"fritz_rage_rush": &"rage"})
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
	dock.items.assign([items.walker])
	hall.conveyor_speed = -0.8
	hall.conveyor_y0 = 262
	hall.conveyor_y1 = 304
	var sorting := _section("Sortieranlage", &"sorting", 1120, [
		_wave([packer, bot, packer], false, 40),
		_wave([bot, packer, seller, packer], false, 60),
	])
	hall.items.assign([items.parcel, items.pudding])
	sorting.arms = 2
	sorting.arm_interval = 220
	sorting.arm_attack = arm_grab
	var lift := _section("Lastenaufzug", &"elevator", 640, [
		_wave([packer, packer, packer], true, 50),
		_wave([bot, packer, drone], true, 50),
		_wave([packer, seller, packer, packer], true, 50),
	])
	lift.items.assign([items.pudding])
	var yard := _section("Verladehof", &"yard", 960, [])
	yard.items.assign([items.walker, items.pudding])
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


# --- Gegenstände ------------------------------------------------------------------

func _make_items() -> Dictionary:
	# Rollator: Rammen, dann Überkopf-Schlag; geworfen rollt er weit.
	var walker_slam := _attack(&"item_walker_slam", 30, 99, [_hb(8, 12, 14, 0, 44, 50, 12)],
		{"damage": 14, "hitstop": 10, "hitstun": 30, "knockback_x": 3.0, "knockback_h": 4.0,
		"knockdown": true, "screen_shake": 5, "guard_break": true})
	var walker_ram := _attack(&"item_walker_ram", 22, 12, [_hb(5, 9, 18, 10, 36, 40, 12)],
		{"damage": 9, "hitstop": 7, "hitstun": 22, "knockback_x": 2.5, "move_x": 2.0, "move_frames": 8,
		"screen_shake": 2, "next": walker_slam, "guard_break": true})
	var walker_hit := _attack(&"item_walker_thrown_hit", 1, 99, [],
		{"damage": 16, "hitstop": 8, "hitstun": 30, "knockback_x": 3.0, "knockback_h": 3.0,
		"knockdown": true, "screen_shake": 4})
	var walker_throw := _attack(&"item_walker_throw", 24, 99, [],
		{"projectile_frame": 8, "projectile_impact": walker_hit, "projectile_reflectable": false,
		"projectile_vx": 4.5, "projectile_vh": 1.0, "projectile_gravity": 0.12, "projectile_size": 20,
		"projectile_offset_x": 16, "projectile_offset_h": 24})
	for a in [walker_slam, walker_ram, walker_hit, walker_throw]:
		_save(a, "res://data/attacks/%s.tres" % a.id)
	var walker := ItemData.new()
	walker.id = &"walker"
	walker.display_name = "Rollator"
	walker.attack = walker_ram
	walker.throw_attack = walker_throw
	walker.uses = 6
	walker.width = 22
	walker.height = 20
	_save(walker, "res://data/items/walker.tres")

	# Eilpaket: kurzer Schlag, vor allem zum Werfen
	var parcel_bonk := _attack(&"item_parcel_bonk", 18, 10, [_hb(4, 7, 16, 30, 28, 22, 10)],
		{"damage": 7, "hitstop": 6, "hitstun": 18, "knockback_x": 1.5})
	var parcel_hit := _attack(&"item_parcel_thrown_hit", 1, 99, [],
		{"damage": 12, "hitstop": 7, "hitstun": 26, "knockback_x": 2.0, "knockback_h": 3.0,
		"knockdown": true, "screen_shake": 3})
	var parcel_throw := _attack(&"item_parcel_throw", 20, 99, [],
		{"projectile_frame": 7, "projectile_impact": parcel_hit, "projectile_reflectable": false,
		"projectile_vx": 4.0, "projectile_vh": 2.5, "projectile_gravity": 0.2, "projectile_size": 12,
		"projectile_offset_x": 12, "projectile_offset_h": 40})
	for a in [parcel_bonk, parcel_hit, parcel_throw]:
		_save(a, "res://data/attacks/%s.tres" % a.id)
	var parcel := ItemData.new()
	parcel.id = &"parcel"
	parcel.display_name = "Eilpaket"
	parcel.attack = parcel_bonk
	parcel.throw_attack = parcel_throw
	parcel.uses = 3
	parcel.width = 14
	parcel.height = 12
	_save(parcel, "res://data/items/parcel.tres")

	# Pudding: das, worum es geht. Heilt sofort.
	var pudding := ItemData.new()
	pudding.id = &"pudding"
	pudding.display_name = "Pudding"
	pudding.heal = 40
	pudding.width = 12
	pudding.height = 10
	_save(pudding, "res://data/items/pudding.tres")
	return {"walker": walker, "parcel": parcel, "pudding": pudding}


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


# --- Die drei Slice-Helden -------------------------------------------------

## Kombo-Kette mit drei Richtungs-Finishern. jabs = Liste von [id, total,
## cancel, hitbox, props]; die letzten drei Einträge von fins sind vorwärts,
## oben, unten.
func _chain(jabs: Array, fins: Array) -> AttackData:
	var fin_f := _attack(fins[0][0], fins[0][1], fins[0][2], [fins[0][3]], fins[0][4])
	var fin_u := _attack(fins[1][0], fins[1][1], fins[1][2], [fins[1][3]], fins[1][4])
	var fin_d := _attack(fins[2][0], fins[2][1], fins[2][2], [fins[2][3]], fins[2][4])
	for f in [fin_f, fin_u, fin_d]:
		_save(f, "res://data/attacks/%s.tres" % f.id)
	var next: AttackData = null
	for i in range(jabs.size() - 1, -1, -1):
		var j: Array = jabs[i]
		var props: Dictionary = j[4].duplicate()
		if next == null:
			props["next"] = fin_f
			props["next_up"] = fin_u
			props["next_down"] = fin_d
		else:
			props["next"] = next
		var a := _attack(j[0], j[1], j[2], [j[3]], props)
		_save(a, "res://data/attacks/%s.tres" % a.id)
		next = a
	return next


func _save_attack(a: AttackData) -> AttackData:
	_save(a, "res://data/attacks/%s.tres" % a.id)
	return a


func _make_heroes(grab_strike: AttackData, throw: AttackData, team_throw: AttackData) -> void:
	# Oma Hilde, 82: schnell und technisch. Handtaschen-Combos,
	# Stricknadel-Konter nach jeder Parade, Elektromobil-Ramme.
	var light := {"hitstop": 3, "hitstun": 15, "knockback_x": 0.8, "move_x": 1.2, "move_frames": 3}
	var hilde := FighterData.new()
	hilde.display_name = "Oma Hilde"
	hilde.voice = &"hilde"
	hilde.tagline = "Schnell und technisch"
	hilde.look = &"hilde"
	hilde.max_hp = 90
	hilde.walk_speed_x = 2.5
	hilde.walk_speed_y = 1.5
	hilde.air_speed_x = 2.6
	hilde.jump_velocity = 7.2
	hilde.gravity = 0.44
	hilde.body_width = 24
	hilde.body_height = 80
	hilde.body_depth = 5
	hilde.color = Color("d07fa0")
	hilde.combo_start = _chain([
		[&"hilde_bag_1", 12, 5, _hb(3, 5, 20, 44, 30, 18, 8), light.merged({"damage": 4})],
		[&"hilde_bag_2", 12, 5, _hb(3, 5, 20, 40, 30, 18, 8), light.merged({"damage": 4})],
		[&"hilde_bag_3", 13, 5, _hb(3, 5, 22, 44, 32, 18, 8), light.merged({"damage": 4})],
		[&"hilde_bag_4", 16, 7, _hb(4, 6, 22, 36, 36, 26, 8), light.merged({"damage": 5, "knockback_x": 1.2})],
	], [
		[&"hilde_fin_forward", 28, 12, _hb(6, 9, 24, 30, 40, 26, 10),
			{"damage": 10, "hitstop": 8, "hitstun": 30, "knockback_x": 5.5, "knockback_h": 3.5,
			"knockdown": true, "screen_shake": 3, "move_x": 2.0, "move_frames": 6}],
		[&"hilde_fin_up", 26, 12, _hb(5, 8, 14, 40, 30, 44, 10),
			{"damage": 8, "hitstop": 6, "hitstun": 30, "knockback_x": 0.5, "knockback_h": 8.5,
			"knockdown": true, "screen_shake": 2}],
		[&"hilde_fin_down", 30, 14, _hb(6, 9, 22, 4, 40, 30, 10),
			{"damage": 11, "hitstop": 8, "hitstun": 30, "knockback_x": 1.5, "knockback_h": -6.0,
			"knockdown": true, "screen_shake": 4}],
	])
	hilde.air_attack = _save_attack(_attack(&"hilde_cane_kick", 24, 99, [_hb(4, 15, 22, 16, 34, 24, 10)],
		{"damage": 6, "hitstop": 5, "hitstun": 20, "knockback_x": 2.5, "knockback_h": 2.5, "is_air": true}))
	hilde.special = _save_attack(_attack(&"hilde_scooter_ram", 40, 99, [_hb(6, 30, 20, 10, 44, 50, 12)],
		{"damage": 12, "hitstop": 6, "hitstun": 30, "knockback_x": 4.5, "knockback_h": 3.5,
		"knockdown": true, "screen_shake": 3, "energy_cost": 34, "invuln_frames": 10,
		"guard_break": true, "move_x": 6.0, "move_frames": 30}))
	var hilde_up := _save_attack(_attack(&"hilde_bag_propeller", 34, 99, [_hb(5, 12, 0, 30, 70, 60, 12)],
		{"damage": 12, "hitstop": 7, "hitstun": 30, "knockback_x": 1.0, "knockback_h": 8.5,
		"knockdown": true, "screen_shake": 3, "energy_cost": 30, "invuln_frames": 12,
		"radial_knockback": true, "guard_break": true}))
	hilde.parry_counter = _save_attack(_attack(&"hilde_needle_counter", 20, 99, [_hb(2, 6, 22, 40, 42, 26, 10)],
		{"damage": 14, "hitstop": 10, "hitstun": 30, "knockback_x": 5.0, "knockback_h": 3.0,
		"knockdown": true, "screen_shake": 3, "invuln_frames": 12, "guard_break": true}))
	var blankets := _save_attack(_attack(&"hilde_super_blankets", 34, 99, [_hb(4, 9, 0, 0, 200, 100, 40)],
		{"damage": 14, "hitstop": 10, "hitstun": 40, "knockback_x": 4.5, "knockback_h": 6.5,
		"knockdown": true, "screen_shake": 6, "invuln_frames": 34, "builds_meter": false,
		"radial_knockback": true, "guard_break": true}))
	hilde.super_attack = _save_attack(_attack(&"hilde_super_coffee_trip", 70, 99, [_hb(4, 64, 14, 0, 56, 80, 22)],
		{"damage": 3, "hitstop": 2, "hitstun": 50, "knockback_x": 3.0, "screen_shake": 1,
		"move_x": 6.5, "move_frames": 64, "move_zigzag": 2.5, "zigzag_period": 12,
		"rehit_interval": 6, "invuln_frames": 70, "builds_meter": false, "auto_next": blankets,
		"guard_break": true}))
	_hero_common(hilde, grab_strike, throw, team_throw)
	hilde.level_ups.assign([
		_level_up(2, "+20 Lebensenergie", 20, null, 0),
		_level_up(3, "Neuer Move: Handtaschen-Propeller (Spezial + oben)", 0, hilde_up, 0),
		_level_up(4, "Zweites Segment der Super-Leiste", 0, null, 2),
	])
	hilde.costumes.assign([
		_costume(&"rallye", "Rallye-Overall", 60, Color("d9453a")),
		_costume(&"sonntag", "Sonntagsstaat", 120, Color("e3c86a")),
		_costume(&"dimension", "Dimensionsreisende", 180, Color("2fa39a")),
		_costume(&"punk", "Punk-Oma", 260, Color("7a3a9a")),
	])
	hilde.sprite = _sprite_sheet("hilde", {
		&"hilde_fin_up": &"attack_up",
		&"hilde_fin_down": &"attack_down",
		&"hilde_cane_kick": &"air",
		&"hilde_scooter_ram": &"scooter",
		&"hilde_bag_propeller": &"propeller",
		&"hilde_needle_counter": &"counter",
		&"hilde_super_coffee_trip": &"scooter",
		&"hilde_super_blankets": &"propeller",
	})
	_save(hilde, "res://data/fighters/hero_hilde.tres")

	# Bruno, 47: Zirkusgorilla in Strickjacke. Langsam, schwer, greift aus der
	# Distanz, Rüstung während seiner Schläge.
	var heavy := {"hitstop": 6, "hitstun": 22, "knockback_x": 1.5, "move_x": 1.0, "move_frames": 5}
	var bruno := FighterData.new()
	bruno.display_name = "Bruno"
	bruno.voice = &"bruno"
	bruno.tagline = "Packt aus der Distanz"
	bruno.look = &"bruno"
	bruno.max_hp = 175
	# Dickes Fell: Pakete, Kisten und Maschinen machen ihm weniger aus
	bruno.hazard_damage_percent = 65
	bruno.walk_speed_x = 1.8
	bruno.walk_speed_y = 1.15
	bruno.air_speed_x = 1.8
	bruno.jump_velocity = 6.4
	bruno.gravity = 0.46
	bruno.body_width = 34
	bruno.body_height = 96
	bruno.body_depth = 6
	bruno.color = Color("6b5446")
	bruno.attack_armor = 10
	bruno.grab_reach = 30
	bruno.dodge_speed = 3.2
	bruno.combo_start = _chain([
		[&"bruno_paw_1", 20, 9, _hb(5, 8, 28, 48, 40, 26, 10), heavy.merged({"damage": 7})],
		[&"bruno_paw_2", 22, 10, _hb(6, 9, 28, 44, 42, 28, 10), heavy.merged({"damage": 8})],
	], [
		[&"bruno_fin_forward", 34, 14, _hb(8, 12, 30, 30, 48, 36, 12),
			{"damage": 14, "hitstop": 10, "hitstun": 30, "knockback_x": 6.5, "knockback_h": 4.0,
			"knockdown": true, "screen_shake": 5, "move_x": 1.5, "move_frames": 8}],
		[&"bruno_fin_up", 32, 14, _hb(7, 11, 20, 40, 40, 56, 12),
			{"damage": 12, "hitstop": 8, "hitstun": 30, "knockback_x": 0.5, "knockback_h": 9.0,
			"knockdown": true, "screen_shake": 4}],
		[&"bruno_fin_down", 36, 16, _hb(9, 13, 26, 0, 50, 34, 12),
			{"damage": 14, "hitstop": 10, "hitstun": 30, "knockback_x": 1.5, "knockback_h": -6.5,
			"knockdown": true, "screen_shake": 6}],
	])
	bruno.air_attack = _save_attack(_attack(&"bruno_belly_flop", 30, 99, [_hb(6, 22, 0, 0, 56, 32, 14)],
		{"damage": 10, "hitstop": 7, "hitstun": 24, "knockback_x": 2.0, "knockback_h": 3.0,
		"knockdown": true, "screen_shake": 4, "radial_knockback": true, "is_air": true,
		# kommt von oben über die Gabeln von Fritz' Stapler
		"guard_break": true}))
	bruno.special = _save_attack(_attack(&"bruno_ground_stomp", 40, 99, [_hb(14, 18, 0, 0, 150, 26, 32)],
		{"damage": 12, "hitstop": 7, "hitstun": 30, "knockback_x": 3.0, "knockback_h": 5.0,
		"knockdown": true, "screen_shake": 6, "energy_cost": 34, "invuln_frames": 14,
		"radial_knockback": true, "guard_break": true}))
	var bruno_up := _save_attack(_attack(&"bruno_circus_catapult", 36, 99, [_hb(8, 12, 24, 30, 44, 74, 12)],
		{"damage": 14, "hitstop": 8, "hitstun": 30, "knockback_x": 0.8, "knockback_h": 10.0,
		"knockdown": true, "screen_shake": 4, "energy_cost": 30, "invuln_frames": 10, "guard_break": true}))
	bruno.super_attack = _save_attack(_attack(&"bruno_super_aria", 70, 99, [_hb(30, 36, 0, 0, 1280, 220, 120)],
		{"damage": 22, "hitstop": 12, "hitstun": 40, "knockback_x": 7.0, "knockback_h": 7.0,
		"knockdown": true, "screen_shake": 8, "invuln_frames": 70, "builds_meter": false,
		"radial_knockback": true, "guard_break": true}))
	_hero_common(bruno, grab_strike, throw, team_throw)
	bruno.grab_strike = _save_attack(_attack(&"bruno_bear_hug", 18, 99, [],
		{"damage": 6, "hitstop": 5, "hitstun": 0, "knockback_x": 0.0}))
	bruno.throw_attack = _save_attack(_attack(&"bruno_giant_swing", 24, 99, [],
		{"damage": 16, "hitstop": 8, "hitstun": 30, "knockback_x": 7.5, "knockback_h": 4.0,
		"knockdown": true, "screen_shake": 5, "guard_break": true}))
	bruno.level_ups.assign([
		_level_up(2, "+30 Lebensenergie", 30, null, 0),
		_level_up(3, "Neuer Move: Zirkus-Katapult (Spezial + oben)", 0, bruno_up, 0),
		_level_up(4, "Zweites Segment der Super-Leiste", 0, null, 2),
	])
	bruno.costumes.assign([
		_costume(&"frack", "Zirkusfrack", 60, Color("8a2a3a")),
		_costume(&"smoking", "Opern-Smoking", 120, Color("2a2a3a")),
		_costume(&"pyjama", "Pyjama", 180, Color("8fb8de")),
		_costume(&"dschungel", "Dschungel-Tarnung", 260, Color("5a7a3a")),
	])
	bruno.sprite = _sprite_sheet("bruno", {
		&"bruno_fin_up": &"attack_up",
		&"bruno_fin_down": &"attack_down",
		&"bruno_belly_flop": &"air",
		&"bruno_ground_stomp": &"stomp",
		&"bruno_circus_catapult": &"catapult",
		&"bruno_super_aria": &"aria",
		&"bruno_bear_hug": &"hug",
		&"bruno_giant_swing": &"swing",
	})
	_save(bruno, "res://data/fighters/hero_bruno.tres")

	# Dex "Dash" Dorado, 79: Fahrradkurier, Allrounder. Kick-Combos mit
	# Reichweite, Wheelie-Dash, Pakete als Frisbee.
	var kick := {"hitstop": 3, "hitstun": 16, "knockback_x": 0.9, "move_x": 1.0, "move_frames": 3}
	var dex := FighterData.new()
	dex.display_name = "Dex"
	dex.voice = &"dex"
	dex.tagline = "Allrounder mit Reichweite"
	dex.look = &"dex"
	dex.max_hp = 100
	dex.walk_speed_x = 2.2
	dex.walk_speed_y = 1.4
	dex.air_speed_x = 2.6
	dex.jump_velocity = 7.6
	dex.gravity = 0.42
	dex.body_width = 26
	dex.body_height = 88
	dex.body_depth = 5
	dex.color = Color("2f9d8f")
	dex.combo_start = _chain([
		[&"dex_kick_1", 14, 6, _hb(3, 5, 26, 30, 38, 16, 8), kick.merged({"damage": 4})],
		[&"dex_kick_2", 14, 6, _hb(3, 5, 26, 44, 38, 16, 8), kick.merged({"damage": 4})],
		[&"dex_kick_3", 16, 7, _hb(4, 6, 28, 36, 40, 20, 8), kick.merged({"damage": 5})],
	], [
		[&"dex_fin_forward", 28, 12, _hb(6, 9, 28, 30, 44, 24, 10),
			{"damage": 10, "hitstop": 8, "hitstun": 30, "knockback_x": 5.5, "knockback_h": 3.5,
			"knockdown": true, "screen_shake": 3, "move_x": 2.0, "move_frames": 6}],
		[&"dex_fin_up", 26, 12, _hb(5, 8, 18, 40, 32, 48, 10),
			{"damage": 8, "hitstop": 6, "hitstun": 30, "knockback_x": 0.5, "knockback_h": 8.0,
			"knockdown": true, "screen_shake": 2}],
		[&"dex_fin_down", 30, 14, _hb(6, 9, 24, 4, 44, 30, 10),
			{"damage": 11, "hitstop": 8, "hitstun": 30, "knockback_x": 1.5, "knockback_h": -6.0,
			"knockdown": true, "screen_shake": 4}],
	])
	dex.air_attack = _save_attack(_attack(&"dex_flying_kick", 28, 99, [_hb(4, 18, 22, 12, 36, 26, 10)],
		{"damage": 7, "hitstop": 5, "hitstun": 20, "knockback_x": 3.0, "knockback_h": 2.5, "is_air": true}))
	dex.special = _save_attack(_attack(&"dex_wheelie_dash", 34, 99, [_hb(4, 24, 18, 20, 38, 52, 12)],
		{"damage": 10, "hitstop": 6, "hitstun": 30, "knockback_x": 4.0, "knockback_h": 4.0,
		"knockdown": true, "screen_shake": 3, "energy_cost": 28, "invuln_frames": 8,
		"guard_break": true, "move_x": 7.0, "move_frames": 24}))
	var frisbee_hit := _save_attack(_attack(&"dex_frisbee_hit", 1, 99, [],
		{"damage": 10, "hitstop": 6, "hitstun": 30, "knockback_x": 3.0, "knockback_h": 3.0,
		"knockdown": true, "screen_shake": 2}))
	var frisbee := _save_attack(_attack(&"dex_parcel_frisbee", 26, 99, [],
		{"energy_cost": 20, "projectile_frame": 9, "projectile_impact": frisbee_hit,
		"projectile_reflectable": false, "projectile_offset_x": 22, "projectile_offset_h": 52,
		"projectile_vx": 7.0, "projectile_vh": 0.0, "projectile_gravity": 0.0, "projectile_size": 14}))
	var signature := _save_attack(_attack(&"dex_super_signature", 30, 99, [_hb(4, 9, 0, 0, 160, 100, 40)],
		{"damage": 12, "hitstop": 10, "hitstun": 40, "knockback_x": 4.5, "knockback_h": 6.0,
		"knockdown": true, "screen_shake": 5, "invuln_frames": 30, "builds_meter": false,
		"radial_knockback": true, "guard_break": true}))
	dex.super_attack = _save_attack(_attack(&"dex_super_same_day", 80, 99, [_hb(4, 72, 10, 0, 50, 80, 26)],
		{"damage": 3, "hitstop": 2, "hitstun": 50, "knockback_x": 3.0, "screen_shake": 1,
		"move_x": 8.0, "move_frames": 72, "move_zigzag": 3.5, "zigzag_period": 8,
		"rehit_interval": 5, "invuln_frames": 80, "builds_meter": false, "auto_next": signature,
		"guard_break": true}))
	_hero_common(dex, grab_strike, throw, team_throw)
	dex.level_ups.assign([
		_level_up(2, "+20 Lebensenergie", 20, null, 0),
		_level_up(3, "Neuer Move: Paket-Frisbee (Spezial + oben)", 0, frisbee, 0),
		_level_up(4, "Zweites Segment der Super-Leiste", 0, null, 2),
	])
	dex.costumes.assign([
		_costume(&"monat", "Mitarbeiter des Monats", 60, Color("e0a82e")),
		_costume(&"nacht", "Nachtkurier", 120, Color("2c3e6a")),
		_costume(&"neon", "Retro-Neon", 180, Color("e05ab0")),
		_costume(&"polar", "Polarexpress", 260, Color("dfe8f2")),
	])
	dex.sprite = _sprite_sheet("dex", {
		&"dex_fin_up": &"attack_up",
		&"dex_fin_down": &"attack_down",
		&"dex_flying_kick": &"air",
		&"dex_wheelie_dash": &"wheelie",
		&"dex_parcel_frisbee": &"frisbee",
		&"dex_super_same_day": &"wheelie",
		&"dex_super_signature": &"sign",
	})
	_save(dex, "res://data/fighters/hero_dex.tres")


func _hero_common(d: FighterData, grab_strike: AttackData, throw: AttackData, team_throw: AttackData) -> void:
	d.can_dodge = true
	d.can_grab = true
	d.grab_strike = grab_strike
	d.throw_attack = throw
	d.can_coop = true
	d.team_throw_attack = team_throw


func _level_up(level: int, text: String, hp: int, sp: AttackData, segments: int) -> LevelUpData:
	var lu := LevelUpData.new()
	lu.level = level
	lu.text = text
	lu.max_hp_bonus = hp
	lu.special_up = sp
	lu.super_segments = segments
	return lu


## Liest assets/sprites/<name>.json (von tools/sprites/make_<name>.py) und
## legt data/sprites/<name>_sprite.tres an.
func _sprite_sheet(name: String, attack_anims: Dictionary) -> SpriteSheetData:
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/sprites/%s.json" % name))
	var sheet := SpriteSheetData.new()
	sheet.texture = load("res://assets/sprites/%s.png" % name)
	sheet.frame_size = Vector2i(int(meta.frame_size[0]), int(meta.frame_size[1]))
	sheet.columns = int(meta.columns)
	sheet.origin = Vector2i(int(meta.origin[0]), int(meta.origin[1]))
	var anims := {}
	for key: String in meta.anims:
		var a: Array = meta.anims[key]
		anims[StringName(key)] = [int(a[0]), int(a[1]), int(a[2])]
	sheet.anims = anims
	sheet.attack_anims = attack_anims
	var swap := PackedColorArray()
	for hex: String in meta.swap_colors:
		swap.append(Color(hex))
	sheet.swap_colors = swap
	_save(sheet, "res://data/sprites/%s_sprite.tres" % name)
	return sheet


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
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var err := ResourceSaver.save(res, path)
	assert(err == OK, "Speichern fehlgeschlagen: %s" % path)
	res.take_over_path(path)
