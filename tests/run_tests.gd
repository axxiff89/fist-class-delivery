extends SceneTree
## Headless-Tests für die Kampfsimulation.
##   godot --headless --path . --script res://tests/run_tests.gd
## Exit-Code 0 = alles grün.

const HERO_PATH := "res://data/fighters/test_hero.tres"
const PACKER_PATH := "res://data/fighters/packer.tres"
const FP := World.FP

var hero: FighterData
var packer: FighterData
var _failures: int = 0
var _checks: int = 0
var _current: String = ""


func _init() -> void:
	hero = load(HERO_PATH)
	packer = load(PACKER_PATH)
	var tests := [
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
	]
	for t in tests:
		_current = t
		call(t)
	print("")
	if _failures == 0:
		print("OK: %d Tests, %d Prüfungen" % [tests.size(), _checks])
		quit(0)
	else:
		print("FEHLER: %d von %d Prüfungen fehlgeschlagen" % [_failures, _checks])
		quit(1)


# --- Hilfen -----------------------------------------------------------------

func _check(cond: bool, msg: String) -> void:
	_checks += 1
	if not cond:
		_failures += 1
		printerr("  [%s] %s" % [_current, msg])


func _world_with_hero() -> World:
	var w := World.new(42)
	w.add_player(0, hero)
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
			held = rng.next_u32() & 0xFF
		out.append([held, (held * 3) & 0xFF, 0, 0])
	return out


# --- Tests ------------------------------------------------------------------

func test_determinism() -> void:
	var inputs := _scripted_inputs(1800)
	var sums: Array = []
	for run in 2:
		var w := World.new(1234)
		w.wave_enemy = packer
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
