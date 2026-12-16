class_name PlaytestBot
extends RefCounted
## Spielt einen Helden wie ein durchschnittlicher Mensch: läuft zum nächsten
## Gegner, haut Combos, nutzt Spezial und Super, weicht manchmal aus und
## belebt liegende Mitspieler. Nur zum automatischen Probespielen
## (tools/playtest/run_playtest.gd), drückt dieselben InputBits wie ein Spieler.

## Wie oft (in %) der Bot einem angekündigten Schlag ausweicht.
var dodge_skill: int = 35
## Reaktionszeit in Ticks (so oft wird neu entschieden).
var reaction: int = 6
var rng: DetRng
var slot: int
var _plan: int = 0
var _attack_phase: int = 0


func _init(player_slot: int, seed_value: int, skill: int = 35) -> void:
	slot = player_slot
	rng = DetRng.new(seed_value * 977 + player_slot * 131 + 1)
	dodge_skill = skill


func think(w: World) -> int:
	var p := w.players[slot]
	if p == null or not p.is_standing() or w.game_over:
		return 0
	_attack_phase += 1
	# Fallende Kisten zurückschlagen (Fritz im Hochregal): jeden Tick prüfen.
	# Die Kiste fällt genau auf den Spieler, also einen Schritt zur Seite
	# gehen und sie im richtigen Moment mit dem Schlag treffen.
	for pr in w.projectiles:
		if pr.alive and pr.reflectable and not pr.reflected and pr.team != p.team \
				and absi(pr.x - p.x) < 60 * World.FP and absi(pr.y - p.y) < 10 * World.FP and p.is_actionable():
			var side := signi(p.x - pr.x) if p.x != pr.x else 1
			var want := pr.x + side * 34 * World.FP
			if absi(p.x - want) > 6 * World.FP and pr.h > 80 * World.FP:
				_plan = 0
				return InputBits.RIGHT if want > p.x else InputBits.LEFT
			var face := InputBits.RIGHT if pr.x > p.x else InputBits.LEFT
			if pr.h < 100 * World.FP and pr.h > 40 * World.FP and rng.range_i(0, 99) < 50 + dodge_skill:
				_plan = 0
				return face | (InputBits.ATTACK if not (p.prev_input & InputBits.ATTACK) else 0)
			_plan = 0
			return face if p.facing != (1 if pr.x > p.x else -1) else 0
	# Kombinationstasten (Angriff) als einzelne Drücke senden
	var tap := InputBits.ATTACK if _attack_phase % 4 == 0 else 0
	if w.tick_count % reaction != 0:
		return _plan & ~InputBits.ATTACK | (tap if _plan & InputBits.ATTACK else 0)
	_plan = _decide(w, p)
	return _plan & ~InputBits.ATTACK | (tap if _plan & InputBits.ATTACK else 0)


func _decide(w: World, p: Fighter) -> int:
	var enemies := _enemies(w)
	# Liegenden Mitspieler wiederbeleben, wenn kein Gegner direkt dran ist
	for q in w.players:
		if q != null and q != p and q.state == Fighter.State.DOWNED:
			var near := _count_near(enemies, p, 70)
			if near == 0:
				if absi(q.x - p.x) < 30 * World.FP and absi(q.y - p.y) < 8 * World.FP:
					return InputBits.TAUNT if w.tick_count % 12 == 0 else 0
				return _move_to(p, q.x - 24 * World.FP * signi(q.x - p.x), q.y)
	var e := _nearest(enemies, p)
	if w.boss != null and w.boss.is_alive() and w.boss.grounded_timer > 0 and w.boss.h == 0:
		e = w.boss  # Kaffeepause: jetzt oder nie
	if e == null and w.boss != null and w.boss.is_alive():
		# Nur der Boss oben im Regal: unter ihm warten, bis eine Kiste kommt
		return _move_to(p, w.boss.x - 60 * World.FP * signi(w.boss.x - p.x), World.FLOOR_MIN_Y + 20 * World.FP)
	if e == null:
		# Nichts zu tun: nach rechts weiter, Richtung Bildmitte in der Tiefe
		var mid := (World.FLOOR_MIN_Y + World.FLOOR_MAX_Y) / 2
		return InputBits.RIGHT | _dir_y(p.y, mid, 6)
	# Schweren Brocken (Gabelstapler-Ramme) seitlich in der Tiefe ausweichen
	for o in enemies:
		if o.data.heavy and o.is_attacking() and absi(o.y - p.y) < 32 * World.FP \
				and signi(p.x - o.x) == o.facing and rng.range_i(0, 99) < 40 + dodge_skill:
			var mid := (World.FLOOR_MIN_Y + World.FLOOR_MAX_Y) / 2
			return InputBits.UP if p.y > mid else InputBits.DOWN
	# Ausweichen, wenn ein naher Gegner ausholt
	for o in enemies:
		if o.is_attacking() and o.attack != null and o.attack_frame < o.attack.first_active_frame() \
				and absi(o.x - p.x) < 70 * World.FP and absi(o.y - p.y) < 14 * World.FP \
				and p.data.can_dodge and rng.range_i(0, 99) < dodge_skill:
			return InputBits.DODGE
	var near_count := _count_near(enemies, p, 90)
	# Super, wenn die Leiste voll ist und genug los ist
	if p.data.super_attack != null and p.super_meter >= Fighter.SUPER_MAX and (near_count >= 3 or e.data.heavy):
		return InputBits.SPECIAL | InputBits.JUMP
	# Getragenen Gegenstand auf einen Gegner in der Reihe werfen
	if p.held_item != null and p.held_item.data.throw_attack != null and absi(e.y - p.y) <= 6 * World.FP \
			and absi(e.x - p.x) > 40 * World.FP and absi(e.x - p.x) < 160 * World.FP and rng.range_i(0, 99) < 30:
		return InputBits.SPECIAL | _face(p, e)
	# Spezial gegen Gruppen
	if p.data.special != null and p.energy >= p.data.special.energy_cost and near_count >= 2 and rng.range_i(0, 99) < 50:
		var up := InputBits.UP if p.data.special_up != null and rng.range_i(0, 1) == 0 else 0
		return InputBits.SPECIAL | up | _face(p, e)
	var dx := e.x - p.x
	var reach := (p.data.body_width + e.data.body_width) / 2 + 22
	var aligned := absi(e.y - p.y) <= 4 * World.FP
	# Schild/Gabeln vorne: von hinten angreifen
	var in_front := signi(p.x - e.x) == e.facing
	var behind := e.x - e.facing * reach * World.FP
	var behind_on_screen := behind > w.camera_x + World.SCREEN_MARGIN and behind < w.camera_x + World.VIEW_W - World.SCREEN_MARGIN
	if e.data.front_guard and in_front and not behind_on_screen and absi(dx) <= (reach + 10) * World.FP:
		# Kommt nicht hinter ihn: Spezial bricht den Schild, sonst Sprungtritt
		if p.data.special != null and p.energy >= p.data.special.energy_cost:
			return InputBits.SPECIAL | _face(p, e)
		return (InputBits.JUMP if p.state != Fighter.State.JUMP else InputBits.ATTACK) | _face(p, e)
	if e.data.front_guard and in_front and not (e.state in [Fighter.State.HITSTUN, Fighter.State.KNOCKDOWN]):
		var detour := e.y + (36 if e.y < (World.FLOOR_MIN_Y + World.FLOOR_MAX_Y) / 2 else -36) * World.FP
		# erst seitlich vorbei, dann hinter ihn
		if absi(p.x - e.x) < (reach + 30) * World.FP and absi(p.y - e.y) < 30 * World.FP:
			return _move_to(p, p.x, detour)
		return _move_to(p, behind, e.y if absi(p.x - behind) < 20 * World.FP else detour)
	# Flieger (Drohne) hängen zu hoch für Bodenschläge: hochspringen und treten
	if e.is_flyer() and e.h > 30 * World.FP and aligned and absi(dx) <= (reach + 30) * World.FP:
		if p.state == Fighter.State.JUMP:
			return InputBits.ATTACK | _face(p, e)
		return InputBits.JUMP | _face(p, e)
	if aligned and absi(dx) <= reach * World.FP:
		var bits := InputBits.ATTACK | _face(p, e)
		# Finisher mal hoch, mal runter
		var r := rng.range_i(0, 9)
		if r == 0:
			bits |= InputBits.UP
		elif r == 1:
			bits |= InputBits.DOWN
		return bits
	# Ab und zu mit Sprungtritt rein
	if aligned and absi(dx) < 110 * World.FP and absi(dx) > 60 * World.FP and rng.range_i(0, 99) < 8:
		return InputBits.JUMP | _face(p, e)
	if p.state == Fighter.State.JUMP:
		return InputBits.ATTACK | _face(p, e)
	return _move_to(p, e.x - signi(dx) * (reach - 6) * World.FP, e.y)


func _enemies(w: World) -> Array[Fighter]:
	var out: Array[Fighter] = []
	for f in w.fighters:
		# Wer oben im Regal steht, ist am Boden nicht erreichbar.
		if f.team != 0 and f.is_alive() and f.state != Fighter.State.KNOCKDOWN \
				and not (f.data.heavy and f.h > 30 * World.FP):
			out.append(f)
	return out


func _nearest(list: Array[Fighter], p: Fighter) -> Fighter:
	var best: Fighter = null
	var best_d := 0
	for f in list:
		var d := absi(f.x - p.x) + absi(f.y - p.y) * 3
		if best == null or d < best_d:
			best = f
			best_d = d
	return best


func _count_near(list: Array[Fighter], p: Fighter, px: int) -> int:
	var n := 0
	for f in list:
		if absi(f.x - p.x) < px * World.FP and absi(f.y - p.y) < 20 * World.FP:
			n += 1
	return n


func _face(p: Fighter, e: Fighter) -> int:
	if e.x > p.x and p.facing < 0:
		return InputBits.RIGHT
	if e.x < p.x and p.facing > 0:
		return InputBits.LEFT
	return 0


func _move_to(p: Fighter, tx: int, ty: int) -> int:
	var bits := 0
	if tx > p.x + 3 * World.FP:
		bits |= InputBits.RIGHT
	elif tx < p.x - 3 * World.FP:
		bits |= InputBits.LEFT
	return bits | _dir_y(p.y, ty, 2)


func _dir_y(y: int, ty: int, tolerance_px: int) -> int:
	if ty > y + tolerance_px * World.FP:
		return InputBits.DOWN
	if ty < y - tolerance_px * World.FP:
		return InputBits.UP
	return 0
