extends SceneTree
## Automatischer Probelauf des Vertical Slice mit PlaytestBot-Spielern.
##
##   godot --headless --path . --script res://tools/playtest/run_playtest.gd
##
## Spielt das Verteilzentrum mit verschiedenen Helden-Kombinationen und
## Bot-Geschick durch und gibt je Lauf Dauer, Abschnittszeiten, verlorene
## Leben, Game over, Bosskampf und Statistik aus (auch als JSON in
## user://playtest.json). Grundlage für Balancing, kein Ersatz für Menschen.

const MAIN := preload("res://src/game/main.gd")
const MAX_TICKS := 60 * 60 * 25
## Hängt ein Abschnitt länger als das, gilt der Lauf als festgefahren.
const STUCK_TICKS := 60 * 60 * 4

var scenarios := [] if OS.get_cmdline_user_args().is_empty() else [
	{"name": "Probe", "heroes": [int(OS.get_cmdline_user_args()[0])], "skill": 35}]
var all_scenarios := [
	{"name": "Hilde solo", "heroes": [0], "skill": 35},
	{"name": "Bruno solo", "heroes": [1], "skill": 35},
	{"name": "Dex solo", "heroes": [2], "skill": 35},
	{"name": "Hilde solo (geübt)", "heroes": [0], "skill": 70},
	{"name": "Hilde solo (Anfänger)", "heroes": [0], "skill": 10},
	{"name": "Hilde + Bruno", "heroes": [0, 1], "skill": 35},
	{"name": "Alle drei", "heroes": [0, 1, 2], "skill": 35},
]
var seeds := [1, 2, 3] if OS.get_cmdline_user_args().size() < 3 else range(1, int(OS.get_cmdline_user_args()[2]) + 1)


func _initialize() -> void:
	if scenarios.is_empty():
		scenarios = all_scenarios
	var all := []
	var hits_total := {}
	for sc in scenarios:
		for s in seeds:
			var r := run(sc, s)
			all.append(r)
			print(_line(r))
			for k in r.hits_by:
				hits_total[k] = int(hits_total.get(k, 0)) + r.hits_by[k]
			if r.has("stuck_with"):
				print("    übrig: ", r.stuck_with, " Phase ", r.phase, " Welle ", r.wave)
	print("Treffer gegen Spieler nach Verursacher: ", hits_total)
	var f := FileAccess.open("user://playtest.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(all, " "))
	print("JSON: ", ProjectSettings.globalize_path("user://playtest.json"))
	quit()


func run(sc: Dictionary, seed_value: int) -> Dictionary:
	var w := World.new(MAIN.SEED + seed_value)
	w.wave_enemy = MAIN.PACKER
	w.wave_extras.assign([MAIN.BOT, MAIN.DRONE, MAIN.SELLER])
	w.boss_phases.assign(MAIN.FRITZ)
	w.load_level(MAIN.LEVEL)
	var bots: Array[PlaytestBot] = []
	for slot in sc.heroes.size():
		w.add_player(slot, MAIN.HEROES[sc.heroes[slot]])
		bots.append(PlaytestBot.new(slot, seed_value, sc.skill))
	var r := {"name": sc.name, "seed": seed_value, "result": "zeit", "ticks": 0, "sections": [],
		"lives_lost": 0, "downs": 0, "game_overs": 0, "boss_ticks": 0, "boss_phase_ticks": [],
		"player_hits": 0, "enemy_hits": 0, "damage_taken": 0, "kos": 0, "max_combo": 0, "parries": 0,
		"orders": 0, "tips": 0, "supers": 0, "xp": 0, "hits_by": {}}
	var section_start := 0
	var boss_start := -1
	var phase_start := -1
	var last_section := w.section_index  # Abschnitt 1 beginnt schon in load_level
	var prev_downed := {}
	while w.tick_count < MAX_TICKS:
		var inputs := [0, 0, 0, 0]
		for b in bots:
			inputs[b.slot] = b.think(w)
		w.tick(inputs)
		for e in w.events:
			match String(e.type):
				"section_enter":
					if last_section >= 0:
						r.sections.append({"index": last_section, "ticks": w.tick_count - section_start})
					last_section = e.index
					section_start = w.tick_count
				"boss_intro":
					boss_start = w.tick_count
					phase_start = w.tick_count
				"boss_phase":
					r.boss_phase_ticks.append(w.tick_count - phase_start)
					phase_start = w.tick_count
				"boss_defeated":
					r.boss_ticks = w.tick_count - boss_start
					r.boss_phase_ticks.append(w.tick_count - phase_start)
				"life_lost":
					r.lives_lost += 1
				"super":
					r.supers += 1
				"hit":
					var a := w.fighter_by_id(int(e.get("attacker", 0)))
					if a != null and a.team == 0:
						r.player_hits += 1
					else:
						r.enemy_hits += 1
						var t := w.fighter_by_id(int(e.get("target", 0)))
						if t != null and t.team == 0:
							var who: String = a.data.display_name if a != null else "Geschoss"
							r.hits_by[who] = int(r.hits_by.get(who, 0)) + 1
		for p in w.players:
			if p != null:
				var d := p.state == Fighter.State.DOWNED
				if d and not prev_downed.get(p.slot, false):
					r.downs += 1
				prev_downed[p.slot] = d
		if OS.get_cmdline_user_args().size() > 1 and w.boss != null and w.tick_count % 600 == 0:
			var pl := w.players[0]
			var missed := -1
			for b in w.brains:
				if b is BossBrain:
					missed = b.crates_missed
			print("  t=%ds Boss hp %d/%d state %s x%d y%d h%d Kisten %d Pause %d | P hp %d lives %d state %s x%d y%d" % [
				w.tick_count / 60, w.boss.hp, w.boss.max_hp, Fighter.State.keys()[w.boss.state],
				(w.boss.x - w.camera_x) / World.FP, w.boss.y / World.FP, w.boss.h / World.FP, missed, w.boss.grounded_timer,
				pl.hp, pl.lives, Fighter.State.keys()[pl.state], (pl.x - w.camera_x) / World.FP, pl.y / World.FP])
		if w.game_over:
			r.game_overs += 1
			w.continue_game()
		if w.level_complete:
			r.result = "geschafft"
			break
		if w.tick_count - section_start > STUCK_TICKS:
			r.result = "hängt in Abschnitt %d" % (last_section + 1)
			var left := []
			for f in w.fighters:
				if f.team != 0 and f.is_alive():
					left.append("%s(%d,%d,h%d,%s)" % [f.data.display_name, f.x / World.FP - w.camera_x / World.FP,
						f.y / World.FP, f.h / World.FP, Fighter.State.keys()[f.state]])
			r.stuck_with = left
			r.phase = World.LevelPhase.keys()[w.level_phase]
			r.wave = "%d/%d" % [w.section_wave, w.current_section().waves.size()]
			break
	if last_section >= 0:
		r.sections.append({"index": last_section, "ticks": w.tick_count - section_start})
	r.ticks = w.tick_count
	r.orders = w.orders_completed()
	for slot in sc.heroes.size():
		var st := w.stats[slot]
		r.kos += st.kos
		r.max_combo = maxi(r.max_combo, st.max_combo)
		r.parries += st.parries
		r.tips += st.tips
		# Erfahrung je Spieler (Durchschnitt), wie Progress.award sie verbucht
		r.xp += (st.xp() + r.orders * Progress.ORDER_XP) / sc.heroes.size()
		r.damage_taken += w.players[slot].damage_taken
	return r


func _line(r: Dictionary) -> String:
	var secs := []
	for s in r.sections:
		secs.append("%ds" % (s.ticks / 60))
	return "%-22s s%d  %-10s %4ds  Abschn. [%s]  Boss %ds %s  Leben-%d  Liegen %d  GameOver %d  K.o. %d  Combo %d  Paraden %d  Aufträge %d  Trinkgeld %d  XP %d  Schaden %d  Treffer %d/%d" % [
		r.name, r.seed, r.result, r.ticks / 60, ", ".join(secs), r.boss_ticks / 60,
		str(r.boss_phase_ticks.map(func(t): return t / 60)), r.lives_lost, r.downs, r.game_overs, r.kos,
		r.max_combo, r.parries, r.orders, r.tips, r.xp, r.damage_taken, r.player_hits, r.enemy_hits]
