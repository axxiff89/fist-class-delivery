class_name World
extends RefCounted
## Die komplette Kampfsimulation, unabhängig von Szenen und Grafik.
##
## Ein Aufruf von tick() rechnet genau 1/60 Sekunde. Gleicher Seed + gleiche
## Eingaben = exakt gleicher Zustand (siehe checksum()). Das ist die Basis
## für Replays und späteren Rollback-Netcode.

## Subpixel pro Pixel (Festkomma).
const FP := 256
const MAX_PLAYERS := 4

const VIEW_W := 640 * FP
const LEVEL_W := 1920 * FP
## Begehbarer Boden (Tiefe) in Bildschirmpixeln.
const FLOOR_MIN_Y := 228 * FP
const FLOOR_MAX_Y := 350 * FP
## Abstand der Spieler zum Bildrand.
const SCREEN_MARGIN := 14 * FP
## Gegner dürfen etwas außerhalb des Levels stehen (Auftritt von der Seite).
const ENEMY_MARGIN := 80 * FP
const DEAD_REMOVE_FRAMES := 50
## Mindestabstand zwischen Gegnern (Breite, Tiefe), sonst schieben sie sich weg.
const SEPARATION_X := 22 * FP
const SEPARATION_Y := 8 * FP
const WAVE_DELAY := 90

var tick_count: int = 0
var rng: DetRng
var tokens := AttackTokens.new()
var fighters: Array[Fighter] = []
var players: Array[Fighter] = [null, null, null, null]
var brains: Array[PackerBrain] = []
## Linker Bildrand in Subpixeln.
var camera_x: int = 0

## Gegnerwellen (für das Test-Level).
var wave_enemy: FighterData
var waves_enabled: bool = false
var wave_number: int = 0
var wave_timer: int = WAVE_DELAY

## Ereignisse des letzten Ticks für die Darstellung (Treffer, Wackeln).
## Nicht Teil des Spielzustands.
var events: Array[Dictionary] = []

var _next_id: int = 1


static func fp(pixels_per_tick: float) -> int:
	return roundi(pixels_per_tick * FP)


func _init(seed_value: int = 1) -> void:
	rng = DetRng.new(seed_value)


func add_player(slot: int, data: FighterData) -> Fighter:
	assert(slot >= 0 and slot < MAX_PLAYERS)
	var px := camera_x + (80 + slot * 36) * FP
	var py := FLOOR_MIN_Y + (30 + slot * 18) * FP
	var f := Fighter.new(_next_id, 0, data, px, py)
	_next_id += 1
	f.slot = slot
	players[slot] = f
	fighters.append(f)
	tokens.set_player_count(player_count())
	return f


func spawn_enemy(data: FighterData, px: int, py: int) -> Fighter:
	var f := Fighter.new(_next_id, 1, data, px, py)
	_next_id += 1
	fighters.append(f)
	brains.append(PackerBrain.new(f))
	return f


func player_count() -> int:
	var n := 0
	for p in players:
		if p != null:
			n += 1
	return n


func enemy_count() -> int:
	var n := 0
	for f in fighters:
		if f.team != 0 and f.is_alive():
			n += 1
	return n


## inputs: eine Bitmaske je Spieler-Slot (InputBits).
func tick(inputs: Array) -> void:
	events.clear()
	tick_count += 1
	for slot in MAX_PLAYERS:
		var p := players[slot]
		if p != null:
			p.input = inputs[slot] if slot < inputs.size() else 0
	for b in brains:
		b.fighter.input = b.think(self)
	for f in fighters:
		f.step(self)
	_separate_enemies()
	_resolve_hits()
	_update_camera()
	_cleanup()
	if waves_enabled:
		_update_waves()


func _resolve_hits() -> void:
	# Erst alle Treffer sammeln, dann anwenden: So können sich zwei Figuren
	# im selben Frame gegenseitig treffen, unabhängig von der Reihenfolge.
	var hits: Array = []
	for a in fighters:
		if not a.is_attacking() or a.attack == null:
			continue
		for hb in a.attack.hitboxes:
			if not hb.is_active(a.attack_frame):
				continue
			var r := a.hitbox_rect(hb)
			for t in fighters:
				if t.team == a.team or not t.is_hittable() or a.hit_ids.has(t.id):
					continue
				if absi(t.y - a.y) > (hb.depth + t.data.body_depth) * FP:
					continue
				var hurt := t.hurtbox()
				if r[0] < hurt[1] and hurt[0] < r[1] and r[2] < hurt[3] and hurt[2] < r[3]:
					a.hit_ids.append(t.id)
					hits.append([a, t, a.attack])
	for hit in hits:
		var a: Fighter = hit[0]
		var t: Fighter = hit[1]
		var atk: AttackData = hit[2]
		if not t.is_hittable():
			continue
		t.take_hit(a, atk)
		a.hitstop = maxi(a.hitstop, atk.hitstop)
		a.combo_hits += 1
		a.combo_timer = Fighter.COMBO_TIMEOUT
		events.append({
			"type": "hit",
			"x": t.x, "y": t.y, "h": t.h + t.data.body_height * FP / 2,
			"strength": atk.hitstop,
			"shake": atk.screen_shake,
			"attacker": a.id, "target": t.id,
		})


## Schiebt Gegner, die sich überlappen, sanft auseinander, damit sie nicht
## zu einem Stapel verschmelzen. Reihenfolge fest = deterministisch.
func _separate_enemies() -> void:
	for i in fighters.size():
		var a := fighters[i]
		if a.team == 0 or not a.is_actionable():
			continue
		for j in range(i + 1, fighters.size()):
			var b := fighters[j]
			if b.team == 0 or not b.is_actionable():
				continue
			var dx := b.x - a.x
			if absi(dx) >= SEPARATION_X or absi(b.y - a.y) >= SEPARATION_Y:
				continue
			var push := FP if dx >= 0 else -FP
			if dx == 0:
				push = FP if a.id < b.id else -FP
			a.x -= push
			b.x += push


func clamp_fighter(f: Fighter) -> void:
	f.y = clampi(f.y, FLOOR_MIN_Y, FLOOR_MAX_Y)
	if f.team == 0:
		f.x = clampi(f.x, camera_x + SCREEN_MARGIN, camera_x + VIEW_W - SCREEN_MARGIN)
	else:
		f.x = clampi(f.x, -ENEMY_MARGIN, LEVEL_W + ENEMY_MARGIN)


func _update_camera() -> void:
	var n := 0
	var sum := 0
	for p in players:
		if p != null:
			sum += p.x
			n += 1
	if n == 0:
		return
	var target := clampi(sum / n - VIEW_W / 2, 0, LEVEL_W - VIEW_W)
	camera_x += (target - camera_x) / 8


func nearest_player(from: Fighter) -> Fighter:
	var best: Fighter = null
	var best_d := 0
	for p in players:
		if p == null or not p.is_alive():
			continue
		var d := absi(p.x - from.x) + absi(p.y - from.y) * 2
		if best == null or d < best_d:
			best = p
			best_d = d
	return best


func _cleanup() -> void:
	var i := fighters.size() - 1
	while i >= 0:
		var f := fighters[i]
		if f.team != 0 and f.state == Fighter.State.DEAD and f.state_age >= DEAD_REMOVE_FRAMES:
			tokens.release(f.id)
			fighters.remove_at(i)
			for j in range(brains.size() - 1, -1, -1):
				if brains[j].fighter == f:
					brains.remove_at(j)
		i -= 1


func _update_waves() -> void:
	if wave_enemy == null or player_count() == 0 or enemy_count() > 0:
		return
	wave_timer -= 1
	if wave_timer > 0:
		return
	wave_timer = WAVE_DELAY
	wave_number += 1
	var count := mini(2 + wave_number, 6)
	for i in count:
		var side := -1 if i % 2 == 0 else 1
		var ex := camera_x - 40 * FP if side < 0 else camera_x + VIEW_W + 40 * FP
		ex += side * rng.range_i(0, 60) * FP
		var ey := rng.range_i(FLOOR_MIN_Y / FP, FLOOR_MAX_Y / FP) * FP
		spawn_enemy(wave_enemy, ex, ey)


## Prüfsumme über den kompletten Spielzustand (für Determinismus-Tests).
func checksum() -> int:
	var acc := PackedInt64Array([tick_count, rng.state, camera_x, wave_number, wave_timer])
	for f in fighters:
		f.checksum_into(acc)
	for b in brains:
		b.checksum_into(acc)
	for t in tokens.holders:
		acc.append(t)
	# FNV-1a (32 Bit) über alle Werte, je Wert untere und obere 32 Bit.
	var hsh := 0x811c9dc5
	for v in acc:
		hsh = ((hsh ^ (v & 0xFFFFFFFF)) * 0x01000193) & 0xFFFFFFFF
		hsh = ((hsh ^ ((v >> 32) & 0xFFFFFFFF)) * 0x01000193) & 0xFFFFFFFF
	return hsh
