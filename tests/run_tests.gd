extends SceneTree
## Headless-Tests für die Kampfsimulation.
##   godot --headless --path . --script res://tests/run_tests.gd
## Exit-Code 0 = alles grün.

const HERO_PATH := "res://data/fighters/test_hero.tres"
const PACKER_PATH := "res://data/fighters/packer.tres"
const BOT_PATH := "res://data/fighters/service_bot.tres"
const DRONE_PATH := "res://data/fighters/delivery_drone.tres"
const SELLER_PATH := "res://data/fighters/upselling_seller.tres"
const FP := World.FP

var hero: FighterData
var packer: FighterData
var bot: FighterData
var drone: FighterData
var seller: FighterData
var fritz: Array[FighterData] = []
var level: LevelData
var hilde: FighterData
var bruno: FighterData
var dex: FighterData
var _failures: int = 0
var _checks: int = 0
var _current: String = ""
var _test_count: int = 0
var _done: bool = false


func _initialize() -> void:
	hero = load(HERO_PATH)
	packer = load(PACKER_PATH)
	bot = load(BOT_PATH)
	drone = load(DRONE_PATH)
	seller = load(SELLER_PATH)
	fritz.assign([load("res://data/fighters/fritz_1_forklift.tres"),
		load("res://data/fighters/fritz_2_shelf.tres"), load("res://data/fighters/fritz_3_foot.tres")])
	level = load("res://data/levels/distribution_center.tres")
	hilde = load("res://data/fighters/hero_hilde.tres")
	bruno = load("res://data/fighters/hero_bruno.tres")
	dex = load("res://data/fighters/hero_dex.tres")
	var tests := [
		"test_game_scene_loads",
		"test_determinism",
		"test_walk_is_fixed_point",
		"test_jump_lands",
		"test_depth_band_blocks_hits",
		"test_hit_applies_hitstop_and_knockback",
		"test_hitstop_freezes_both",
		"test_full_combo_chain",
		"test_buffer_accepts_early_press",
		"test_buffer_expires_after_8_frames",
		"test_buffer_does_not_age_during_hitstop",
		"test_finisher_up_launches",
		"test_finisher_down_knocks_down",
		"test_juggle_gravity_increases",
		"test_attack_tokens_limit",
		"test_tokens_scale_with_players",
		"test_packer_attacks_player",
		"test_enemy_dies_and_is_removed",
		"test_dodge_moves_and_is_invulnerable",
		"test_parry_staggers_attacker",
		"test_dodge_in_invuln_window_evades_without_parry",
		"test_dodge_too_early_gets_hit",
		"test_special_costs_energy_and_hits_both_sides",
		"test_special_needs_energy",
		"test_energy_regenerates",
		"test_grab_and_knee",
		"test_throw_hits_other_enemy",
		"test_back_throw",
		"test_grab_breaks_free_after_timeout",
		"test_grab_released_when_holder_is_hit",
		"test_hits_fill_super_meter",
		"test_parry_fills_super_meter",
		"test_super_needs_full_meter",
		"test_super_rush_multi_hits_and_finishes",
		"test_special_knocks_back_away_from_attacker",
		"test_taunt_fills_meter_when_completed",
		"test_taunt_interrupted_gives_no_taunt_meter",
		"test_high_five_shares_health",
		"test_high_five_with_short_delay",
		"test_team_throw_hits_enemy_and_lands_safely",
		"test_carried_player_can_jump_off",
		"test_downed_player_can_be_revived",
		"test_everyone_down_respawns_all",
		"test_enemies_ignore_downed_players",
		"test_bot_blocks_front_hits",
		"test_bot_hit_from_behind",
		"test_special_breaks_guard",
		"test_bot_can_be_grabbed",
		"test_bot_hittable_when_staggered",
		"test_bot_turns_slowly",
		"test_bot_attacks_player",
		"test_waves_add_bots",
		"test_drone_hovers",
		"test_ground_jab_misses_drone",
		"test_jump_kick_downs_drone",
		"test_drone_package_hits_player",
		"test_package_can_be_reflected",
		"test_package_bursts_on_ground",
		"test_waves_add_drones_later",
		"test_seller_buffs_colleague",
		"test_buffed_enemy_hits_harder",
		"test_buffed_enemy_shrugs_off_jabs",
		"test_buffed_enemy_falls_to_finisher",
		"test_seller_cast_can_be_interrupted",
		"test_seller_flees",
		"test_seller_stays_on_screen",
		"test_waves_add_seller_later",
		"test_boss_forklift_is_heavy_and_guards_front",
		"test_boss_cannot_be_grabbed_on_forklift",
		"test_boss_charge_knocks_player_down",
		"test_boss_phase_two_on_shelf",
		"test_boss_crate_lands_on_player",
		"test_boss_crate_can_be_reflected",
		"test_projectile_landing_prediction",
		"test_solo_player_takes_less_damage",
		"test_solo_waves_are_smaller",
		"test_enemy_hp_scales_with_players",
		"test_enemy_does_not_strike_from_offscreen",
		"test_boss_coffee_break_after_missed_crates",
		"test_boss_crate_falls_slower",
		"test_boss_charge_has_long_recovery",
		"test_boss_on_foot_takes_less_damage",
		"test_boss_on_foot_rage_rush",
		"test_boss_calls_reinforcements",
		"test_boss_phase_three_on_foot",
		"test_boss_defeat",
		"test_boss_appears_in_wave_five",
		"test_boss_fight_is_deterministic",
		"test_level_loads_sections",
		"test_level_camera_locks_in_arena",
		"test_level_section_clear_advances",
		"test_level_camera_never_scrolls_back",
		"test_conveyor_carries_standing_fighter",
		"test_conveyor_ships_downed_enemy",
		"test_conveyor_reports_band_throw",
		"test_sorting_arm_grabs_player",
		"test_sorting_arm_grabs_enemies_too",
		"test_elevator_enemies_drop_in",
		"test_boss_section_completes_level",
		"test_full_level_is_deterministic",
		"test_ko_is_credited_with_tips",
		"test_combo_builds_style",
		"test_parry_is_counted",
		"test_band_throw_counts_for_thrower",
		"test_shipped_enemy_credits_last_hitter",
		"test_order_combo_completes",
		"test_order_band_throws_completes",
		"test_order_no_damage_section",
		"test_fragile_modifier_one_hit",
		"test_super_segments_store_two_supers",
		"test_special_up_needs_unlock",
		"test_progress_levels_from_xp",
		"test_progress_builds_levelled_hero",
		"test_progress_award_and_save_roundtrip",
		"test_progress_costumes_and_modifier",
		"test_progress_costume_per_slot",
		"test_english_texts_complete",
		"test_language_switch",
		"test_heroes_are_complete",
		"test_heroes_play_differently",
		"test_hilde_counters_after_parry",
		"test_hilde_scooter_ram_travels",
		"test_bruno_grabs_from_distance",
		"test_bruno_armor_during_attacks",
		"test_bruno_aria_hits_whole_screen",
		"test_dex_frisbee_hits_and_credits",
		"test_zigzag_super_changes_depth",
		"test_heroes_level_deterministic",
		"test_hilde_sprite_sheet_is_complete",
		"test_hilde_sprite_follows_state",
		"test_hilde_view_uses_sprite", "test_fritz_view_switches_sheet_per_phase",
		"test_sounds_load",
		"test_event_sounds",
		"test_fighters_make_sounds",
		"test_volume_settings", "test_story_texts_translated", "test_voices_and_mix", "test_attack_phase_mapping", "test_say_schedules_syllables", "test_audio_buses", "test_feedback_settings_saved", "test_upgrade_tree", "test_key_rebinding_swaps", "test_bruno_thick_fur", "test_item_pickup_swing_and_drop", "test_item_throw_and_break", "test_pudding_heals", "test_team_hit_and_juggle_events", "test_level_places_items", "test_bindings_saved_and_applied", "test_hit_event_carries_damage_and_ko", "test_damage_numbers_merge_and_toggle",
		"test_solo_lives_and_game_over",
		"test_revive_costs_no_life",
		"test_player_without_lives_is_out",
		"test_continue_halves_tips",
		"test_knee_ko_throws_without_crash",
	]
	for t in tests:
		_current = t
		call(t)
	_test_count = tests.size() + 1


## Tests, die einen echten Szenenbaum brauchen, laufen im ersten Frame.
func _process(_delta: float) -> bool:
	if _done:
		return true
	_done = true
	for t in ["test_menu_flow"]:
		_current = t
		call(t)
	print("")
	if _failures == 0:
		print("OK: %d Tests, %d Prüfungen" % [_test_count, _checks])
		quit(0)
	else:
		print("FEHLER: %d von %d Prüfungen fehlgeschlagen" % [_failures, _checks])
		quit(1)
	return true


# --- Hilfen -----------------------------------------------------------------

func _check(cond: bool, msg: String) -> void:
	_checks += 1
	if not cond:
		_failures += 1
		printerr("  [%s] %s" % [_current, msg])


func _world_with_hero() -> World:
	var w := World.new(42)
	var p := w.add_player(0, hero)
	# Ohne Solo-Hilfe, damit Schadenswerte genau prüfbar bleiben
	# (die Hilfe hat eigene Tests).
	p.damage_taken_percent = 100
	return w


## Gegner ohne KI an fester Position (als Trainingspuppe).
func _dummy(w: World, px: int, py: int) -> Fighter:
	var f := w.spawn_enemy(packer, px, py)
	w.brains.pop_back()
	return f


func _run(w: World, ticks: int, bits: int = 0) -> void:
	for i in ticks:
		w.tick([bits, 0, 0, 0])


func _press(w: World, bits: int) -> void:
	w.tick([bits, 0, 0, 0])
	w.tick([0, 0, 0, 0])


## Puppe genau in Schlagweite vor den Helden stellen.
func _place_in_front(w: World, p: Fighter, dist_px: int = 22, depth_px: int = 0) -> Fighter:
	p.facing = 1
	return _dummy(w, p.x + dist_px * FP, p.y + depth_px * FP)


func _scripted_inputs(n: int) -> Array:
	var rng := DetRng.new(7)
	var out := []
	var held := 0
	for i in n:
		if i % 6 == 0:
			held = rng.next_u32() & 0x1FF
		out.append([held, (held * 3) & 0x1FF, 0, 0])
	return out


# --- Tests ------------------------------------------------------------------

## Kompiliert alle Spiel-Skripte (Darstellung, HUD, Eingabe), damit auch
## Fehler außerhalb der Simulation in der CI auffallen.
func test_game_scene_loads() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	_check(scene != null, "Hauptszene lädt")
	if scene == null:
		return
	var main := scene.instantiate()
	_check(main != null and main.get_script() != null, "Hauptszene lässt sich instanziieren")
	for path in ["res://src/game/fighter_view.gd", "res://src/game/projectile_view.gd",
			"res://src/game/effects_view.gd", "res://src/game/hud_view.gd",
			"res://src/game/arena_view.gd", "res://src/game/input_router.gd",
			"res://src/game/hazard_view.gd", "res://src/game/menus.gd", "res://src/game/lobby_view.gd",
			"res://src/game/i18n.gd"]:
		var script: GDScript = load(path)
		_check(script != null and script.can_instantiate(), "Skript kompiliert: %s" % path)
	main.queue_free()

func test_determinism() -> void:
	var inputs := _scripted_inputs(1800)
	var sums: Array = []
	for run in 2:
		var w := World.new(1234)
		w.wave_enemy = packer
		w.wave_extras.assign([bot, drone, seller])
		w.waves_enabled = true
		w.add_player(0, hero)
		w.add_player(1, hero)
		var trace := []
		for i in inputs.size():
			w.tick(inputs[i])
			if i % 60 == 0:
				trace.append(w.checksum())
		trace.append(w.checksum())
		sums.append(trace)
		_check(w.wave_number > 0, "Es sollten Gegnerwellen erschienen sein")
	_check(sums[0] == sums[1], "Zwei Läufe mit gleichen Eingaben müssen identisch sein")
	var w2 := World.new(999)
	w2.wave_enemy = packer
	w2.waves_enabled = true
	w2.add_player(0, hero)
	w2.add_player(1, hero)
	for i in inputs.size():
		w2.tick(inputs[i])
	_check(w2.checksum() != sums[0][-1], "Anderer Seed sollte anderen Verlauf ergeben")


func test_walk_is_fixed_point() -> void:
	var w := _world_with_hero()
	var p := w.players[0]
	var x0 := p.x
	var y0 := p.y
	_run(w, 10, InputBits.RIGHT | InputBits.DOWN)
	_check(p.x - x0 == 10 * World.fp(hero.walk_speed_x), "Laufen nach rechts in exakten Subpixeln")
	_check(p.y - y0 == 10 * World.fp(hero.walk_speed_y), "Laufen in die Tiefe in exakten Subpixeln")
	_check(p.state == Fighter.State.WALK, "Zustand WALK")


func test_jump_lands() -> void:
	var w := _world_with_hero()
	var p := w.players[0]
	_press(w, InputBits.JUMP)
	_check(p.state == Fighter.State.JUMP and p.h > 0, "Springt ab")
	var max_h := 0
	for i in 120:
		w.tick([0, 0, 0, 0])
		max_h = maxi(max_h, p.h)
		if p.state != Fighter.State.JUMP:
			break
	_check(max_h > 40 * FP, "Sprunghöhe über 40 px (war %d)" % (max_h / FP))
	_check(p.h == 0 and p.state == Fighter.State.LAND, "Landet wieder")


func test_depth_band_blocks_hits() -> void:
	var w := _world_with_hero()
	var p := w.players[0]
	var far := _place_in_front(w, p, 22, 30)
	_press(w, InputBits.ATTACK)
	_run(w, 10)
	_check(far.hp == far.data.max_hp, "Ziel 30 px tiefer wird nicht getroffen")

	var w2 := _world_with_hero()
	var p2 := w2.players[0]
	var near := _place_in_front(w2, p2, 22, 8)
	_press(w2, InputBits.ATTACK)
	_run(w2, 10)
	_check(near.hp < near.data.max_hp, "Ziel 8 px tiefer liegt im Tiefenband und wird getroffen")


func test_hit_applies_hitstop_and_knockback() -> void:
	var w := _world_with_hero()
	var p := w.players[0]
	var d := _place_in_front(w, p)
	var jab: AttackData = hero.combo_start
	_press(w, InputBits.ATTACK)
	var hit_tick := -1
	for i in 10:
		if d.was_hit:
			hit_tick = i
			break
		w.tick([0, 0, 0, 0])
	_check(hit_tick >= 0, "Jab trifft")
	_check(d.hp == d.data.max_hp - jab.damage, "Schaden laut AttackData")
	_check(d.state == Fighter.State.HITSTUN, "Ziel taumelt")
	_check(d.facing == -p.facing, "Ziel dreht sich zum Angreifer")
	var x_before := d.x
	_run(w, jab.hitstop + 4)
	_check(d.x > x_before, "Rückstoß schiebt das Ziel weg")


func test_hitstop_freezes_both() -> void:
	var w := _world_with_hero()
	var p := w.players[0]
	var d := _place_in_front(w, p)
	_press(w, InputBits.ATTACK)
	while not d.was_hit:
		w.tick([0, 0, 0, 0])
	var stop: int = hero.combo_start.hitstop
	_check(p.hitstop == stop and d.hitstop == stop, "Beide bekommen %d Frames Hitstop" % stop)
	var frame := p.attack_frame
	var dx := d.x
	_run(w, stop - 1)
	_check(p.attack_frame == frame and d.x == dx, "Während Hitstop bewegt sich nichts")
	_run(w, 2)
	_check(p.attack_frame > frame, "Nach Hitstop läuft der Angriff weiter")


func test_full_combo_chain() -> void:
	var w := _world_with_hero()
	var p := w.players[0]
	var d := _place_in_front(w, p)
	var seen: Array[StringName] = []
	for i in 160:
		var bits := InputBits.ATTACK if i % 4 < 2 else 0
		w.tick([bits, 0, 0, 0])
		if p.attack and (seen.is_empty() or seen[-1] != p.attack.id):
			seen.append(p.attack.id)
		if d.state == Fighter.State.LAUNCHED:
			break
	_check(seen.slice(0, 4) == [&"hero_jab_1", &"hero_jab_2", &"hero_jab_3", &"hero_finisher_forward"],
			"Kette jab1 > jab2 > jab3 > Finisher (war %s)" % [seen])
	_check(d.state == Fighter.State.LAUNCHED, "Finisher schleudert weg")
	_check(p.combo_hits == 4, "Combo-Zähler 4 (war %d)" % p.combo_hits)


func _make_attack(total: int, cancel: int, next_attack: AttackData) -> AttackData:
	var a := AttackData.new()
	a.id = &"test"
	a.total_frames = total
	a.cancel_start = cancel
	a.next = next_attack
	return a


func test_buffer_accepts_early_press() -> void:
	var follow := _make_attack(10, 99, null)
	var first := _make_attack(30, 20, follow)
	var data: FighterData = hero.duplicate()
	data.combo_start = first
	var w := World.new(1)
	var p := w.add_player(0, data)
	_press(w, InputBits.ATTACK)  # startet "first", Frame 0..1
	# Bis Frame 13 warten, dann drücken: 7 Frames vor dem Cancel-Fenster.
	while p.attack_frame < 12:
		w.tick([0, 0, 0, 0])
	_press(w, InputBits.ATTACK)
	while p.attack == first and p.attack_frame < 25:
		w.tick([0, 0, 0, 0])
	_check(p.attack == follow, "Eingabe 7 Frames vor dem Fenster wird gepuffert")


func test_buffer_expires_after_8_frames() -> void:
	var follow := _make_attack(10, 99, null)
	var first := _make_attack(30, 20, follow)
	var data: FighterData = hero.duplicate()
	data.combo_start = first
	var w := World.new(1)
	var p := w.add_player(0, data)
	_press(w, InputBits.ATTACK)
	while p.attack_frame < 9:
		w.tick([0, 0, 0, 0])
	_press(w, InputBits.ATTACK)  # 10 Frames vor dem Fenster: verfällt
	while p.state == Fighter.State.ATTACK and p.attack == first:
		w.tick([0, 0, 0, 0])
	_check(p.attack != follow, "Zu frühe Eingabe verfällt nach 8 Frames")
	_check(p.state == Fighter.State.IDLE, "Angriff endet normal")


func test_buffer_does_not_age_during_hitstop() -> void:
	var w := _world_with_hero()
	var p := w.players[0]
	var d := _place_in_front(w, p)
	_press(w, InputBits.ATTACK)
	while not d.was_hit:
		w.tick([0, 0, 0, 0])
	_check(p.hitstop > 0, "Hitstop aktiv")
	_press(w, InputBits.ATTACK)  # während des Hitstops gedrückt
	var buffered := p.buffer_attack
	_check(buffered == Fighter.BUFFER_FRAMES, "Puffer bleibt im Hitstop voll (war %d)" % buffered)
	while p.attack == hero.combo_start:
		w.tick([0, 0, 0, 0])
	_check(p.attack == hero.combo_start.next, "Gepufferte Eingabe aus dem Hitstop startet jab2")


func _combo_to_finisher(direction: int) -> Array:
	var w := _world_with_hero()
	var p := w.players[0]
	var d := _place_in_front(w, p)
	for i in 200:
		var bits := InputBits.ATTACK if i % 4 < 2 else 0
		if p.attack == hero.combo_start.next.next:  # während jab3 Richtung halten
			bits |= direction
		w.tick([bits, 0, 0, 0])
		if p.attack and p.attack.id.begins_with("hero_finisher"):
			break
	return [w, p, d]


func test_finisher_up_launches() -> void:
	var r := _combo_to_finisher(InputBits.UP)
	var w: World = r[0]
	var p: Fighter = r[1]
	var d: Fighter = r[2]
	_check(p.attack.id == &"hero_finisher_up", "Oben + Angriff wählt den Launcher")
	var max_h := 0
	for i in 60:
		w.tick([0, 0, 0, 0])
		max_h = maxi(max_h, d.h)
	_check(max_h > 60 * FP, "Launcher wirft hoch (war %d px)" % (max_h / FP))


func test_finisher_down_knocks_down() -> void:
	var r := _combo_to_finisher(InputBits.DOWN)
	var w: World = r[0]
	var p: Fighter = r[1]
	var d: Fighter = r[2]
	_check(p.attack.id == &"hero_finisher_down", "Unten + Angriff wählt den Schmetterer")
	var knocked := false
	for i in 80:
		w.tick([0, 0, 0, 0])
		if d.state == Fighter.State.KNOCKDOWN:
			knocked = true
			break
	_check(knocked, "Ziel liegt am Boden")


func test_juggle_gravity_increases() -> void:
	var w := World.new(1)
	var d := _dummy(w, 300 * FP, 280 * FP)
	var a := Fighter.new(99, 0, hero, 280 * FP, 280 * FP)
	var pop: AttackData = hero.air_attack
	d.take_hit(a, pop)
	var air_time_1 := 0
	while d.state == Fighter.State.LAUNCHED and air_time_1 < 300:
		w.tick([0, 0, 0, 0])
		air_time_1 += 1
	var w2 := World.new(1)
	var d2 := _dummy(w2, 300 * FP, 280 * FP)
	d2.juggle = 5
	d2.h = 1
	d2.state = Fighter.State.LAUNCHED
	d2.take_hit(a, pop)
	var air_time_2 := 0
	while d2.state == Fighter.State.LAUNCHED and air_time_2 < 300:
		w2.tick([0, 0, 0, 0])
		air_time_2 += 1
	_check(air_time_2 < air_time_1, "Nach vielen Luft-Treffern fällt das Ziel schneller (%d < %d)" % [air_time_2, air_time_1])


func test_attack_tokens_limit() -> void:
	var w := _world_with_hero()
	var p := w.players[0]
	for i in 6:
		w.spawn_enemy(packer, p.x + (60 + i * 20) * FP * (1 if i % 2 == 0 else -1), p.y + (i - 3) * 8 * FP)
	var max_holders := 0
	var max_attacking := 0
	for i in 1200:
		w.tick([0, 0, 0, 0])
		max_holders = maxi(max_holders, w.tokens.holders.size())
		var attacking := 0
		for f in w.fighters:
			if f.team == 1 and f.state == Fighter.State.ATTACK:
				attacking += 1
		max_attacking = maxi(max_attacking, attacking)
	_check(w.tokens.max_tokens == 2, "1 Spieler = 2 Tokens")
	_check(max_holders <= 2, "Nie mehr als 2 Token-Halter (war %d)" % max_holders)
	_check(max_attacking <= 2, "Nie mehr als 2 gleichzeitige Angriffe (war %d)" % max_attacking)
	_check(max_attacking >= 1, "Gegner greifen überhaupt an")


func test_tokens_scale_with_players() -> void:
	var w := World.new(1)
	for slot in 4:
		w.add_player(slot, hero)
	_check(w.tokens.max_tokens == 5, "4 Spieler = 5 Tokens")


func test_packer_attacks_player() -> void:
	var w := _world_with_hero()
	var p := w.players[0]
	w.spawn_enemy(packer, p.x + 150 * FP, p.y)
	var hurt := false
	for i in 600:
		w.tick([0, 0, 0, 0])
		if p.hp < p.data.max_hp:
			hurt = true
			break
	_check(hurt, "Ein Packer läuft heran und trifft einen stillstehenden Spieler")


func test_enemy_dies_and_is_removed() -> void:
	var w := _world_with_hero()
	var p := w.players[0]
	var d := _place_in_front(w, p)
	d.hp = 1
	_press(w, InputBits.ATTACK)
	_run(w, 200)
	_check(not w.fighters.has(d), "Besiegter Gegner verschwindet nach dem Fallen")
	_check(w.enemy_count() == 0, "Keine Gegner mehr übrig")


# --- Ausweichen und Parieren ------------------------------------------------

func test_dodge_moves_and_is_invulnerable() -> void:
	var w := _world_with_hero()
	var p := w.players[0]
	var x0 := p.x
	w.tick([InputBits.DODGE | InputBits.RIGHT, 0, 0, 0])
	_check(p.state == Fighter.State.DODGE, "Ausweichen startet den Dash")
	_check(not p.is_hittable(), "Zu Beginn des Dashs unverwundbar")
	_run(w, 4)
	_check(p.x - x0 >= 4 * World.fp(hero.dodge_speed), "Dash bewegt schnell nach vorne")
	_run(w, hero.dodge_frames)
	_check(p.state == Fighter.State.IDLE, "Dash endet")
	_check(p.is_hittable(), "Danach wieder verwundbar")

	var w2 := _world_with_hero()
	var p2 := w2.players[0]
	var x1 := p2.x
	w2.tick([InputBits.DODGE, 0, 0, 0])
	_run(w2, 3)
	_check(p2.x < x1 and p2.facing == 1, "Ohne Richtung: Dash nach hinten, Blick bleibt vorne")


## Packer-Puppe rechts vom Helden, die sofort zuschlägt. Der Held weicht im
## Tick `dodge_tick` aus (Dash auf der Stelle, damit nur das Timing zählt).
## Der Schlag trifft im Tick, in dem attack_frame die erste aktive Hitbox erreicht.
func _dodge_against_punch(dodge_tick: int) -> Array:
	var data: FighterData = hero.duplicate()
	data.dodge_speed = 0.0
	var w := World.new(3)
	var p := w.add_player(0, data)
	p.facing = 1
	var d := _dummy(w, p.x + 40 * FP, p.y)
	d.facing = -1
	d.start_attack(packer.combo_start)
	var parried := false
	for t in range(1, 40):
		w.tick([InputBits.DODGE if t == dodge_tick else 0, 0, 0, 0])
		for e in w.events:
			if e.type == "parry":
				parried = true
	return [w, p, d, parried]


func _punch_hit_tick() -> int:
	return packer.combo_start.first_active_frame()


func test_parry_staggers_attacker() -> void:
	var r := _dodge_against_punch(_punch_hit_tick() - 2)
	var w: World = r[0]
	var p: Fighter = r[1]
	var d: Fighter = r[2]
	_check(r[3], "Ausweichen 2 Frames vor dem Treffer löst eine Parade aus")
	_check(p.hp == p.data.max_hp, "Parade: kein Schaden")
	_check(d.state == Fighter.State.HITSTUN, "Angreifer taumelt")
	_check(d.state_timer > 20, "Angreifer taumelt lange (Konterchance)")
	_check(p.state == Fighter.State.IDLE and p.invuln_timer > 0, "Parierender ist sofort frei und kurz geschützt")
	_check(w.slowmo_timer > 0, "Parade löst Zeitlupe aus")


func test_dodge_in_invuln_window_evades_without_parry() -> void:
	var r := _dodge_against_punch(_punch_hit_tick() - 6)
	var p: Fighter = r[1]
	var d: Fighter = r[2]
	_check(not r[3], "6 Frames vorher ist zu früh für die Parade")
	_check(p.hp == p.data.max_hp, "Aber die Unverwundbarkeit schützt noch")
	_check(d.state != Fighter.State.HITSTUN, "Angreifer taumelt nicht")


func test_dodge_too_early_gets_hit() -> void:
	var r := _dodge_against_punch(1)
	var p: Fighter = r[1]
	_check(not r[3], "Keine Parade")
	_check(p.hp < p.data.max_hp, "Zu frühes Ausweichen schützt nicht")


# --- Energie und Spezial ----------------------------------------------------

func test_special_costs_energy_and_hits_both_sides() -> void:
	var w := _world_with_hero()
	var p := w.players[0]
	var front := _place_in_front(w, p, 24)
	var back := _dummy(w, p.x - 24 * FP, p.y)
	w.tick([InputBits.SPECIAL, 0, 0, 0])
	_check(p.attack == hero.special, "Spezial startet")
	_check(p.energy == hero.max_energy - hero.special.energy_cost, "Spezial kostet Energie")
	_check(not p.is_hittable(), "Spezial ist zu Beginn unverwundbar")
	_run(w, 30)
	_check(front.hp < front.data.max_hp and back.hp < back.data.max_hp, "Trifft vorne und hinten")


func test_special_needs_energy() -> void:
	var w := _world_with_hero()
	var p := w.players[0]
	p.energy = hero.special.energy_cost - 1
	w.tick([InputBits.SPECIAL, 0, 0, 0])
	_check(p.state == Fighter.State.IDLE, "Ohne genug Energie passiert nichts")


func test_energy_regenerates() -> void:
	var w := _world_with_hero()
	var p := w.players[0]
	p.energy = 0
	_run(w, hero.energy_regen_ticks * 10)
	_check(p.energy == 10, "Energie lädt sich auf (war %d)" % p.energy)


# --- Greifen und Werfen -----------------------------------------------------

func _grab_setup() -> Array:
	var w := _world_with_hero()
	var p := w.players[0]
	var d := _place_in_front(w, p, 30)
	w.tick([InputBits.RIGHT, 0, 0, 0])
	return [w, p, d]


func test_grab_and_knee() -> void:
	var r := _grab_setup()
	var w: World = r[0]
	var p: Fighter = r[1]
	var d: Fighter = r[2]
	_check(p.state == Fighter.State.GRAB, "Hineinlaufen packt den Gegner")
	_check(d.state == Fighter.State.GRABBED, "Gegner ist gepackt")
	_run(w, Fighter.GRAB_START_DELAY)
	_press(w, InputBits.ATTACK)
	_check(d.hp == d.data.max_hp - hero.grab_strike.damage, "Knie-Stoß macht Schaden")
	_check(d.state == Fighter.State.GRABBED, "Gegner bleibt im Griff")
	for i in Fighter.GRAB_MAX_STRIKES:
		_run(w, hero.grab_strike.total_frames)
		_press(w, InputBits.ATTACK)
	_run(w, 8)
	_check(d.state == Fighter.State.LAUNCHED or d.state == Fighter.State.KNOCKDOWN, "Nach %d Knie-Stößen folgt automatisch der Wurf" % Fighter.GRAB_MAX_STRIKES)


## Gefunden vom Playtest-Bot: Ein Knie-Stoß, der ausknockt, wirft den
## Gegner, danach darf der Griff nicht mehr auf ihn zugreifen.
func test_knee_ko_throws_without_crash() -> void:
	var r := _grab_setup()
	var w: World = r[0]
	var p: Fighter = r[1]
	var d: Fighter = r[2]
	_run(w, Fighter.GRAB_START_DELAY)
	d.hp = 1
	_press(w, InputBits.ATTACK)
	_check(p.grab_target == null and p.state != Fighter.State.GRAB, "Griff endet mit dem Wurf")
	_run(w, 5)
	_check(d.hp == 0 and d.state in [Fighter.State.LAUNCHED, Fighter.State.KNOCKDOWN, Fighter.State.DEAD],
			"Ausgeknockter Gegner fliegt")


func test_throw_hits_other_enemy() -> void:
	var r := _grab_setup()
	var w: World = r[0]
	var p: Fighter = r[1]
	var d: Fighter = r[2]
	var other := _dummy(w, p.x + 100 * FP, p.y)
	_run(w, Fighter.GRAB_START_DELAY)
	_press(w, InputBits.ATTACK | InputBits.RIGHT)
	_check(d.state == Fighter.State.LAUNCHED and d.thrown_attack != null, "Wurf nach vorne")
	_check(d.hp == d.data.max_hp - hero.throw_attack.damage, "Wurf macht Schaden")
	_run(w, 40)
	_check(other.hp < other.data.max_hp, "Geworfener Gegner trifft einen anderen Gegner")
	_check(d.x > p.x, "Fliegt in Wurfrichtung")


func test_back_throw() -> void:
	var r := _grab_setup()
	var w: World = r[0]
	var p: Fighter = r[1]
	var d: Fighter = r[2]
	_run(w, Fighter.GRAB_START_DELAY)
	_press(w, InputBits.ATTACK | InputBits.LEFT)
	_check(d.state == Fighter.State.LAUNCHED and d.vx < 0, "Wurf nach hinten fliegt nach links")
	_check(p.facing == -1, "Werfer dreht sich um")


func test_grab_breaks_free_after_timeout() -> void:
	var r := _grab_setup()
	var w: World = r[0]
	var p: Fighter = r[1]
	var d: Fighter = r[2]
	_run(w, Fighter.GRAB_HOLD_FRAMES + 2)
	_check(d.state != Fighter.State.GRABBED, "Gegner reißt sich los")
	_check(p.state != Fighter.State.GRAB, "Griff endet")


func test_grab_released_when_holder_is_hit() -> void:
	var r := _grab_setup()
	var w: World = r[0]
	var p: Fighter = r[1]
	var d: Fighter = r[2]
	var attacker := _dummy(w, p.x - 30 * FP, p.y)
	p.take_hit(attacker, packer.combo_start)
	_run(w, 10)
	_check(d.state != Fighter.State.GRABBED, "Treffer auf den Halter befreit den Gegner")


# --- Super-Leiste und Super -------------------------------------------------

func test_hits_fill_super_meter() -> void:
	var w := _world_with_hero()
	var p := w.players[0]
	p.super_meter = 0
	var d := _place_in_front(w, p)
	for i in 160:
		w.tick([InputBits.ATTACK if i % 4 < 2 else 0, 0, 0, 0])
		if d.state == Fighter.State.LAUNCHED:
			break
	_run(w, 5)
	var expected := 4 + 4 + 6 + 10
	_check(p.super_meter == expected, "Leiste füllt sich um den Schaden (%d, war %d)" % [expected, p.super_meter])


func test_parry_fills_super_meter() -> void:
	var r := _dodge_against_punch(_punch_hit_tick() - 2)
	var p: Fighter = r[1]
	_check(p.super_meter == Fighter.PARRY_METER, "Parade füllt die Leiste (war %d)" % p.super_meter)


func test_super_needs_full_meter() -> void:
	var w := _world_with_hero()
	var p := w.players[0]
	p.super_meter = Fighter.SUPER_MAX - 1
	w.tick([InputBits.SPECIAL | InputBits.JUMP, 0, 0, 0])
	_check(p.state == Fighter.State.IDLE, "Ohne volle Leiste: kein Super, auch kein Sprung oder Spezial")
	w.tick([0, 0, 0, 0])
	p.super_meter = Fighter.SUPER_MAX
	w.tick([InputBits.SPECIAL | InputBits.JUMP, 0, 0, 0])
	var started := false
	for e in w.events:
		if e.type == "super":
			started = true
	_check(p.attack == hero.super_attack, "Volle Leiste: Super startet")
	_check(started, "Super meldet sich für den Bildschirmeffekt")
	_check(p.super_meter == 0, "Super verbraucht die Leiste")
	_check(not p.is_hittable(), "Super ist unverwundbar")


func test_super_rush_multi_hits_and_finishes() -> void:
	var w := _world_with_hero()
	var p := w.players[0]
	var d := _place_in_front(w, p, 40)
	d.hp = 200
	p.super_meter = Fighter.SUPER_MAX
	w.tick([InputBits.SPECIAL | InputBits.JUMP, 0, 0, 0])
	var saw_finish := false
	for i in 120:
		w.tick([0, 0, 0, 0])
		if p.attack == hero.super_attack.auto_next:
			saw_finish = true
	_check(200 - d.hp >= 3 * hero.super_attack.damage + hero.super_attack.auto_next.damage,
			"Sturmlauf trifft mehrfach, dann die Druckwelle (Schaden %d)" % (200 - d.hp))
	_check(saw_finish, "Druckwelle folgt automatisch")
	_check(p.super_meter == 0, "Super-Treffer füllen die Leiste nicht wieder")


func test_special_knocks_back_away_from_attacker() -> void:
	var w := _world_with_hero()
	var p := w.players[0]
	var back := _dummy(w, p.x - 24 * FP, p.y)
	w.tick([InputBits.SPECIAL, 0, 0, 0])
	var hit := false
	for i in 30:
		w.tick([0, 0, 0, 0])
		if back.state == Fighter.State.LAUNCHED and back.hitstop == 0:
			hit = true
			break
	_check(hit and back.vx < 0, "Gegner hinten fliegt nach hinten weg")


func test_taunt_fills_meter_when_completed() -> void:
	var w := _world_with_hero()
	var p := w.players[0]
	p.super_meter = 0
	w.tick([InputBits.TAUNT, 0, 0, 0])
	_check(p.state == Fighter.State.TAUNT, "Spott startet")
	_run(w, hero.taunt_frames + 2)
	_check(p.super_meter == hero.taunt_meter, "Fertiger Spott füllt die Leiste")
	_check(p.state == Fighter.State.IDLE, "Spott endet")


func test_taunt_interrupted_gives_no_taunt_meter() -> void:
	var w := _world_with_hero()
	var p := w.players[0]
	p.super_meter = 0
	var d := _dummy(w, p.x + 200 * FP, p.y)
	w.tick([InputBits.TAUNT, 0, 0, 0])
	_run(w, 5)
	p.take_hit(d, packer.combo_start)
	_run(w, hero.taunt_frames)
	_check(p.super_meter == packer.combo_start.damage / 2, "Unterbrochener Spott gibt nichts (war %d)" % p.super_meter)


# --- Balance: Solo-Hilfe und Koop-Skalierung --------------------------------

func test_solo_player_takes_less_damage() -> void:
	var w := World.new(42)
	var p := w.add_player(0, hero)
	var d := _dummy(w, p.x + 200 * FP, p.y)
	p.take_hit(d, packer.combo_start)
	var solo := p.data.max_hp - p.hp
	_check(solo < packer.combo_start.damage, "Solo weniger Schaden (%d statt %d)" % [solo, packer.combo_start.damage])
	var q := w.add_player(1, hero)
	_check(p.damage_taken_percent == 100 and q.damage_taken_percent == 100, "Zu zweit voller Schaden")


func test_solo_waves_are_smaller() -> void:
	var wv := WaveData.new()
	wv.enemies.assign([packer, packer, packer, packer, packer])
	var w := World.new(42)
	w.add_player(0, hero)
	w.spawn_wave(wv)
	_check(w.enemy_count() == World.SOLO_MAX_WAVE, "Solo höchstens %d Gegner je Welle (%d)" % [World.SOLO_MAX_WAVE, w.enemy_count()])
	var w2 := World.new(42)
	w2.add_player(0, hero)
	w2.add_player(1, hero)
	w2.spawn_wave(wv)
	_check(w2.enemy_count() == 5, "Zu zweit die volle Welle")


func test_enemy_hp_scales_with_players() -> void:
	var w := World.new(42)
	w.add_player(0, hero)
	var e1 := w.spawn_enemy(packer, 300 * FP, 300 * FP)
	_check(e1.max_hp == packer.max_hp, "Solo normale Energie")
	w.add_player(1, hero)
	w.add_player(2, hero)
	var e3 := w.spawn_enemy(packer, 300 * FP, 300 * FP)
	_check(e3.max_hp == packer.max_hp * (100 + 2 * World.ENEMY_HP_PER_PLAYER) / 100 and e3.hp == e3.max_hp,
			"Zu dritt mehr Energie (%d)" % e3.max_hp)
	w.boss_phases.assign(fritz)
	var b := w.spawn_boss(400 * FP, 300 * FP)
	_check(b.max_hp == fritz[0].max_hp * (100 + 2 * World.BOSS_HP_PER_PLAYER) / 100, "Fritz skaliert stärker (%d)" % b.max_hp)
	b.hp = b.max_hp / 2
	_run(w, 2)
	var brain: BossBrain = w.brains[-1]
	_check(brain.phase == 2 and b.max_hp == fritz[1].max_hp * (100 + 2 * World.BOSS_HP_PER_PLAYER) / 100,
			"Phasenwechsel behält die Skalierung")


func test_enemy_does_not_strike_from_offscreen() -> void:
	var w := _world_with_hero()
	var p := w.players[0]
	p.x = w.camera_x + 30 * FP  # Held ganz links am Bildrand
	var e := w.spawn_enemy(packer, w.camera_x - 60 * FP, p.y)
	var offscreen_attack := false
	for i in 400:
		p.hp = p.max_hp
		w.tick([0, 0, 0, 0])
		if e.is_attacking() and e.x < w.camera_x + 8 * FP:
			offscreen_attack = true
	_check(not offscreen_attack, "Kein Angriff vom linken Bildrand aus")
	_check(e.x > p.x, "Packer geht auf die Bildseite des Helden")


# --- Koop -------------------------------------------------------------------

func _two_players() -> Array:
	var w := World.new(11)
	var a := w.add_player(0, hero)
	var b := w.add_player(1, hero)
	b.y = a.y
	b.x = a.x + 30 * FP
	a.facing = 1
	b.facing = -1
	return [w, a, b]


func test_high_five_shares_health() -> void:
	var r := _two_players()
	var w: World = r[0]
	var a: Fighter = r[1]
	var b: Fighter = r[2]
	a.hp = 20
	w.tick([InputBits.TAUNT, InputBits.TAUNT, 0, 0])
	_check(a.state == Fighter.State.HIGH_FIVE and b.state == Fighter.State.HIGH_FIVE, "Beide klatschen ab")
	_check(a.hp == 60 and b.hp == 60, "Energie wird geteilt (%d / %d)" % [a.hp, b.hp])


func test_high_five_with_short_delay() -> void:
	var r := _two_players()
	var w: World = r[0]
	var a: Fighter = r[1]
	var b: Fighter = r[2]
	# Partner steht etwas weiter weg, damit der erste Spott ihn nicht hochhebt.
	b.x = a.x + 60 * FP
	w.tick([InputBits.TAUNT, 0, 0, 0])
	_check(a.state == Fighter.State.TAUNT, "Erster Spieler spottet allein")
	b.x = a.x + 30 * FP
	_run(w, 6)
	w.tick([0, InputBits.TAUNT, 0, 0])
	_check(a.state == Fighter.State.HIGH_FIVE and b.state == Fighter.State.HIGH_FIVE,
			"Spott des Partners kurz danach wird zum High-Five")


func test_team_throw_hits_enemy_and_lands_safely() -> void:
	var r := _two_players()
	var w: World = r[0]
	var a: Fighter = r[1]
	var b: Fighter = r[2]
	var enemy := _dummy(w, a.x + 150 * FP, a.y)
	w.tick([InputBits.TAUNT, 0, 0, 0])
	_check(a.state == Fighter.State.TEAM_CARRY and b.state == Fighter.State.CARRIED, "Mitspieler wird hochgehoben")
	_check(b.h > 50 * FP, "Getragener ist über dem Kopf")
	_run(w, 3)
	_press(w, InputBits.ATTACK)
	_check(b.state == Fighter.State.LAUNCHED and b.vx > 0, "Teamwurf schleudert nach vorne")
	var landed_safe := false
	for i in 120:
		w.tick([0, 0, 0, 0])
		if b.state == Fighter.State.LAND:
			landed_safe = true
			break
	_check(enemy.hp < enemy.max_hp, "Geworfener Mitspieler trifft den Gegner")
	_check(landed_safe, "Mitspieler landet auf den Füßen")
	_check(b.hp == b.data.max_hp, "Mitspieler nimmt keinen Schaden")


func test_carried_player_can_jump_off() -> void:
	var r := _two_players()
	var w: World = r[0]
	var a: Fighter = r[1]
	var b: Fighter = r[2]
	w.tick([InputBits.TAUNT, 0, 0, 0])
	_run(w, 3)
	w.tick([0, InputBits.JUMP, 0, 0])
	_check(b.state == Fighter.State.JUMP, "Getragener springt ab")
	w.tick([0, 0, 0, 0])
	_check(a.state == Fighter.State.IDLE, "Träger ist wieder frei")


func _knock_out(w: World, f: Fighter) -> void:
	var d := _dummy(w, f.x + 300 * FP, f.y)
	f.hp = 1
	f.take_hit(d, packer.combo_start)
	for i in 200:
		w.tick([0, 0, 0, 0])
		if f.state in [Fighter.State.DOWNED, Fighter.State.GETUP, Fighter.State.DEAD] or w.game_over:
			break
	w.fighters.erase(d)


func test_downed_player_can_be_revived() -> void:
	var r := _two_players()
	var w: World = r[0]
	var a: Fighter = r[1]
	var b: Fighter = r[2]
	_knock_out(w, b)
	_check(b.state == Fighter.State.DOWNED, "Mitspieler bleibt liegen")
	_check(not b.is_hittable(), "Liegende können nicht getroffen werden")
	b.x = a.x + 30 * FP
	b.y = a.y
	w.tick([InputBits.TAUNT, 0, 0, 0])
	_check(a.state == Fighter.State.REVIVE, "Koop-Taste neben Liegendem belebt wieder")
	_run(w, hero.revive_frames + 2)
	_check(b.state == Fighter.State.GETUP or b.state == Fighter.State.IDLE, "Mitspieler steht auf")
	_check(b.hp == hero.max_hp / 2, "Mit halber Energie")


func test_everyone_down_respawns_all() -> void:
	var r := _two_players()
	var w: World = r[0]
	var a: Fighter = r[1]
	var b: Fighter = r[2]
	_knock_out(w, b)
	_check(b.state == Fighter.State.DOWNED, "Erster liegt")
	_knock_out(w, a)
	_check(a.state == Fighter.State.GETUP and b.state == Fighter.State.GETUP, "Liegen alle, stehen alle auf")
	_check(a.hp == hero.max_hp and b.hp == hero.max_hp, "Mit voller Energie")
	_check(a.lives == World.START_LIVES - 1 and b.lives == World.START_LIVES - 1, "Das kostet jeden ein Leben")
	_check(a.invuln_timer > 0, "Danach kurz unverwundbar")


func test_enemies_ignore_downed_players() -> void:
	var r := _two_players()
	var w: World = r[0]
	var a: Fighter = r[1]
	var b: Fighter = r[2]
	_knock_out(w, b)
	var e := w.spawn_enemy(packer, b.x + 20 * FP, b.y)
	_check(w.nearest_player(e) == a, "Gegner zielen auf den stehenden Spieler")


# --- Kundenservice-Bot ------------------------------------------------------

func _bot_in_front(w: World, p: Fighter, bot_facing: int, dist_px: int = 26) -> Fighter:
	p.facing = 1
	var b := w.spawn_enemy(bot, p.x + dist_px * FP, p.y)
	w.brains.pop_back()
	b.facing = bot_facing
	return b


func test_bot_blocks_front_hits() -> void:
	var w := _world_with_hero()
	var p := w.players[0]
	var b := _bot_in_front(w, p, -1)
	var blocked := false
	_press(w, InputBits.ATTACK)
	for i in 10:
		w.tick([0, 0, 0, 0])
		for e in w.events:
			if e.type == "block":
				blocked = true
	_check(blocked, "Schlag von vorne wird geblockt")
	_check(b.hp == bot.max_hp, "Kein Schaden durch den Schild")
	_check(p.combo_hits == 0, "Geblockte Treffer zählen nicht")


func test_bot_hit_from_behind() -> void:
	var w := _world_with_hero()
	var p := w.players[0]
	var b := _bot_in_front(w, p, 1)
	_press(w, InputBits.ATTACK)
	_run(w, 10)
	_check(b.hp < bot.max_hp, "Von hinten trifft der Schlag")


func test_special_breaks_guard() -> void:
	var w := _world_with_hero()
	var p := w.players[0]
	var b := _bot_in_front(w, p, -1)
	w.tick([InputBits.SPECIAL, 0, 0, 0])
	_run(w, 20)
	_check(b.hp < bot.max_hp, "Spezial durchbricht den Schild")


func test_bot_can_be_grabbed() -> void:
	var w := _world_with_hero()
	var p := w.players[0]
	var b := _bot_in_front(w, p, -1, 32)
	w.tick([InputBits.RIGHT, 0, 0, 0])
	_check(p.state == Fighter.State.GRAB and b.state == Fighter.State.GRABBED, "Bot lässt sich packen")


func test_bot_hittable_when_staggered() -> void:
	var w := _world_with_hero()
	var p := w.players[0]
	var b := _bot_in_front(w, p, -1)
	b.get_parried()
	_press(w, InputBits.ATTACK)
	_run(w, 10)
	_check(b.hp < bot.max_hp, "Taumelnder Bot (z. B. nach Parade) blockt nicht")


func test_bot_turns_slowly() -> void:
	var w := _world_with_hero()
	var p := w.players[0]
	var b := w.spawn_enemy(bot, p.x + 120 * FP, p.y)
	b.facing = -1
	w.brains[-1].facing_dir = -1
	_run(w, 2)
	p.x = b.x + 60 * FP  # Spieler springt hinter den Bot
	_run(w, bot.ai_turn_delay - 5)
	_check(b.facing == -1, "Bot schaut noch in die alte Richtung")
	_run(w, 12)
	_check(b.facing == 1, "Nach der Verzögerung dreht er sich um")


func test_bot_attacks_player() -> void:
	var w := _world_with_hero()
	var p := w.players[0]
	var b := w.spawn_enemy(bot, p.x + 150 * FP, p.y)
	var hurt := false
	for i in 900:
		w.tick([0, 0, 0, 0])
		if p.hp < p.data.max_hp:
			hurt = true
			break
	_check(hurt, "Bot läuft heran und trifft mit dem Schildstoß")


func test_waves_add_bots() -> void:
	var w := _world_with_hero()
	w.wave_enemy = packer
	w.wave_extras.assign([bot])
	w.waves_enabled = true
	w.wave_number = 1
	w.wave_timer = 1
	w.tick([0, 0, 0, 0])
	var bots := 0
	for f in w.fighters:
		if f.data == bot:
			bots += 1
	_check(w.wave_number == 2 and bots == 1, "Ab Welle 2 kommt ein Bot dazu (Bots: %d)" % bots)


# --- Lieferdrohne -----------------------------------------------------------

func _drone_at(w: World, px: int, py: int, facing: int) -> Fighter:
	var d := w.spawn_enemy(drone, px, py)
	w.brains.pop_back()
	d.facing = facing
	d.h = drone.hover_height * FP
	return d


func test_drone_hovers() -> void:
	var w := _world_with_hero()
	var p := w.players[0]
	var d := w.spawn_enemy(drone, p.x + 200 * FP, p.y)
	_run(w, 60)
	_check(absi(d.h - drone.hover_height * FP) <= 2 * FP, "Drohne schwebt in %d px Höhe (war %d)" % [drone.hover_height, d.h / FP])


func test_ground_jab_misses_drone() -> void:
	var w := _world_with_hero()
	var p := w.players[0]
	p.facing = 1
	var d := _drone_at(w, p.x + 24 * FP, p.y, -1)
	_press(w, InputBits.ATTACK)
	_run(w, 10)
	_check(d.hp == drone.max_hp, "Schlag am Boden erreicht die Drohne nicht")


func test_jump_kick_downs_drone() -> void:
	var w := _world_with_hero()
	var p := w.players[0]
	p.facing = 1
	var d := _drone_at(w, p.x + 30 * FP, p.y, -1)
	_press(w, InputBits.JUMP)
	_run(w, 8)
	_press(w, InputBits.ATTACK)
	var fell := false
	for i in 120:
		w.tick([0, 0, 0, 0])
		if d.state == Fighter.State.KNOCKDOWN:
			fell = true
			break
	_check(d.hp < drone.max_hp, "Sprungtritt trifft die Drohne")
	_check(fell and d.h == 0, "Getroffene Drohne stürzt zu Boden")
	_run(w, drone.knockdown_frames + drone.getup_frames + 40)
	_check(d.h > 50 * FP, "Danach steigt sie wieder auf")


func test_drone_package_hits_player() -> void:
	var w := _world_with_hero()
	var p := w.players[0]
	var d := _drone_at(w, p.x + drone.ai_strike_range * FP, p.y, -1)
	d.start_attack(drone.combo_start)
	var spawned := false
	for i in 80:
		w.tick([0, 0, 0, 0])
		if not w.projectiles.is_empty():
			spawned = true
	_check(spawned, "Drohne wirft ein Paket")
	_check(p.hp == p.data.max_hp - drone.combo_start.projectile_impact.damage, "Paket trifft den Spieler")


func test_projectile_landing_prediction() -> void:
	var w := _world_with_hero()
	var p := w.players[0]
	p.x = 100 * FP  # aus dem Weg
	var d := _drone_at(w, 400 * FP, 300 * FP, -1)
	d.start_attack(drone.combo_start)
	var predicted := Vector2i(-1, -1)
	var tracked: Projectile = null
	for i in 200:
		w.tick([0, 0, 0, 0])
		if tracked == null and not w.projectiles.is_empty():
			tracked = w.projectiles[0]
			predicted = tracked.predict_landing()
		if tracked != null and (tracked.h <= 0 or not tracked.alive or not tracked in w.projectiles):
			break
	var landed := Vector2i(tracked.x, tracked.y) if tracked != null else Vector2i(-2, -2)
	_check(predicted == landed, "Vorwarnung zeigt den echten Landepunkt (%s / %s)" % [predicted, landed])


func test_package_can_be_reflected() -> void:
	var w := _world_with_hero()
	var p := w.players[0]
	p.facing = 1
	var d := _drone_at(w, p.x + drone.ai_strike_range * FP, p.y, -1)
	d.start_attack(drone.combo_start)
	var reflected := false
	var pressed := false
	for i in 90:
		var bits := 0
		# Zuschlagen, sobald das Paket kurz vor dem Spieler ist
		if not pressed and not w.projectiles.is_empty() and w.projectiles[0].x - p.x <= 48 * FP:
			bits = InputBits.ATTACK
			pressed = true
		w.tick([bits, 0, 0, 0])
		for e in w.events:
			if e.type == "reflect":
				reflected = true
	_check(reflected, "Schlag schlägt das Paket zurück")
	_check(p.hp == p.data.max_hp, "Spieler bleibt unverletzt")
	_check(d.hp <= drone.max_hp - drone.combo_start.projectile_reflect.damage, "Zurückgeschlagenes Paket trifft die Drohne")


func test_package_bursts_on_ground() -> void:
	var w := _world_with_hero()
	var p := w.players[0]
	var d := _drone_at(w, p.x + 250 * FP, p.y, 1)
	d.start_attack(drone.combo_start)
	var burst := false
	for i in 80:
		w.tick([0, 0, 0, 0])
		for e in w.events:
			if e.type == "burst":
				burst = true
	_check(burst and w.projectiles.is_empty(), "Paket zerplatzt am Boden")


func test_waves_add_drones_later() -> void:
	var w := _world_with_hero()
	w.wave_enemy = packer
	w.wave_extras.assign([bot, drone])
	w.waves_enabled = true
	w.wave_number = 2
	w.wave_timer = 1
	w.tick([0, 0, 0, 0])
	var drones := 0
	var bots := 0
	for f in w.fighters:
		if f.data == drone:
			drones += 1
		elif f.data == bot:
			bots += 1
	_check(w.wave_number == 3 and drones == 1 and bots == 1, "Welle 3: ein Bot und eine Drohne (%d/%d)" % [bots, drones])


# --- Upselling-Verkäufer ----------------------------------------------------

func test_seller_buffs_colleague() -> void:
	var w := _world_with_hero()
	var p := w.players[0]
	var s := w.spawn_enemy(seller, p.x + 200 * FP, p.y)
	var k := _dummy(w, p.x + 120 * FP, p.y)
	var buffed := false
	for i in 200:
		w.tick([0, 0, 0, 0])
		for e in w.events:
			if e.type == "buff" and e.target == k.id:
				buffed = true
		if buffed:
			break
	_check(buffed and k.buff_timer > 0, "Verkäufer verstärkt den Packer")
	_check(s.hp == seller.max_hp, "Verkäufer greift nicht selbst an (unversehrt)")


func test_buffed_enemy_hits_harder() -> void:
	var w := _world_with_hero()
	var p := w.players[0]
	var k := _dummy(w, p.x + 40 * FP, p.y)
	k.facing = -1
	k.buff_timer = 600
	k.start_attack(packer.combo_start)
	_run(w, 40)
	var expected := packer.combo_start.damage * Fighter.BUFF_DAMAGE_PERCENT / 100
	_check(p.hp == p.data.max_hp - expected, "Verstärkter Packer macht %d statt %d Schaden" % [expected, packer.combo_start.damage])


func test_buffed_enemy_shrugs_off_jabs() -> void:
	var w := _world_with_hero()
	var p := w.players[0]
	var k := _place_in_front(w, p)
	k.buff_timer = 600
	_press(w, InputBits.ATTACK)
	_run(w, 6)
	_check(k.hp < k.data.max_hp, "Jab macht trotzdem Schaden")
	_check(k.state != Fighter.State.HITSTUN, "Aber er taumelt nicht (Panzerung)")


func test_buffed_enemy_falls_to_finisher() -> void:
	var w := _world_with_hero()
	var p := w.players[0]
	var k := _place_in_front(w, p, 36)
	k.buff_timer = 600
	w.tick([InputBits.SPECIAL, 0, 0, 0])
	_run(w, 16)
	_check(k.state == Fighter.State.LAUNCHED or k.state == Fighter.State.KNOCKDOWN, "Spezial wirft auch Verstärkte um")


func test_seller_cast_can_be_interrupted() -> void:
	var w := _world_with_hero()
	var p := w.players[0]
	p.facing = 1
	var s := w.spawn_enemy(seller, p.x + 22 * FP, p.y)
	w.brains.pop_back()
	var k := _dummy(w, p.x + 120 * FP, p.y)
	s.start_attack(seller.combo_start)
	_press(w, InputBits.ATTACK)
	_run(w, seller.combo_start.buff_frame + 5)
	_check(k.buff_timer == 0, "Treffer unterbricht das Anpreisen")


func test_seller_flees() -> void:
	var w := _world_with_hero()
	var p := w.players[0]
	w.camera_x = 0
	var s := w.spawn_enemy(seller, p.x + 60 * FP, p.y)
	var x0 := s.x
	_run(w, 40)
	_check(s.x - x0 > 30 * FP, "Verkäufer flieht vor dem Spieler (%d px)" % ((s.x - x0) / FP))


func test_seller_stays_on_screen() -> void:
	var w := _world_with_hero()
	var p := w.players[0]
	var s := w.spawn_enemy(seller, p.x + 60 * FP, p.y)
	_run(w, 400)
	_check(s.x <= w.camera_x + World.VIEW_W - World.SCREEN_MARGIN, "Verkäufer bleibt im Bild")


func test_waves_add_seller_later() -> void:
	var w := _world_with_hero()
	w.wave_enemy = packer
	w.wave_extras.assign([bot, drone, seller])
	w.waves_enabled = true
	w.wave_number = 3
	w.wave_timer = 1
	w.tick([0, 0, 0, 0])
	var sellers := 0
	for f in w.fighters:
		if f.data == seller:
			sellers += 1
	_check(w.wave_number == 4 and sellers == 1, "Ab Welle 4 kommt ein Verkäufer (%d)" % sellers)


# --- Boss Fritz Gabelmann ---------------------------------------------------

func _boss_world() -> World:
	var w := _world_with_hero()
	w.wave_enemy = packer
	w.boss_phases.assign(fritz)
	return w


## Boss ohne KI direkt vor (oder hinter) den Helden stellen.
func _boss_dummy(w: World, p: Fighter, dist_px: int, facing: int) -> Fighter:
	var b := w.spawn_boss(p.x + dist_px * FP, p.y)
	w.brains.pop_back()
	b.facing = facing
	return b


func test_boss_forklift_is_heavy_and_guards_front() -> void:
	var w := _boss_world()
	var p := w.players[0]
	p.facing = 1
	var b := _boss_dummy(w, p, 44, -1)
	_press(w, InputBits.ATTACK)
	_run(w, 8)
	_check(b.hp == b.data.max_hp, "Gabeln vorne blocken")
	var w2 := _boss_world()
	var p2 := w2.players[0]
	p2.facing = 1
	var b2 := _boss_dummy(w2, p2, 44, 1)
	_press(w2, InputBits.ATTACK)
	_run(w2, 8)
	_check(b2.hp < b2.data.max_hp, "Von hinten trifft es")
	_check(b2.state == Fighter.State.IDLE, "Schwergewicht: keine Trefferreaktion")


func test_boss_cannot_be_grabbed_on_forklift() -> void:
	var w := _boss_world()
	var p := w.players[0]
	var b := _boss_dummy(w, p, 50, 1)
	_run(w, 3, InputBits.RIGHT)
	_check(p.state != Fighter.State.GRAB, "Stapler lässt sich nicht packen")


func test_boss_charge_knocks_player_down() -> void:
	var w := _boss_world()
	var p := w.players[0]
	var b := w.spawn_boss(p.x + 200 * FP, p.y)
	var down := false
	for i in 400:
		w.tick([0, 0, 0, 0])
		if p.state == Fighter.State.KNOCKDOWN:
			down = true
			break
	_check(down, "Fritz rammt den Spieler um")


func test_boss_phase_two_on_shelf() -> void:
	var w := _boss_world()
	var p := w.players[0]
	var b := w.spawn_boss(p.x + 200 * FP, p.y)
	var brain: BossBrain = w.brains[-1]
	b.hp = b.data.max_hp * 2 / 3
	var phase_event := false
	for i in 300:
		w.tick([0, 0, 0, 0])
		for e in w.events:
			if e.type == "boss_phase" and e.phase == 2:
				phase_event = true
	_check(brain.phase == 2 and phase_event, "Bei 2/3 Energie wechselt er ins Hochregal")
	_check(b.data == fritz[1] and b.h > 40 * FP, "Oben im Regal (h = %d px)" % (b.h / FP))


func test_boss_crate_lands_on_player() -> void:
	var w := _boss_world()
	var p := w.players[0]
	var b := w.spawn_boss(p.x + 300 * FP, World.FLOOR_MIN_Y)
	w.brains.pop_back()
	b.set_data(fritz[1])
	b.start_attack(fritz[1].special)
	var spawned_at := -1
	var player_x := -1
	for i in 90:
		w.tick([0, 0, 0, 0])
		if spawned_at < 0 and not w.projectiles.is_empty():
			spawned_at = w.projectiles[0].x
			player_x = p.x
	_check(spawned_at >= 0 and spawned_at == player_x, "Kiste fällt genau über dem Spieler")
	_check(p.hp < p.data.max_hp, "Kiste trifft, wenn man stehen bleibt")


func test_boss_crate_can_be_reflected() -> void:
	var w := _boss_world()
	var p := w.players[0]
	p.facing = 1
	var b := w.spawn_boss(p.x + 300 * FP, World.FLOOR_MIN_Y)
	w.brains.pop_back()
	b.set_data(fritz[1])
	b.start_attack(fritz[1].special)
	var hp0 := b.hp
	var placed := false
	var pressed := false
	var reflected := false
	for i in 120:
		var bits := 0
		if not w.projectiles.is_empty():
			var c := w.projectiles[0]
			if not placed:
				# Wie nach einem Schritt zur Seite: Kiste fällt knapp vor dem Helden.
				p.x = c.x - 30 * FP
				p.facing = 1
				placed = true
			elif c.team == 1 and not pressed and c.h <= 100 * FP:
				bits = InputBits.ATTACK
				pressed = true
		w.tick([bits, 0, 0, 0])
		for e in w.events:
			if e.type == "reflect":
				reflected = true
	_check(reflected, "Kiste lässt sich zurückschlagen")
	_check(b.hp <= hp0 - fritz[1].special.projectile_reflect.damage, "Zurückgeschlagene Kiste trifft Fritz")


func test_boss_coffee_break_after_missed_crates() -> void:
	var w := _boss_world()
	var p := w.players[0]
	var b := w.spawn_boss(p.x + 200 * FP, p.y)
	var brain: BossBrain = w.brains[-1]
	b.hp = b.data.max_hp * 2 / 3
	var crates := 0
	var break_at := -1
	for i in 3000:
		p.invuln_timer = 10  # Kisten verfehlen immer
		p.hp = p.data.max_hp
		w.tick([0, 0, 0, 0])
		for e in w.events:
			if e.type == "coffee_break":
				break_at = i
		if break_at >= 0:
			break
		crates = brain.crates_missed
	_check(break_at >= 0, "Nach %d verfehlten Kisten macht Fritz Kaffeepause" % BossBrain.MISSED_CRATES_FOR_BREAK)
	for i in 90:
		p.invuln_timer = 10
		w.tick([0, 0, 0, 0])
	_check(b.h == 0 and b.grounded_timer > 0, "In der Pause steht er unten (h = %d px)" % (b.h / FP))
	# Jetzt kommt man an ihn heran.
	p.invuln_timer = 0
	p.x = b.x - 30 * FP
	p.y = b.y
	p.facing = 1
	var hp0 := b.hp
	_press(w, InputBits.ATTACK)
	_run(w, 20)
	_check(b.hp < hp0, "In der Kaffeepause ist er verwundbar")
	_run(w, BossBrain.COFFEE_BREAK_TICKS + 120)
	_check(b.h > 40 * FP, "Danach geht es zurück ins Regal")


func test_boss_crate_falls_slower() -> void:
	var drop: AttackData = fritz[1].special
	_check(drop.projectile_gravity < 0.3, "Kisten fallen langsamer")


func test_boss_charge_has_long_recovery() -> void:
	var charge: AttackData = null
	for a in [fritz[0].special, fritz[0].combo_start]:
		if a != null and a.id == &"fritz_forklift_charge":
			charge = a
	_check(charge != null, "Ramme gefunden")
	if charge == null:
		return
	var last_active := 0
	for hb in charge.hitboxes:
		last_active = maxi(last_active, hb.frame_end)
	_check(charge.total_frames - last_active >= 40, "Nach der Ramme lange verwundbar (%d Frames)" % (charge.total_frames - last_active))


func test_boss_on_foot_takes_less_damage() -> void:
	var w := _boss_world()
	var p := w.players[0]
	p.facing = 1
	var b := _boss_dummy(w, p, 24, -1)
	b.set_data(fritz[2])
	var hp0 := b.hp
	_press(w, InputBits.ATTACK)
	_run(w, 12)
	var dealt := hp0 - b.hp
	var full := hero.combo_start.damage
	_check(dealt > 0 and dealt < full, "Zu Fuß nimmt er weniger Schaden (%d statt %d)" % [dealt, full])


func test_boss_on_foot_rage_rush() -> void:
	var w := _boss_world()
	var p := w.players[0]
	var b := w.spawn_boss(p.x + 180 * FP, p.y)
	var brain: BossBrain = w.brains[-1]
	b.hp = b.data.max_hp / 3
	_run(w, 120)
	# Wer Abstand hält, wird überrannt.
	for i in 120:
		if b.is_actionable():
			break
		w.tick([0, 0, 0, 0])
	p.x = 100 * FP
	b.x = p.x + 220 * FP
	b.y = p.y
	brain.action_cd = 0
	var raged := false
	for i in 900:
		p.hp = p.data.max_hp
		w.tick([0, 0, 0, 0])
		for e in w.events:
			if e.type == "rage":
				raged = true
		if raged:
			break
	_check(brain.phase == 3 and raged, "Zu Fuß bekommt Fritz Wutanfälle")


func test_boss_calls_reinforcements() -> void:
	var w := _boss_world()
	var p := w.players[0]
	var b := w.spawn_boss(p.x + 200 * FP, p.y)
	b.hp = b.data.max_hp / 2
	var called := false
	for i in 700:
		w.tick([0, 0, 0, 0])
		for e in w.events:
			if e.type == "reinforce":
				called = true
		if called:
			break
	_check(called and w.enemy_count() >= 3, "Fritz ruft Packer zur Verstärkung")


func test_boss_phase_three_on_foot() -> void:
	var w := _boss_world()
	var p := w.players[0]
	var b := w.spawn_boss(p.x + 200 * FP, p.y)
	var brain: BossBrain = w.brains[-1]
	b.hp = b.data.max_hp / 3
	_run(w, 120)
	_check(brain.phase == 3 and b.data == fritz[2], "Bei 1/3 Energie kämpft er zu Fuß")
	_check(not b.data.heavy and b.h == 0, "Zu Fuß ist er kein Schwergewicht mehr")
	var hurt := false
	for i in 400:
		w.tick([0, 0, 0, 0])
		if p.hp < p.data.max_hp:
			hurt = true
			break
	_check(hurt, "Fritz greift mit dem Klemmbrett an")


func test_boss_defeat() -> void:
	var w := _boss_world()
	var p := w.players[0]
	p.facing = 1
	var b := _boss_dummy(w, p, 24, -1)
	b.set_data(fritz[2])
	b.hp = 1
	var defeated := false
	_press(w, InputBits.ATTACK)
	for i in 200:
		w.tick([0, 0, 0, 0])
		for e in w.events:
			if e.type == "boss_defeated":
				defeated = true
	_check(defeated and w.boss_defeated, "Besiegter Boss meldet sich")
	_check(w.boss == null, "Boss verschwindet danach")


func test_boss_appears_in_wave_five() -> void:
	var w := _boss_world()
	w.waves_enabled = true
	w.wave_number = 4
	w.wave_timer = 1
	w.tick([0, 0, 0, 0])
	_check(w.boss != null and w.enemy_count() == 1, "Welle 5 ist der Boss allein")


func test_boss_fight_is_deterministic() -> void:
	var inputs := _scripted_inputs(1500)
	var sums := []
	for run in 2:
		var w := World.new(77)
		w.wave_enemy = packer
		w.boss_phases.assign(fritz)
		w.add_player(0, hero)
		w.add_player(1, hero)
		var b := w.spawn_boss(500 * FP, 280 * FP)
		for i in inputs.size():
			if i == 400:
				b.hp = 190
			if i == 900:
				b.hp = 95
			w.tick(inputs[i])
		sums.append(w.checksum())
	_check(sums[0] == sums[1], "Bosskampf läuft bei gleichen Eingaben identisch ab")


# --- Level ------------------------------------------------------------------

func _level_world(l: LevelData) -> World:
	var w := _world_with_hero()
	w.wave_enemy = packer
	w.boss_phases.assign(fritz)
	w.load_level(l)
	return w


## Ein Level mit nur einem Abschnitt (Wellen auf Wunsch "nie").
func _one_section(kind: StringName, waves: Array) -> LevelData:
	var s := SectionData.new()
	s.title = "Test"
	s.kind = kind
	s.length = 640
	s.waves.assign(waves)
	var l := LevelData.new()
	l.sections.assign([s])
	return l


func _never_wave() -> WaveData:
	var wv := WaveData.new()
	wv.enemies.assign([packer])
	wv.delay = 999999
	return wv


func _kill_enemies(w: World) -> void:
	for f in w.fighters:
		if f.team != 0 and f.is_alive():
			f.hp = 0
			f.state = Fighter.State.DEAD


## Läuft nach rechts und räumt Gegner ab, bis das Ereignis kommt.
func _run_until_event(w: World, type: String, max_ticks: int, kill: bool = true) -> bool:
	for i in max_ticks:
		if kill:
			_kill_enemies(w)
		w.tick([InputBits.RIGHT, 0, 0, 0])
		for e in w.events:
			if e.type == type:
				return true
	return false


func test_level_loads_sections() -> void:
	var w := _level_world(level)
	_check(level.sections.size() == 5, "Verteilzentrum hat fünf Abschnitte")
	_check(w.level_w == level.total_length() * FP, "Levelbreite = Summe der Abschnitte")
	_check(w.section_index == 0 and w.level_phase == World.LevelPhase.ADVANCE, "Start im ersten Abschnitt")
	_check(level.sections[4].waves[0].boss, "Letzter Abschnitt ist der Bosskampf")


func test_level_camera_locks_in_arena() -> void:
	var w := _level_world(level)
	var started := _run_until_event(w, "fight_start", 900, false)
	_check(started, "Kampf beginnt, wenn die Kamera die Arena erreicht")
	_check(w.camera_x == w.arena_x(), "Kamera steht in der Arena")
	_run(w, 200, InputBits.RIGHT)
	_check(w.camera_x == w.arena_x(), "Kamera bleibt während des Kampfs stehen")
	_check(w.players[0].x <= w.camera_x + World.VIEW_W, "Spieler bleibt im Bild")
	_check(w.enemy_count() > 0, "Erste Welle ist da")


func test_level_section_clear_advances() -> void:
	var w := _level_world(level)
	var cleared := _run_until_event(w, "section_clear", 1500)
	_check(cleared, "Abschnitt gilt nach allen Wellen als geschafft")
	_check(w.section_wave == level.sections[0].waves.size(), "Alle Wellen des Abschnitts kamen")
	var entered := _run_until_event(w, "section_enter", 200)
	_check(entered and w.section_index == 1, "Danach geht es in die Förderband-Halle")
	_run(w, 300, InputBits.RIGHT)
	_check(w.camera_x > w.section_start(1) - World.VIEW_W, "Kamera fährt weiter")


func test_level_camera_never_scrolls_back() -> void:
	var w := _level_world(level)
	_run(w, 120, InputBits.RIGHT)
	var cam := w.camera_x
	_run(w, 120, InputBits.LEFT)
	_check(w.camera_x >= cam, "Kamera fährt nicht zurück")


func _conveyor_world() -> World:
	var w := _level_world(level)
	w.section_index = 1
	w.camera_x = w.arena_x()
	w.players[0].x = w.camera_x + 320 * FP
	w.players[0].y = 280 * FP
	return w


func test_conveyor_carries_standing_fighter() -> void:
	var w := _conveyor_world()
	var p := w.players[0]
	var x0 := p.x
	_run(w, 30)
	_check(p.x == x0 + 30 * World.fp(level.sections[1].conveyor_speed), "Band trägt den Helden mit (%d)" % ((p.x - x0) / FP))
	p.y = 240 * FP
	var x1 := p.x
	_run(w, 30)
	_check(p.x == x1, "Neben dem Band steht man still")


func test_conveyor_ships_downed_enemy() -> void:
	var w := _conveyor_world()
	var p := w.players[0]
	var e := _dummy(w, w.camera_x + 60 * FP, 280 * FP)
	e.take_hit(p, hero.throw_attack, -1)
	var shipped := false
	for i in 200:
		w.tick([0, 0, 0, 0])
		for ev in w.events:
			if ev.type == "shipped" and ev.fighter == e.id:
				shipped = true
		if shipped:
			break
	_check(shipped, "Liegender Gegner am Bildrand wird versandt")
	_check(e.hp == 0 and e.state == Fighter.State.DEAD, "Versandt zählt als K.o.")


func test_conveyor_reports_band_throw() -> void:
	var w := _conveyor_world()
	var p := w.players[0]
	var e := _dummy(w, w.camera_x + 400 * FP, 280 * FP)
	e.take_hit(p, hero.throw_attack, 1)
	e.thrown_attack = hero.throw_attack
	e.thrown_by = p
	e.thrown_target_team = 1
	var by := -1
	for i in 120:
		w.tick([0, 0, 0, 0])
		for ev in w.events:
			if ev.type == "band_throw":
				by = ev.by
	_check(by == p.id, "Wurf aufs Band wird dem Werfer gutgeschrieben")


func _arm_level(interval: int) -> LevelData:
	var l := _one_section(&"sorting", [_never_wave()])
	l.sections[0].arms = 1
	l.sections[0].arm_interval = interval
	l.sections[0].arm_attack = level.sections[2].arm_attack
	return l


func test_sorting_arm_grabs_player() -> void:
	var w := _level_world(_arm_level(200))
	var p := w.players[0]
	var aimed := false
	var hit := false
	for i in 400:
		w.tick([0, 0, 0, 0])
		if not w.arms.is_empty() and w.arms[0].phase == GrabArm.Phase.AIM:
			aimed = true
		for e in w.events:
			if e.type == "arm" and e.fighter == p.id:
				hit = true
		if hit:
			break
	_check(aimed, "Greifarm zielt auf den Helden")
	_check(hit and p.hp < p.data.max_hp, "Wer stehen bleibt, wird gepackt")


func test_sorting_arm_grabs_enemies_too() -> void:
	var w := _level_world(_arm_level(60))
	var p := w.players[0]
	_run(w, 5)
	var e := _dummy(w, w.camera_x + 420 * FP, 300 * FP)
	var enemy_hit := false
	for i in 1500:
		w.tick([0, 0, 0, 0])
		p.hp = p.data.max_hp
		for ev in w.events:
			if ev.type == "arm" and ev.fighter == e.id:
				enemy_hit = true
		if enemy_hit:
			break
	_check(enemy_hit, "Greifarm erwischt auch Gegner")


func test_elevator_enemies_drop_in() -> void:
	var wv := WaveData.new()
	wv.enemies.assign([packer, packer, packer])
	wv.drop_in = true
	wv.delay = 1
	var w := _level_world(_one_section(&"elevator", [wv, _never_wave()]))
	var spawned_high := false
	for i in 20:
		w.tick([0, 0, 0, 0])
		for f in w.fighters:
			if f.team == 1 and f.h > 150 * FP:
				spawned_high = true
	_check(spawned_high, "Gegner kommen von oben")
	var on_screen := true
	for f in w.fighters:
		if f.team == 1 and (f.x < w.camera_x or f.x > w.camera_x + World.VIEW_W):
			on_screen = false
	_check(on_screen, "Und zwar mitten ins Bild")
	_run(w, 80)
	var landed := true
	for f in w.fighters:
		if f.team == 1 and f.h != 0:
			landed = false
	_check(landed, "Nach dem Sprung stehen alle am Boden")


func test_boss_section_completes_level() -> void:
	var wv := WaveData.new()
	wv.boss = true
	wv.delay = 1
	var w := _level_world(_one_section(&"yard", [wv]))
	_run(w, 5)
	_check(w.boss != null, "Boss erscheint im Verladehof")
	var done := _run_until_event(w, "level_complete", 200)
	_check(done and w.level_complete, "Nach dem Boss ist das Level geschafft")
	_check(w.boss_defeated, "Boss zählt als besiegt")


func test_full_level_is_deterministic() -> void:
	var inputs := _scripted_inputs(3000)
	var sums: Array = []
	var sections: Array = []
	for run in 2:
		var w := _level_world(level)
		w.add_player(1, hero)
		for i in inputs.size():
			var bits: Array = inputs[i]
			# Immer wieder nach rechts, damit das Level vorankommt
			if (i / 60) % 3 != 0:
				bits = [bits[0] | InputBits.RIGHT, bits[1] | InputBits.RIGHT, 0, 0]
			if i % 40 == 0:
				_kill_enemies(w)
			w.tick(bits)
		sums.append(w.checksum())
		sections.append(w.section_index)
	_check(sums[0] == sums[1], "Gleiche Eingaben, gleiches Level-Ergebnis")
	_check(sections[0] >= 1, "Skript kommt über den ersten Abschnitt hinaus (%d)" % sections[0])


# --- Fortschritt --------------------------------------------------------------

func _jab_until_dead(w: World, p: Fighter, e: Fighter, max_ticks: int = 600) -> void:
	for i in max_ticks:
		if not e.is_alive():
			break
		w.tick([InputBits.ATTACK if i % 8 == 0 else 0, 0, 0, 0])


func test_ko_is_credited_with_tips() -> void:
	var w := _world_with_hero()
	var p := w.players[0]
	var e := _dummy(w, p.x + 36 * FP, p.y)
	e.hp = 3
	var ko := false
	for i in 60:
		w.tick([InputBits.ATTACK if i == 0 else 0, 0, 0, 0])
		for ev in w.events:
			if ev.type == "ko" and ev.slot == 0:
				ko = true
	_check(ko and w.stats[0].kos == 1, "K.o. zählt für Spieler 1")
	_check(w.stats[0].tips == World.TIP_PER_KO, "K.o. gibt Trinkgeld")


func test_combo_builds_style() -> void:
	var w := _world_with_hero()
	var p := w.players[0]
	var e := _dummy(w, p.x + 36 * FP, p.y)
	e.hp = 999
	for i in 60:
		w.tick([InputBits.ATTACK if i % 6 == 0 else 0, 0, 0, 0])
	_check(w.stats[0].max_combo >= 3, "Längste Combo wird gemerkt (%d)" % w.stats[0].max_combo)
	_check(w.stats[0].style >= 1 + 2 + 3, "Längere Combos geben mehr Stilpunkte (%d)" % w.stats[0].style)


func test_parry_is_counted() -> void:
	var w := _world_with_hero()
	var p := w.players[0]
	var e := _dummy(w, p.x + 40 * FP, p.y)
	e.facing = -1
	e.start_attack(packer.combo_start)
	var parried := false
	for i in 40:
		var bits := 0
		if e.attack_frame == e.attack.first_active_frame() - 2 and not parried:
			bits = InputBits.DODGE
		w.tick([bits, 0, 0, 0])
		for ev in w.events:
			if ev.type == "parry":
				parried = true
		if e.attack == null:
			break
	_check(parried and w.stats[0].parries == 1, "Parade wird gezählt")


func test_band_throw_counts_for_thrower() -> void:
	var w := _conveyor_world()
	var p := w.players[0]
	var e := _dummy(w, w.camera_x + 400 * FP, 280 * FP)
	e.take_hit(p, hero.throw_attack, 1)
	e.thrown_attack = hero.throw_attack
	e.thrown_by = p
	_run(w, 120)
	_check(w.stats[0].band_throws == 1, "Bandwurf zählt für den Werfer")


func test_shipped_enemy_credits_last_hitter() -> void:
	var w := _conveyor_world()
	var p := w.players[0]
	var e := _dummy(w, w.camera_x + 60 * FP, 280 * FP)
	w.register_hit(p, e, hero.throw_attack)
	e.take_hit(p, hero.throw_attack, -1)
	_run(w, 200)
	_check(w.stats[0].shipped == 1 and w.stats[0].kos == 1, "Versand zählt als K.o. für den letzten Treffer")


func test_order_combo_completes() -> void:
	var w := _level_world(level)
	var p := w.players[0]
	var e := _dummy(w, p.x + 36 * FP, p.y)
	var idx := -1
	for i in level.orders.size():
		if level.orders[i].kind == "combo":
			idx = i
	p.combo_hits = level.orders[idx].target - 1
	p.combo_timer = Fighter.COMBO_TIMEOUT
	var tips0 := w.stats[0].tips
	var done := false
	for i in 30:
		w.tick([InputBits.ATTACK if i == 0 else 0, 0, 0, 0])
		for ev in w.events:
			if ev.type == "order_done" and ev.index == idx:
				done = true
	_check(done and w.orders_done[idx], "Combo-Auftrag erledigt")
	_check(w.stats[0].tips == tips0 + level.orders[idx].tips, "Auftrag gibt Extra-Trinkgeld")


func test_order_band_throws_completes() -> void:
	var w := _conveyor_world()
	w.orders_done.assign([false, false, false])
	w.level = level
	var idx := 2
	_check(level.orders[idx].kind == "band_throws", "Dritter Auftrag: Bandwürfe")
	w.stats[0].band_throws = level.orders[idx].target - 1
	var p := w.players[0]
	var e := _dummy(w, w.camera_x + 400 * FP, 280 * FP)
	e.take_hit(p, hero.throw_attack, 1)
	e.thrown_attack = hero.throw_attack
	e.thrown_by = p
	_run(w, 120)
	_check(w.orders_done[idx], "Fünfter Bandwurf erledigt den Auftrag")


func test_order_no_damage_section() -> void:
	var w := _level_world(level)
	_check(_run_until_event(w, "section_clear", 1500), "Abschnitt geschafft")
	_check(w.orders_done[0], "Ohne Schaden: Auftrag erledigt")
	var w2 := _level_world(level)
	w2.players[0].take_hit(w2.players[0], packer.combo_start, 1)
	_run_until_event(w2, "section_clear", 1500)
	_check(not w2.orders_done[0], "Mit Schaden: kein Auftrag")


func test_fragile_modifier_one_hit() -> void:
	var w := World.new(42)
	w.modifier_fragile = true
	w.boss_phases.assign(fritz)
	w.add_player(0, hero)
	var p := w.players[0]
	var e := _dummy(w, p.x + 36 * FP, p.y)
	_run(w, 20, InputBits.ATTACK)
	_check(e.hp == 0, "Zerbrechliche Ware: ein Treffer reicht")
	p.take_hit(e, packer.combo_start, 1)
	_check(p.hp == 0, "Gilt auch für den Helden")
	var b := w.spawn_boss(p.x + 200 * FP, p.y)
	b.take_hit(p, hero.combo_start, 1)
	_check(b.hp == b.data.max_hp - hero.combo_start.damage * 3, "Boss nimmt dreifachen Schaden")


func test_super_segments_store_two_supers() -> void:
	var d: FighterData = hero.duplicate()
	d.super_segments = 2
	var w := World.new(42)
	w.add_player(0, d)
	var p := w.players[0]
	p.add_meter(500)
	_check(p.super_meter == 2 * Fighter.SUPER_MAX, "Zwei Segmente fassen zwei Supers")
	w.tick([InputBits.SPECIAL | InputBits.JUMP, 0, 0, 0])
	_check(p.super_meter == Fighter.SUPER_MAX, "Ein Super kostet ein Segment")
	var w1 := _world_with_hero()
	w1.players[0].add_meter(500)
	_check(w1.players[0].super_meter == Fighter.SUPER_MAX, "Ohne Level-up nur ein Segment")


func test_special_up_needs_unlock() -> void:
	var w := _world_with_hero()
	var p := w.players[0]
	p.energy = 100
	w.tick([InputBits.SPECIAL | InputBits.UP, 0, 0, 0])
	_check(p.attack == hero.special, "Ohne Freischaltung: normaler Spezial")
	var prog := Progress.new()
	prog.hero_xp[Progress.hero_key(hero)] = Progress.LEVEL_XP[2]
	var w2 := World.new(42)
	w2.add_player(0, prog.build_hero(hero))
	var p2 := w2.players[0]
	p2.energy = 100
	w2.tick([InputBits.SPECIAL | InputBits.UP, 0, 0, 0])
	_check(p2.attack != null and p2.attack.id == &"hero_special_up", "Stufe 3: Spezial + oben = Paketschleuder")


func test_progress_levels_from_xp() -> void:
	_check(Progress.level_for_xp(0) == 1, "Start auf Stufe 1")
	_check(Progress.level_for_xp(Progress.LEVEL_XP[1]) == 2, "Stufe 2 ab %d" % Progress.LEVEL_XP[1])
	_check(Progress.level_for_xp(99999) == 4, "Höchststufe im Slice ist 4")
	_check(Progress.xp_to_next(Progress.LEVEL_XP[1] - 10) == 10, "Rest bis zur nächsten Stufe")


func test_progress_builds_levelled_hero() -> void:
	var prog := Progress.new()
	var base := prog.build_hero(hero)
	_check(base.max_hp == hero.max_hp and base.special_up == null and base.super_segments == 1, "Stufe 1 = Grundwerte")
	prog.hero_xp[Progress.hero_key(hero)] = Progress.LEVEL_XP[3]
	var top := prog.build_hero(hero)
	_check(top.max_hp == hero.max_hp + 20, "Stufe 2: mehr Lebensenergie")
	_check(top.special_up != null, "Stufe 3: zweiter Spezial")
	_check(top.super_segments == 2, "Stufe 4: zweites Super-Segment")
	_check(hero.max_hp == 100 and hero.special_up == null, "Basisdaten bleiben unverändert")


func test_progress_award_and_save_roundtrip() -> void:
	var w := _level_world(level)
	w.stats[0].kos = 40
	w.stats[0].tips = 30
	w.orders_done[0] = true
	var prog := Progress.new()
	var res := prog.award(w, [hero, null, null, null])
	var expect := 40 * 10 + Progress.ORDER_XP
	_check(res.size() == 1 and res[0].xp == expect, "Erfahrung aus K.o.s und Auftrag (%d)" % res[0].xp)
	_check(res[0].level == 2 and res[0].unlocked.size() == 1, "Stufenaufstieg wird gemeldet")
	_check(prog.tips == 30, "Trinkgeld landet in der Kasse")
	var path := "user://test_progress.cfg"
	prog.tips += 100
	_check(prog.buy_costume(hero, &"rallye"), "Kostüm gekauft")
	_check(prog.save(path) == OK, "Speichern klappt")
	var loaded := Progress.load_from(path)
	_check(loaded.xp_of(hero) == expect and loaded.tips == prog.tips, "Laden liefert denselben Stand")
	_check(loaded.owns_costume(hero, &"rallye"), "Kostüme bleiben gekauft")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func test_progress_costumes_and_modifier() -> void:
	var prog := Progress.new()
	prog.tips = 100
	_check(not prog.buy_costume(hero, &"nachtschicht"), "Zu teuer: kein Kauf")
	_check(prog.buy_costume(hero, &"rallye") and prog.tips == 40, "Kostüm kaufen kostet Trinkgeld")
	_check(not prog.buy_costume(hero, &"rallye"), "Doppelt kaufen geht nicht")
	_check(prog.select_costume(hero, &"rallye"), "Gekauftes Kostüm wählbar")
	_check(prog.build_hero(hero).costume_color == hero.costumes[0].color, "Kostüm ändert die Farbe")
	_check(not prog.select_costume(hero, &"nachtschicht"), "Fremdes Kostüm nicht wählbar")
	_check(not prog.set_modifier(&"fragile", true), "Modifikator erst kaufen")
	prog.tips = 200
	_check(prog.buy_modifier(&"fragile") and prog.set_modifier(&"fragile", true), "Modifikator kaufen und einschalten")


# --- Menüs und Sprachen -------------------------------------------------------

func test_progress_costume_per_slot() -> void:
	var prog := Progress.new()
	prog.tips = 500
	prog.buy_costume(hero, &"rallye")
	prog.buy_costume(hero, &"nachtschicht")
	prog.select_costume(hero, &"rallye")
	_check(prog.build_hero(hero).costume_color == hero.costumes[0].color, "Standard: gewähltes Kostüm")
	_check(prog.build_hero(hero, &"nachtschicht").costume_color == hero.costumes[1].color, "Slot kann ein anderes tragen")
	_check(prog.build_hero(hero, &"").costume_color.a == 0.0, "Oder gar keins")
	var poor := Progress.new()
	_check(poor.build_hero(hero, &"rallye").costume_color.a == 0.0, "Nicht gekauft: kein Kostüm")


## Jeder Text, den das Spiel übersetzt, braucht eine englische Fassung.
func test_english_texts_complete() -> void:
	var keys := []
	var re := RegEx.new()
	re.compile("tr\\(\"((?:[^\"\\\\]|\\\\.)*)\"\\)")
	for file in DirAccess.get_files_at("res://src/game"):
		if not file.ends_with(".gd"):
			continue
		var text := FileAccess.get_file_as_string("res://src/game/" + file)
		for m in re.search_all(text):
			keys.append(m.get_string(1))
	_check(keys.size() > 40, "Texte gefunden (%d)" % keys.size())
	for d in [hero, hilde, bruno, dex]:
		keys.append(d.display_name)
		if d.tagline != "":
			keys.append(d.tagline)
		for c in d.costumes:
			keys.append(c.display_name)
		for lu in d.level_ups:
			keys.append(lu.text)
	for sec in level.sections:
		keys.append(sec.title)
	for o in level.orders:
		keys.append(o.text)
	for id in Progress.MODIFIERS:
		keys.append(Progress.MODIFIERS[id].name)
		keys.append(Progress.MODIFIERS[id].text)
	var missing := I18n.missing(keys)
	_check(missing.is_empty(), "Englisch vollständig, es fehlen: %s" % str(missing))


func test_language_switch() -> void:
	I18n.setup("en")
	_check(TranslationServer.translate("Spielen") == "Play", "Englisch: Play")
	I18n.setup("de")
	_check(TranslationServer.translate("Spielen") == "Spielen", "Deutsch: Spielen")


func test_menu_flow() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_check(main.world != null, "Hauptszene startet")
	if main.world == null:
		return
	_check(main.screen == main.Screen.TITLE, "Start auf dem Titel")
	_check(main.world.player_count() == 0, "Titel ohne Spieler")
	main._on_menu("play")
	_check(main.screen == main.Screen.LOBBY, "Spielen führt zur Heldenauswahl")
	main.router.slot_device[0] = InputRouter.KEYBOARD
	main.menus.lobby_slots[0] = {"hero": 1, "costume": 0, "ready": true, "prev": 0}
	main._start_game()
	_check(main.screen == main.Screen.CUTSCENE and main.cutscene.is_playing(), "Erst die Zwischenszene im Haus Abendrot")
	var t0: int = main.world.tick_count
	main._physics_process(1.0 / 60.0)
	_check(main.world.tick_count == t0, "Während der Szene steht das Spiel")
	main.cutscene.advance()  # erste Zeile fertig schreiben
	main.cutscene.advance()  # nächste Zeile
	_check(main.cutscene.index == 1, "Angriff blättert weiter")
	main.cutscene.skip()
	_check(main.screen == main.Screen.PLAYING and main.world.players[0] != null, "Spiel startet mit Spieler 1")
	_check(main.world.players[0] != null and main.world.players[0].data.display_name == "Bruno", "Mit dem gewählten Helden")
	main._pause(true)
	_check(main.screen == main.Screen.PAUSED, "Pause")
	var t: int = main.world.tick_count
	main._physics_process(1.0 / 60.0)
	_check(main.world.tick_count == t, "In der Pause steht die Simulation")
	main._on_menu("resume")
	main._physics_process(1.0 / 60.0)
	_check(main.screen == main.Screen.PLAYING and main.world.tick_count == t + 1, "Weiter")
	var hero: Fighter = main.world.players[0]
	main.effects._bubbles.clear()
	main._hero_bark_on_event({"type": "super", "fighter": hero.id})
	_check(main.effects._bubbles.size() == 1 and main.effects._bubbles[0].fighter == hero, "Held kommentiert seinen Super")
	_check(main.effects._bubbles[0].text == tr(Story.hero_line(hero.data.voice, &"super", main.world.tick_count / 5 + hero.id)), "mit passendem Spruch")
	var first_text: String = main.effects._bubbles[0].text
	main._hero_bark_on_event({"type": "section_clear"})
	_check(main.effects._bubbles.size() == 1 and main.effects._bubbles[0].text == first_text, "gleich danach kein zweiter Spruch")
	main.effects._bubbles.clear()
	main.progress.hero_barks = false
	main._hero_bark_on_event({"type": "super", "fighter": hero.id})
	_check(main.effects._bubbles.is_empty(), "Heldensprüche abschaltbar")
	main.progress.hero_barks = true
	hero.hp = hero.max_hp / 5
	main._hero_bark_on_event({"type": "hit", "target": hero.id})
	_check(main.effects._bubbles.size() == 1, "wenig Leben: Held sagt etwas")
	main.effects._bubbles.clear()
	main._hero_bark_on_event({"type": "hit", "target": hero.id})
	_check(main.effects._bubbles.is_empty(), "aber nur einmal")
	hero.hp = hero.max_hp
	main.world.players[0].lives = 1
	_knock_out(main.world, main.world.players[0])
	main._physics_process(1.0 / 60.0)
	_check(main.screen == main.Screen.GAME_OVER, "Ohne Leben: Game over")
	_check(main.audio.current_music == &"", "Musik verstummt")
	main._on_menu("continue")
	_check(main.screen == main.Screen.PLAYING and main.world.players[0].lives == World.START_LIVES, "Weitermachen")
	main._physics_process(1.0 / 60.0)
	_check(main.audio.current_music == &"level", "Im Level läuft die Level-Musik")
	main._play_cutscene(Story.OUTRO, main._finish_level)
	_check(main.screen == main.Screen.CUTSCENE and main.cutscene.lines == Story.OUTRO, "Nach dem Boss: Abschluss-Szene")
	for i in Story.OUTRO.size() * 2:
		main.cutscene.advance()
	_check(main.screen == main.Screen.RESULTS, "danach die Ergebnisse")
	main._on_menu("to_title")
	_check(main.screen == main.Screen.TITLE and main.world.player_count() == 0, "Zurück zum Titel")
	main._physics_process(1.0 / 60.0)
	_check(main.audio.current_music == &"menu", "Auf dem Titel die Menü-Musik")
	main.queue_free()
	I18n.setup("de")


func test_story_texts_translated() -> void:
	for scene in [Story.INTRO, Story.OUTRO]:
		for line in scene:
			_check(Story.NAMES.has(line.who), "Sprecher %s bekannt" % line.who)
			_check(I18n.EN.has(line.text), "englisch: %s" % line.text.left(30))
	for k in Story.FRITZ_LINES:
		for t in Story.FRITZ_LINES[k]:
			_check(I18n.EN.has(t), "Fritz englisch: %s" % t.left(30))
	_check(Story.fritz_line(&"hit", 7) != "" and Story.fritz_line(&"gibtsnicht", 0) == "", "Sprüche auswählbar")
	var occasions: Array = Story.HERO_LINES[&"hilde"].keys()
	for voice in Story.HERO_LINES:
		_check(voice in GameAudio.SPEAKERS, "Stimme %s gibt es" % voice)
		for occ in occasions:
			_check(not Story.HERO_LINES[voice].get(occ, []).is_empty(), "%s hat einen Spruch für %s" % [voice, occ])
		for occ in Story.HERO_LINES[voice]:
			for line in Story.HERO_LINES[voice][occ]:
				_check(I18n.EN.has(line), "Heldenspruch englisch: %s" % line.left(30))
	_check(Story.hero_line(&"dex", &"ko", 3) != "" and Story.hero_line(&"dex", &"gibtsnicht", 0) == "", "Heldensprüche auswählbar")


# --- Die drei Helden ------------------------------------------------------------

func _hero_world(d: FighterData) -> World:
	var w := World.new(42)
	w.add_player(0, d)
	return w


func test_heroes_are_complete() -> void:
	for d in [hilde, bruno, dex]:
		var n: String = d.display_name
		_check(d.combo_start != null and d.air_attack != null and d.special != null and d.super_attack != null,
				"%s hat Combo, Luftangriff, Spezial und Super" % n)
		_check(d.can_dodge and d.can_grab and d.can_coop and d.throw_attack != null, "%s kann ausweichen, greifen, Koop" % n)
		_check(d.level_ups.size() == 3 and d.costumes.size() == 4, "%s hat 3 Stufen und 4 Kostüme" % n)
		var up_found := false
		for lu in d.level_ups:
			if lu.special_up != null:
				up_found = true
		_check(up_found, "%s schaltet einen zweiten Spezial frei" % n)
		var length := 0
		var a: AttackData = d.combo_start
		while a != null and length < 10:
			length += 1
			a = a.next
		_check(length >= 3, "%s: Combo mit mindestens 3 Schlägen (%d)" % [n, length])


func test_heroes_play_differently() -> void:
	_check(hilde.walk_speed_x > dex.walk_speed_x and dex.walk_speed_x > bruno.walk_speed_x, "Hilde schnell, Bruno langsam")
	_check(bruno.max_hp > dex.max_hp and dex.max_hp > hilde.max_hp, "Bruno hält am meisten aus")
	_check(bruno.body_height > dex.body_height and dex.body_height > hilde.body_height, "Bruno ist der Größte")
	_check(hilde.parry_counter != null and bruno.parry_counter == null, "Nur Hilde kontert nach der Parade")
	_check(bruno.grab_reach > 0 and bruno.attack_armor > 0, "Bruno greift weiter und hat Rüstung")


func test_hilde_counters_after_parry() -> void:
	var w := _hero_world(hilde)
	var p := w.players[0]
	var e := _dummy(w, p.x + 40 * FP, p.y)
	e.facing = -1
	e.start_attack(packer.combo_start)
	var hp0 := e.hp
	var parried := false
	for i in 80:
		var bits := 0
		if not parried and e.attack != null and e.attack_frame == e.attack.first_active_frame() - 2:
			bits = InputBits.DODGE
		w.tick([bits, 0, 0, 0])
		for ev in w.events:
			if ev.type == "parry":
				parried = true
	_check(parried, "Hilde pariert")
	_check(e.hp <= hp0 - hilde.parry_counter.damage, "Stricknadel-Konter trifft automatisch")


func test_hilde_scooter_ram_travels() -> void:
	var w := _hero_world(hilde)
	var p := w.players[0]
	p.energy = 100
	var x0 := p.x
	var e := _dummy(w, p.x + 120 * FP, p.y)
	w.tick([InputBits.SPECIAL, 0, 0, 0])
	_run(w, 40)
	_check(p.x - x0 > 100 * FP, "Elektromobil fährt ein gutes Stück (%d px)" % ((p.x - x0) / FP))
	_check(e.hp < e.data.max_hp and e.state in [Fighter.State.LAUNCHED, Fighter.State.KNOCKDOWN], "und fährt Gegner um")


func test_bruno_grabs_from_distance() -> void:
	var w := _hero_world(bruno)
	var p := w.players[0]
	var gap := 20
	var e := _dummy(w, p.x + ((bruno.body_width + packer.body_width) / 2 + gap) * FP, p.y)
	w.tick([InputBits.RIGHT, 0, 0, 0])
	_check(p.state == Fighter.State.GRAB and p.grab_target == e, "Bruno packt aus %d px Abstand" % gap)
	var w2 := _hero_world(dex)
	var p2 := w2.players[0]
	_dummy(w2, p2.x + ((dex.body_width + packer.body_width) / 2 + gap) * FP, p2.y)
	w2.tick([InputBits.RIGHT, 0, 0, 0])
	_check(p2.state != Fighter.State.GRAB, "Dex muss näher ran")


func test_bruno_armor_during_attacks() -> void:
	var w := _hero_world(bruno)
	var p := w.players[0]
	var e := _dummy(w, p.x + 40 * FP, p.y)
	w.tick([InputBits.ATTACK, 0, 0, 0])
	_check(p.state == Fighter.State.ATTACK, "Bruno schlägt zu")
	var hp0 := p.hp
	p.take_hit(e, packer.combo_start, -1)
	_check(p.hp < hp0 and p.state == Fighter.State.ATTACK, "Leichter Treffer unterbricht Bruno nicht")
	var w2 := _hero_world(dex)
	var p2 := w2.players[0]
	w2.tick([InputBits.ATTACK, 0, 0, 0])
	p2.take_hit(e, packer.combo_start, -1)
	_check(p2.state == Fighter.State.HITSTUN, "Dex wird unterbrochen")


func test_bruno_aria_hits_whole_screen() -> void:
	var w := _hero_world(bruno)
	var p := w.players[0]
	var near := _dummy(w, p.x + 60 * FP, p.y)
	var far := _dummy(w, p.x + 400 * FP, World.FLOOR_MAX_Y)
	var behind := _dummy(w, p.x - 60 * FP, World.FLOOR_MIN_Y)
	p.add_meter(Fighter.SUPER_MAX)
	w.tick([InputBits.SPECIAL | InputBits.JUMP, 0, 0, 0])
	_run(w, 60)
	var all_hit := true
	for e in [near, far, behind]:
		if e.hp == e.data.max_hp:
			all_hit = false
	_check(all_hit, "Die Arie trifft alle im Bild")


func test_dex_frisbee_hits_and_credits() -> void:
	var prog := Progress.new()
	prog.hero_xp[Progress.hero_key(dex)] = Progress.LEVEL_XP[2]
	var w := _hero_world(prog.build_hero(dex))
	var p := w.players[0]
	p.energy = 100
	var e := _dummy(w, p.x + 250 * FP, p.y)
	e.hp = 5
	w.tick([InputBits.SPECIAL | InputBits.UP, 0, 0, 0])
	var flew := false
	for i in 80:
		w.tick([0, 0, 0, 0])
		if not w.projectiles.is_empty() and w.projectiles[0].team == 0:
			flew = true
	_check(flew, "Dex wirft ein Paket")
	_check(e.hp == 0 and w.stats[0].kos == 1, "Paket-Frisbee trifft und zählt als K.o.")


func test_zigzag_super_changes_depth() -> void:
	for d in [hilde, dex]:
		var w := _hero_world(d)
		var p := w.players[0]
		p.y = (World.FLOOR_MIN_Y + World.FLOOR_MAX_Y) / 2
		p.add_meter(Fighter.SUPER_MAX)
		w.tick([InputBits.SPECIAL | InputBits.JUMP, 0, 0, 0])
		var lo := p.y
		var hi := p.y
		for i in 40:
			w.tick([0, 0, 0, 0])
			lo = mini(lo, p.y)
			hi = maxi(hi, p.y)
		_check(hi - lo >= 20 * FP, "%s: Super fährt im Zickzack (%d px)" % [d.display_name, (hi - lo) / FP])


func test_heroes_level_deterministic() -> void:
	var inputs := _scripted_inputs(1500)
	var sums: Array = []
	for run in 2:
		var w := World.new(77)
		w.wave_enemy = packer
		w.boss_phases.assign(fritz)
		w.add_player(0, hilde)
		w.add_player(1, bruno)
		w.add_player(2, dex)
		w.load_level(level)
		for i in inputs.size():
			var b: Array = inputs[i]
			w.tick([b[0], b[1], (b[0] ^ b[1]) & 0x1FF, 0])
		sums.append(w.checksum())
	_check(sums[0] == sums[1], "Drei Helden, gleiche Eingaben, gleiches Ergebnis")


func _anim_of(sheet: SpriteSheetData, frame: int) -> StringName:
	for anim: StringName in sheet.anims:
		var a: Array = sheet.anims[anim]
		if frame >= int(a[0]) and frame < int(a[0]) + int(a[1]):
			return anim
	return &""


func test_hilde_sprite_sheet_is_complete() -> void:
	for h in [hilde, bruno, dex, packer, bot, drone, seller, fritz[0], fritz[1], fritz[2]]:
		_check_sprite_sheet(h)


func _check_sprite_sheet(h: FighterData) -> void:
	var sheet := h.sprite
	_check(sheet != null and sheet.texture != null, "%s hat ein Sprite-Sheet" % h.display_name)
	if sheet == null or sheet.texture == null:
		return
	var rows := sheet.texture.get_height() / sheet.frame_size.y
	var frames := rows * sheet.columns
	_check(sheet.texture.get_width() == sheet.columns * sheet.frame_size.x, "Sheet-Breite passt zu den Spalten")
	var required := [&"idle", &"walk", &"attack", &"hurt", &"launched", &"down", &"getup"]
	if h.can_dodge:  # Helden brauchen alles
		required += [&"jump", &"land", &"air", &"dodge", &"grab", &"taunt"]
	for anim in required:
		_check(sheet.has_anim(anim), "Animation %s vorhanden" % anim)
	for anim: StringName in sheet.anims:
		var a: Array = sheet.anims[anim]
		_check(int(a[0]) >= 0 and int(a[1]) >= 1 and int(a[0]) + int(a[1]) <= frames, "%s liegt im Sheet" % anim)
	for id: StringName in sheet.attack_anims:
		_check(sheet.has_anim(sheet.attack_anims[id]), "Angriff %s hat eine Animation" % id)
	_check(sheet.swap_colors.size() == 3, "drei Kostümfarben für den Paletten-Tausch")
	# Pixel-Regel aus dem Design-Dokument: höchstens 24 Farben pro Figur.
	var img := sheet.texture.get_image()
	var colors := {}
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.0:
				colors[c.to_html(false)] = true
	_check(colors.size() <= 24, "höchstens 24 Farben (%d)" % colors.size())
	for c in sheet.swap_colors:
		_check(colors.has(c.to_html(false)), "Kostümfarbe %s kommt im Sheet vor" % c.to_html(false))


func test_hilde_sprite_follows_state() -> void:
	var sheet := hilde.sprite
	var w := _hero_world(hilde)
	var p := w.players[0]
	_check(_anim_of(sheet, sheet.frame_for(p)) == &"idle", "steht: Stehen")
	_run(w, 2, InputBits.RIGHT)
	_check(_anim_of(sheet, sheet.frame_for(p)) == &"walk", "läuft: Gehen")
	_run(w, 20)
	w.tick([InputBits.ATTACK, 0, 0, 0])
	var phases := []
	for i in 12:
		if p.state == Fighter.State.ATTACK:
			var fr := sheet.frame_for(p)
			_check(_anim_of(sheet, fr) == &"attack", "Handtasche nutzt die Angriffs-Animation")
			if phases.is_empty() or phases[-1] != fr:
				phases.append(fr)
		w.tick([0, 0, 0, 0])
	_check(phases.size() == 5, "Ausholen, Schwung, Treffer, Nachschwung, Erholung (%d Bilder)" % phases.size())
	_run(w, 30)
	p.energy = 100
	w.tick([InputBits.SPECIAL, 0, 0, 0])
	_run(w, 3)
	_check(_anim_of(sheet, sheet.frame_for(p)) == &"scooter", "Spezial: Elektromobil")
	_run(w, 60)
	p.state = Fighter.State.LAUNCHED
	p.vh = 100
	_check(_anim_of(sheet, sheet.frame_for(p)) == &"launched", "fliegt")
	p.state = Fighter.State.KNOCKDOWN
	_check(_anim_of(sheet, sheet.frame_for(p)) == &"down", "liegt")
	# Sprung: Absprung, Scheitel, Fall
	p.state = Fighter.State.JUMP
	var jump_frames := []
	for vh in [1500, 100, -100, -1500]:
		p.vh = vh
		jump_frames.append(sheet.frame_for(p))
	var jf: Array = sheet.anims[&"jump"]
	_check(jump_frames == [int(jf[0]), int(jf[0]) + 1, int(jf[0]) + 1, int(jf[0]) + 2], "Sprung in drei Bildern (%s)" % [jump_frames])
	# Ausweichen: Eintauchen, Ausweichen, Aufrichten
	p.state = Fighter.State.DODGE
	var dodge_frames := {}
	for age in hilde.dodge_frames:
		p.state_age = age
		dodge_frames[sheet.frame_for(p)] = true
	_check(dodge_frames.size() == 3, "Ausweichen in drei Bildern")


func test_attack_phase_mapping() -> void:
	var atk := AttackData.new()
	atk.total_frames = 20
	var hb := HitboxData.new()
	hb.frame_start = 6
	hb.frame_end = 8
	atk.hitboxes = [hb]
	var five := []
	var three := []
	for fr in 20:
		five.append(SpriteSheetData.attack_phase(atk, fr, 5))
		three.append(SpriteSheetData.attack_phase(atk, fr, 3))
	_check(five == [0, 0, 0, 0, 1, 1, 2, 2, 2, 3, 3, 3, 3, 3, 4, 4, 4, 4, 4, 4], "fünf Bilder verteilt (%s)" % [five])
	_check(three == [0, 0, 0, 0, 0, 0, 1, 1, 1, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2], "drei Bilder wie bisher")


func test_hilde_view_uses_sprite() -> void:
	var w := _hero_world(hilde)
	var p := w.players[0]
	var view := FighterView.new()
	view.fighter = p
	view.sync()
	_check(view.sprite != null and view.sprite.region_enabled, "Hilde wird als Sprite gezeigt")
	_check(view.sprite.region_rect == hilde.sprite.region(hilde.sprite.frame_for(p)), "mit dem passenden Bild")
	p.facing = -1
	view.sync()
	_check(view.sprite.flip_h, "schaut nach links")
	var bruno_view := FighterView.new()
	var w2 := _hero_world(bruno)
	bruno_view.fighter = w2.players[0]
	bruno_view.sync()
	_check(bruno_view.sprite != null and bruno_view.sprite.region_rect.size == Vector2(bruno.sprite.frame_size),
			"Bruno als Sprite mit eigener Bildgröße")
	var dex_view := FighterView.new()
	var w3 := _hero_world(dex)
	dex_view.fighter = w3.players[0]
	dex_view.sync()
	_check(dex_view.sprite != null, "Dex als Sprite")
	view.free()
	bruno_view.free()
	dex_view.free()


func test_fritz_view_switches_sheet_per_phase() -> void:
	var w := _boss_world()
	var b := _boss_dummy(w, w.players[0], 200, -1)
	var view := FighterView.new()
	view.fighter = b
	view.sync()
	_check(view.sprite != null and view.sprite.texture == fritz[0].sprite.texture, "Fritz zuerst auf dem Stapler")
	b.set_data(fritz[1])
	view.sync()
	_check(view.sprite.texture == fritz[1].sprite.texture, "Phase 2 zeigt das Regal-Sheet")
	_check(view.sprite.offset == -Vector2(fritz[1].sprite.origin), "mit dem Fußpunkt des neuen Sheets")
	b.state = Fighter.State.IDLE
	b.grounded_timer = 30
	var brk: Array = fritz[1].sprite.anims[&"break"]
	var fr := fritz[1].sprite.frame_for(b)
	_check(fr >= int(brk[0]) and fr < int(brk[0]) + int(brk[1]), "Kaffeepause zeigt die Tasse")
	b.set_data(fritz[2])
	view.sync()
	_check(view.sprite.texture == fritz[2].sprite.texture, "Phase 3 zu Fuß")
	view.free()


# --- Sound --------------------------------------------------------------------

func test_sounds_load() -> void:
	var audio := GameAudio.new()
	for n in GameAudio.SOUNDS:
		var st: AudioStream = audio.streams.get(n)
		_check(st != null, "Sound %s geladen" % n)
		if st != null:
			_check(st.get_length() > 0.01 and st.get_length() < 2.0, "%s ist ein kurzer Effekt" % n)
	for n in GameAudio.MUSIC:
		var m: AudioStreamWAV = audio.streams.get(StringName("music_" + n))
		_check(m != null and m.get_length() > 8.0, "Musik %s geladen" % n)
		if m != null:
			_check(m.loop_mode == AudioStreamWAV.LOOP_FORWARD and m.loop_end > m.loop_begin, "Musik %s läuft in Schleife" % n)
	audio.free()


## Lautheit (dB) des lautesten 100-ms-Fensters einer 16-Bit-Mono-WAV
## (Rohdatei, die importierte Fassung ist komprimiert).
func _loudness(sound: StringName) -> float:
	var bytes := FileAccess.get_file_as_bytes("res://assets/sounds/%s.wav" % sound)
	var n := (bytes.size() - 44) / 2
	var win := 2205
	var best := 0.0
	var i := 0
	while true:
		var sum := 0.0
		var count := 0
		for k in range(i, mini(n, i + win)):
			var v := bytes.decode_s16(44 + k * 2) / 32768.0
			sum += v * v
			count += 1
		best = maxf(best, sqrt(sum / maxi(count, 1)))
		i += win / 2
		if i + win > n:
			break
	return linear_to_db(best)


func test_voices_and_mix() -> void:
	var audio := GameAudio.new()
	for who in GameAudio.SPEAKERS:
		for i in GameAudio.SYLLABLES:
			var st: AudioStream = audio.streams.get(StringName("voice_%s_%d" % [who, i]))
			_check(st != null and st.get_length() > 0.03 and st.get_length() < 0.3, "Silbe %s %d" % [who, i])
	for d in [hilde, bruno, dex]:
		_check(d.voice in GameAudio.SPEAKERS, "%s hat eine Stimme" % d.display_name)
	for d in fritz:
		_check(d.voice == &"fritz", "Fritz spricht mit Fritz' Stimme")
	# Abmischung: Treffer vorne, Schwung und Menü-Klicks leise.
	var loud := {}
	for n in [&"hit_heavy", &"hit_light", &"whoosh", &"jump", &"land", &"blip", &"ko", &"coin"]:
		loud[n] = _loudness(n)
	_check(loud[&"hit_heavy"] > loud[&"whoosh"] + 6.0, "schwerer Treffer deutlich lauter als Schwung (%s)" % loud)
	_check(loud[&"hit_light"] > loud[&"jump"] + 5.0, "leichter Treffer lauter als Sprung")
	_check(loud[&"hit_light"] > loud[&"land"] + 5.0, "leichter Treffer lauter als Landung")
	_check(loud[&"ko"] > loud[&"blip"] + 6.0, "K.o. lauter als Menü-Klick")
	_check(loud[&"hit_heavy"] > loud[&"coin"], "Treffer lauter als Münze")
	audio.free()


func test_say_schedules_syllables() -> void:
	var audio := GameAudio.new()
	audio.say(&"hilde", "Kurz.")
	_check(&"voice_hilde" in audio.played and audio.speaking == &"hilde", "Hilde spricht")
	_check(audio._speech.size() == 2, "kurzer Satz: zwei Silben (%d)" % audio._speech.size())
	audio.say(&"bruno", "Uuh-uuh! (Bruno trommelt sich auf die Brust und hört gar nicht mehr auf damit.)")
	_check(audio.speaking == &"bruno" and audio._speech.size() == GameAudio.MAX_SYLLABLES, "langer Satz: höchstens %d Silben" % GameAudio.MAX_SYLLABLES)
	for syl in audio._speech:
		_check(String(syl.sound).begins_with("voice_bruno_"), "nur Brunos Silben")
	var ordered := true
	for i in range(1, audio._speech.size()):
		ordered = ordered and int(audio._speech[i].frame) > int(audio._speech[i - 1].frame)
	_check(ordered, "Silben nacheinander")
	audio.say(&"dex", "Wo ist mein Rad?")
	var rise: float = audio._speech[-1].pitch - audio._speech[-2].pitch
	_check(rise > 0.0, "Frage geht am Ende hoch")
	audio.say(&"niemand", "Hallo")
	_check(audio.speaking == &"dex", "unbekannte Stimme wird ignoriert")
	audio.stop_speech()
	_check(audio._speech.is_empty() and audio.speaking == &"", "Sprechen abbrechen")
	audio.free()


func test_audio_buses() -> void:
	GameAudio.setup_buses()
	GameAudio.setup_buses()  # zweimal: nichts doppelt
	var music := AudioServer.get_bus_index(GameAudio.MUSIC_BUS)
	var voice := AudioServer.get_bus_index(GameAudio.VOICE_BUS)
	_check(music >= 0 and voice >= 0 and AudioServer.get_bus_index(GameAudio.SFX_BUS) >= 0, "Kanäle Musik, Effekte, Stimmen")
	_check(AudioServer.get_bus_effect_count(music) == 1, "Musik: ein Effekt")
	var comp := AudioServer.get_bus_effect(music, 0) as AudioEffectCompressor
	_check(comp != null and comp.sidechain == GameAudio.SFX_BUS, "Musik weicht lauten Effekten aus")
	var master := AudioServer.get_bus_index(&"Master")
	_check(AudioServer.get_bus_effect(master, 0) is AudioEffectHardLimiter, "Limiter auf der Summe")
	var audio := GameAudio.new()
	audio.set_volumes(80, 100, 0)
	_check(AudioServer.is_bus_mute(voice), "Stimmen stumm schaltbar")
	audio.set_volumes(80, 100, 100)
	_check(not AudioServer.is_bus_mute(voice), "Stimmen wieder an")
	audio.free()


func test_event_sounds() -> void:
	_check(GameAudio.event_sound({"type": "hit", "strength": 3}) == &"hit_light", "leichter Treffer")
	_check(GameAudio.event_sound({"type": "hit", "strength": 8}) == &"hit_heavy", "schwerer Treffer")
	for type in ["parry", "super", "block", "ko", "buff", "reflect", "boss_intro", "boss_defeated",
			"section_clear", "order_done", "shipped", "drop_in", "band_throw", "team_throw", "high_five",
			"revive", "arm", "burst", "boss_phase", "reinforce"]:
		var snd := GameAudio.event_sound({"type": type})
		_check(snd in GameAudio.SOUNDS, "Ereignis %s hat einen Sound" % type)
	_check(GameAudio.event_sound({"type": "section_enter"}) == &"", "nicht jedes Ereignis macht Lärm")


func test_fighters_make_sounds() -> void:
	var w := _hero_world(hilde)
	var audio := GameAudio.new()
	audio.observe(w)
	w.tick([InputBits.JUMP, 0, 0, 0])
	audio.observe(w)
	_run_observed(w, audio, 60)
	w.tick([InputBits.ATTACK, 0, 0, 0])
	audio.observe(w)
	_dummy(w, w.players[0].x + 30 * FP, w.players[0].y)
	_run_observed(w, audio, 20)
	w.tick([InputBits.DODGE, 0, 0, 0])
	audio.observe(w)
	for snd in [&"jump", &"land", &"whoosh", &"dash"]:
		_check(snd in audio.played, "%s ist zu hören (%s)" % [snd, audio.played])
	var sum := w.checksum()
	var w2 := _hero_world(hilde)
	w2.tick([InputBits.JUMP, 0, 0, 0])
	_run(w2, 60)
	w2.tick([InputBits.ATTACK, 0, 0, 0])
	_dummy(w2, w2.players[0].x + 30 * FP, w2.players[0].y)
	_run(w2, 20)
	w2.tick([InputBits.DODGE, 0, 0, 0])
	_check(w2.checksum() == sum, "Sound ändert nichts an der Simulation")
	audio.free()


func _run_observed(w: World, audio: GameAudio, ticks: int) -> void:
	for i in ticks:
		w.tick([0, 0, 0, 0])
		audio.observe(w)


func test_volume_settings() -> void:
	_check(Progress.next_volume(100) == 80 and Progress.next_volume(20) == 0 and Progress.next_volume(0) == 100,
			"Lautstärke schaltet 100, 80, ... 0, 100")
	var p := Progress.new()
	p.music_volume = 40
	p.sfx_volume = 0
	var path := "user://test_volume.cfg"
	p.save(path)
	var q := Progress.load_from(path)
	_check(q.music_volume == 40 and q.sfx_volume == 0, "Lautstärken werden gespeichert")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func test_upgrade_tree() -> void:
	var p := Progress.new()
	p.tips = 1000
	_check(not p.buy_upgrade(&"spare_pudding"), "Stufe 2 erst nach Stufe 1")
	_check(p.buy_upgrade(&"stockings") and p.tips == 940, "Stützstrümpfe für 60")
	_check(p.buy_upgrade(&"spare_pudding") and p.buy_upgrade(&"second_wind"), "dann der ganze Zweig")
	_check(not p.buy_upgrade(&"stockings"), "nicht doppelt")
	p.tips = 10
	_check(not p.buy_upgrade(&"oiled_joints"), "zu wenig Trinkgeld")
	var path := "user://test_upgrades.cfg"
	p.save(path)
	var q := Progress.load_from(path)
	_check(q.has_upgrade(&"second_wind") and q.owned_upgrades.size() == 3, "Verbesserungen gespeichert")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_check(q.build_hero(hilde).max_hp == hilde.max_hp + 15 + _level_hp(q, hilde), "Stützstrümpfe: +15 Energie")
	for id in [&"oiled_joints", &"duct_tape", &"hearing_aid", &"piggy_bank", &"lost_found", &"regulars"]:
		q.owned_upgrades.append(id)
	var w := World.new(1)
	var pudding: ItemData = load("res://data/items/pudding.tres")
	q.apply_upgrades(w, pudding)
	var hero_d := q.build_hero(hilde)
	_check(hero_d.energy_regen_ticks < hilde.energy_regen_ticks, "Geölte Gelenke: schneller Energie")
	var pl := w.add_player(0, hero_d)
	_check(pl.lives == World.START_LIVES + 1, "Zweite Luft: ein Leben mehr")
	_check(pl.super_meter == Fighter.SUPER_MAX / 2, "Stammkundschaft: halbe Super-Leiste")
	w.load_level(level)
	_check(w.items.size() == level.sections[0].items.size() + 1, "Notfallpudding liegt zusätzlich")
	var walker := w.spawn_item(load("res://data/items/walker.tres"), 0, 0)
	_check(walker.uses == walker.data.uses + 3, "Panzertape: 3 Schläge mehr")
	pl.super_meter = 0
	pl.add_meter(20)
	_check(pl.super_meter == 25, "Turbo-Hörgerät: 25 % mehr Leiste")
	_check(w.drop_bonus == 15, "Fundbüro")


func _level_hp(p: Progress, base: FighterData) -> int:
	var bonus := 0
	for lu in base.level_ups:
		if lu.level <= p.level_of(base):
			bonus += lu.max_hp_bonus
	return bonus


func test_feedback_settings_saved() -> void:
	var p := Progress.new()
	_check(p.screen_shake == 2 and p.damage_numbers, "Standard: volles Wackeln, Schadenszahlen an")
	_check(p.voice_volume == 100 and p.hero_barks, "Standard: Stimmen laut, Heldensprüche an")
	p.screen_shake = 0
	p.damage_numbers = false
	p.voice_volume = 40
	p.hero_barks = false
	var path := "user://test_feedback.cfg"
	p.save(path)
	var q := Progress.load_from(path)
	_check(q.screen_shake == 0 and not q.damage_numbers, "Wackeln und Schadenszahlen werden gespeichert")
	_check(q.voice_volume == 40 and not q.hero_barks, "Stimmen und Heldensprüche werden gespeichert")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


# --- Gegenstände und Teamtreffer -------------------------------------------------------

func _item(id: String) -> ItemData:
	return load("res://data/items/%s.tres" % id)


func test_item_pickup_swing_and_drop() -> void:
	var w := _hero_world(hilde)
	var p := w.players[0]
	var it := w.spawn_item(_item("walker"), p.x + 6 * FP, p.y)
	_press(w, InputBits.ATTACK)
	_check(p.held_item == it and it.holder_id == p.id, "Angriff auf dem Rollator hebt ihn auf")
	_check(p.state == Fighter.State.LAND, "kurzes Bücken")
	_run(w, 12)
	_press(w, InputBits.ATTACK)
	_check(p.attack != null and p.attack.id == &"item_walker_ram", "nächster Angriff: Rollator-Rammbock")
	_check(it.uses == it.data.uses - 1, "ein Schlag verbraucht")
	_run(w, 40)
	var d := _dummy(w, p.x + 40 * FP, p.y)
	p.take_hit(d, d.data.combo_start, -1)
	w.tick([0, 0, 0, 0])
	_check(p.held_item == null and it.holder_id == 0 and it.alive, "getroffen: Rollator fällt zu Boden")


func test_item_throw_and_break() -> void:
	var w := _hero_world(hilde)
	var p := w.players[0]
	w.spawn_item(_item("parcel"), p.x, p.y)
	_press(w, InputBits.ATTACK)
	_run(w, 12)
	_press(w, InputBits.SPECIAL)
	_run(w, 10)
	_check(p.held_item == null and w.items.is_empty(), "Eilpaket geworfen")
	_check(w.projectiles.size() == 1 and w.projectiles[0].item != null and w.projectiles[0].team == 0,
			"fliegt als Geschoss des Helden")
	var w2 := _hero_world(hilde)
	var p2 := w2.players[0]
	w2.spawn_item(_item("parcel"), p2.x, p2.y)
	_press(w2, InputBits.ATTACK)
	_run(w2, 12)
	var broke := false
	for i in 3:
		_press(w2, InputBits.ATTACK)
		for k in 30:
			w2.tick([0, 0, 0, 0])
			for e in w2.events:
				if e.type == "item_break":
					broke = true
	_check(broke and p2.held_item == null, "nach 3 Schlägen ist das Paket hin")
	_press(w2, InputBits.ATTACK)
	_check(p2.attack != null and p2.attack == hilde.combo_start, "danach wieder normale Combo")


func test_pudding_heals() -> void:
	var w := _hero_world(hilde)
	var p := w.players[0]
	p.hp = 20
	w.spawn_item(_item("pudding"), p.x, p.y)
	_press(w, InputBits.ATTACK)
	_check(p.hp == 60 and p.held_item == null and w.items.is_empty(), "Pudding gegessen: +40")


func test_team_hit_and_juggle_events() -> void:
	var w := World.new(3)
	var a := w.add_player(0, hilde)
	var b := w.add_player(1, dex)
	var t := _dummy(w, a.x + 30 * FP, a.y)
	var atk := hilde.combo_start
	w.events.clear()
	w.register_hit(a, t, atk)
	var hp := t.hp
	w.tick_count += 5
	w.register_hit(b, t, atk)
	var team := w.events.filter(func(e): return e.type == "team_hit")
	_check(team.size() == 1 and t.hp < hp, "zweiter Held kurz danach: Doppelpack mit Zusatzschaden")
	_check(w.stats[1].team_hits == 1, "zählt in der Statistik")
	w.tick_count += 5
	w.register_hit(a, t, atk)
	_check(w.events.filter(func(e): return e.type == "team_hit").size() == 1, "nicht bei jedem Treffer (Abklingzeit)")
	t.state = Fighter.State.LAUNCHED
	t.juggle = 3
	w.events.clear()
	w.register_hit(a, t, atk)
	_check(w.events.any(func(e): return e.type == "juggle" and e.count == 3), "Jonglage-Meldung ab 3")


func test_level_places_items() -> void:
	var w := World.new(1)
	w.add_player(0, hilde)
	w.load_level(level)
	_check(w.items.size() == level.sections[0].items.size() and w.items.size() > 0, "Rollator in der Laderampe")
	_check(packer.drop_item != null and packer.drop_percent > 0, "Packer lassen manchmal Pakete fallen")


# --- Balance Bruno ------------------------------------------------------------------

func test_bruno_thick_fur() -> void:
	var w := _hero_world(bruno)
	var p := w.players[0]
	p.damage_taken_percent = 100
	var atk := AttackData.new()
	atk.damage = 20
	p.take_hit(p, atk, 1)  # Geschoss/Maschine: attacker == self
	_check(p.hp == p.max_hp - 13, "Paket macht Bruno nur 65 %% (%d)" % (p.max_hp - p.hp))
	var hp_before := p.hp
	var d := _dummy(w, p.x + 30 * FP, p.y)
	p.state = Fighter.State.IDLE
	p.take_hit(d, atk, 1)
	_check(hp_before - p.hp == 20, "Schläge treffen voll")
	_check(bruno.max_hp == 175 and bruno.body_width == 34, "mehr Energie, schmalere Trefferfläche")


# --- Tastenbelegung ----------------------------------------------------------------

func test_key_rebinding_swaps() -> void:
	var r := InputRouter.new()
	_check(r.bind_key(&"attack", KEY_U), "Angriff auf U")
	_check(r.keys[&"attack"] == [KEY_U], "alte Taste J ersetzt")
	r.bind_key(&"attack", KEY_K)
	_check(r.keys[&"attack"][0] == KEY_K and KEY_U in r.keys[&"jump"] and KEY_SPACE in r.keys[&"jump"],
			"K war Sprung: Sprung bekommt U, Leertaste bleibt")
	r.bind_key(&"jump", KEY_SPACE)
	_check(r.keys[&"jump"] == [KEY_SPACE], "Zweitbelegung wird Haupttaste ohne Doppel")
	_check(not r.bind_key(&"attack", KEY_ESCAPE) and not r.bind_key(&"attack", KEY_F5), "Esc und F-Tasten gesperrt")
	_check(r.bind_pad(&"attack", JOY_BUTTON_A) and r.pad[&"attack"] == JOY_BUTTON_A and r.pad[&"jump"] == JOY_BUTTON_X,
			"Controller: Angriff auf A, Sprung bekommt X")
	_check(not r.bind_pad(&"attack", JOY_BUTTON_START), "Start bleibt Pause")
	_check(not r.bind_pad(&"left", JOY_BUTTON_A), "Richtungen am Controller fest")
	_check(InputRouter.DEFAULT_KEYS[&"attack"] == [KEY_J], "Standard bleibt unverändert")


func test_bindings_saved_and_applied() -> void:
	var r := InputRouter.new()
	r.bind_key(&"dodge", KEY_SHIFT)
	r.bind_pad(&"taunt", JOY_BUTTON_LEFT_SHOULDER)
	var p := Progress.new()
	p.store_bindings(r)
	var path := "user://test_bindings.cfg"
	p.save(path)
	var q := Progress.load_from(path)
	var r2 := InputRouter.new()
	q.apply_bindings(r2)
	_check(r2.keys[&"dodge"] == [KEY_SHIFT] and r2.pad[&"taunt"] == JOY_BUTTON_LEFT_SHOULDER, "Belegung gespeichert und geladen")
	_check(r2.keys[&"attack"] == [KEY_J], "Rest bleibt Standard")
	var fresh := Progress.new()
	var r3 := InputRouter.new()
	r3.bind_key(&"attack", KEY_U)
	fresh.apply_bindings(r3)
	_check(r3.keys[&"attack"] == [KEY_J], "ohne Speicherstand: Standard")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


# --- Spielgefühl ------------------------------------------------------------------

func test_hit_event_carries_damage_and_ko() -> void:
	var w := _world_with_hero()
	var p := w.players[0]
	var d := _dummy(w, p.x + 30 * FP, p.y)
	var seen: Dictionary = {}
	w.tick([InputBits.ATTACK, 0, 0, 0])
	for i in 20:
		for e in w.events:
			if e.type == "hit" and e.target == d.id:
				seen = e
		if not seen.is_empty():
			break
		w.tick([0, 0, 0, 0])
	_check(not seen.is_empty(), "Treffer-Ereignis kommt")
	if seen.is_empty():
		return
	_check(seen.damage == packer.max_hp - d.hp and seen.damage > 0, "mit Schaden (%d)" % seen.get("damage", -1))
	_check(seen.dir == 1 and not seen.ko and seen.team == 1, "Richtung, kein K.o., Gegnerteam")
	d.hp = 1
	d.hitstop = 0
	_run(w, 40)
	var ko := false
	_press(w, InputBits.ATTACK)
	for i in 20:
		for e in w.events:
			if e.type == "hit" and e.target == d.id and e.ko:
				ko = true
		w.tick([0, 0, 0, 0])
	_check(ko, "letzter Treffer meldet K.o.")


func test_damage_numbers_merge_and_toggle() -> void:
	var fx := EffectsView.new()
	fx.add_number(Vector2.ZERO, 5, Color.WHITE, 7)
	fx.add_number(Vector2.ZERO, 8, Color.WHITE, 7)
	fx.add_number(Vector2.ZERO, 3, Color.WHITE, 9)
	_check(fx._numbers.size() == 2 and fx._numbers[0].value == 13, "schnelle Folgetreffer werden addiert")
	for i in EffectsView.NUMBER_MERGE + 1:
		fx.advance()
	fx.add_number(Vector2.ZERO, 4, Color.WHITE, 7)
	_check(fx._numbers.size() == 3, "später Treffer ergibt eine neue Zahl")
	fx.clear()
	fx.show_numbers = false
	fx.add_number(Vector2.ZERO, 4, Color.WHITE, 7)
	_check(fx._numbers.is_empty(), "abgeschaltet: keine Zahlen")
	fx.add_impact(Vector2(100, 200), 1, 8, true, true, Color.RED, 240.0)
	_check(fx._particles.size() > 12 and fx._streaks.size() == 1, "K.o.: Splitter, Flocken und Tempolinien")
	for i in 80:
		fx.advance()
	_check(fx._particles.is_empty() and fx._streaks.is_empty(), "alles verschwindet wieder")
	fx.free()


# --- Leben und Game over --------------------------------------------------------

func test_solo_lives_and_game_over() -> void:
	var w := World.new(5)
	var p := w.add_player(0, hero)
	_check(p.lives == World.START_LIVES, "Start mit %d Leben" % World.START_LIVES)
	_knock_out(w, p)
	_check(p.state == Fighter.State.GETUP and p.hp == hero.max_hp and p.lives == World.START_LIVES - 1,
			"Allein: Leben weg, volle Energie, steht auf")
	_run(w, 120)
	_knock_out(w, p)
	_check(p.lives == 1, "noch ein Leben")
	_run(w, 120)
	var saw_event := false
	var d := _dummy(w, p.x + 300 * FP, p.y)
	p.hp = 1
	p.take_hit(d, packer.combo_start)
	for i in 200:
		w.tick([0, 0, 0, 0])
		for e in w.events:
			if e.type == "game_over":
				saw_event = true
		if w.game_over:
			break
	_check(w.game_over and saw_event, "Letztes Leben weg: Game over")
	_check(p.state == Fighter.State.DEAD and p.lives == 0, "Spieler ist raus")
	var t := w.tick_count
	var sum := w.checksum()
	_run(w, 30)
	_check(w.tick_count == t and w.checksum() == sum, "Im Game over steht alles still")
	w.continue_game()
	_check(not w.game_over and w.continues == 1, "Weitermachen")
	_check(p.lives == World.START_LIVES and p.hp == hero.max_hp and p.state == Fighter.State.GETUP,
			"mit vollen Leben und voller Energie")
	_run(w, 2)
	_check(w.tick_count == t + 2, "Spiel läuft weiter")


func test_revive_costs_no_life() -> void:
	var r := _two_players()
	var w: World = r[0]
	var a: Fighter = r[1]
	var b: Fighter = r[2]
	_knock_out(w, b)
	_check(b.state == Fighter.State.DOWNED and b.lives == World.START_LIVES, "Liegen und warten kostet kein Leben")
	b.x = a.x + 30 * FP
	b.y = a.y
	w.tick([InputBits.TAUNT, 0, 0, 0])
	_run(w, hero.revive_frames + 2)
	_check(b.is_standing() and b.lives == World.START_LIVES, "Wiederbelebt ohne Lebensverlust")


func test_player_without_lives_is_out() -> void:
	var r := _two_players()
	var w: World = r[0]
	var a: Fighter = r[1]
	var b: Fighter = r[2]
	b.lives = 1
	_knock_out(w, b)
	_knock_out(w, a)
	_check(b.state == Fighter.State.DEAD and b.lives == 0, "Ohne Leben bleibt man liegen (raus)")
	_check(a.state == Fighter.State.GETUP and a.lives == World.START_LIVES - 1, "Der andere spielt weiter")
	_check(not w.game_over, "Kein Game over, solange einer steht")
	var e := w.spawn_enemy(packer, b.x + 20 * FP, b.y)
	_check(w.nearest_player(e) == a, "Gegner ignorieren Ausgeschiedene")


func test_continue_halves_tips() -> void:
	var w := _level_world(level)
	w.stats[0].tips = 40
	w.continues = 1
	var prog := Progress.new()
	var res := prog.award(w, [hero, null, null, null])
	_check(prog.tips == 20 and res[0].tips == 20, "Einmal weitergemacht: halbes Trinkgeld")
