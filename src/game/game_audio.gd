class_name GameAudio
extends Node
## Sound-Platzhalter: Effekte und Musik (tools/sounds/make_sounds.py).
##
## Hört nur zu: liest Ereignisse und Zustände der Simulation, ändert nie etwas
## daran. Später können echte Sounds die WAV-Dateien unter denselben Namen
## ersetzen.

const SOUNDS: Array[StringName] = [
	&"hit_light", &"hit_heavy", &"whoosh", &"whoosh_big", &"jump", &"land", &"dash",
	&"parry", &"block", &"super", &"ko", &"thud", &"coin", &"buff", &"reflect", &"throw",
	&"shipped", &"boss_horn", &"fanfare", &"go", &"clap", &"revive", &"servo",
	&"blip", &"select", &"back", &"pause", &"life_lost", &"game_over",
]
const MUSIC: Array[StringName] = [&"menu", &"level", &"boss"]
const VOICES := 12
## Derselbe Effekt höchstens alle n Frames, damit sich nichts aufstapelt.
const REPEAT_FRAMES := 3
## Ab diesem Hitstop klingt ein Treffer schwer.
const HEAVY_HITSTOP := 7
const MUSIC_BUS := &"Music"
const SFX_BUS := &"SFX"

var streams: Dictionary = {}
var current_music: StringName = &""
var music_player: AudioStreamPlayer
## Zuletzt gespielte Effekte (für Tests und zum Nachsehen).
var played: Array[StringName] = []
var _players: Array[AudioStreamPlayer] = []
var _next_voice := 0
var _last_frame: Dictionary = {}
var _prev_state: Dictionary = {}  # Fighter.id -> Fighter.State
var _prev_attack: Dictionary = {}  # Fighter.id -> AttackData
var _prev_projectiles := 0
## Ohne Bildschirm (Tests, CI) wird nur mitgeschrieben, nicht abgespielt.
var _silent := DisplayServer.get_name() == "headless"


func _init() -> void:
	load_streams()


func _ready() -> void:
	_ensure_bus(MUSIC_BUS)
	_ensure_bus(SFX_BUS)
	music_player = AudioStreamPlayer.new()
	music_player.bus = MUSIC_BUS
	add_child(music_player)
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = SFX_BUS
		add_child(p)
		_players.append(p)


func _exit_tree() -> void:
	# Laufende Wiedergaben beenden, sonst hält der AudioServer sie fest.
	for p in _players:
		p.stop()
	if music_player != null:
		music_player.stop()


func load_streams() -> void:
	for n in SOUNDS:
		streams[n] = load("res://assets/sounds/%s.wav" % n)
	for n in MUSIC:
		var s: AudioStreamWAV = load("res://assets/sounds/music_%s.wav" % n)
		# Die Schleifen sind taktgenau geschnitten und laufen ohne Lücke weiter.
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = int(round(s.get_length() * s.mix_rate))
		streams[StringName("music_" + n)] = s


static func _ensure_bus(bus_name: StringName) -> int:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		AudioServer.add_bus()
		idx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, bus_name)
		AudioServer.set_bus_send(idx, &"Master")
	return idx


## Lautstärken in Prozent (0 = stumm).
func set_volumes(music_percent: int, sfx_percent: int) -> void:
	for pair in [[MUSIC_BUS, music_percent], [SFX_BUS, sfx_percent]]:
		var idx := _ensure_bus(pair[0])
		var pct: int = pair[1]
		AudioServer.set_bus_mute(idx, pct <= 0)
		AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(pct, 1) / 100.0))


func play(sound: StringName, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	if not streams.has(sound):
		return
	var frame := Engine.get_physics_frames()
	if frame - int(_last_frame.get(sound, -100)) < REPEAT_FRAMES:
		return
	_last_frame[sound] = frame
	played.append(sound)
	if played.size() > 64:
		played.remove_at(0)
	if _silent or _players.is_empty() or not is_inside_tree():
		return
	var p := _players[_next_voice]
	_next_voice = (_next_voice + 1) % _players.size()
	p.stream = streams[sound]
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.play()


func play_music(track: StringName) -> void:
	if track == current_music:
		return
	current_music = track
	if music_player == null or _silent:
		return
	if track == &"":
		music_player.stop()
		return
	music_player.stream = streams.get(StringName("music_" + track))
	if music_player.stream != null:
		music_player.play()


## Musik in der Pause leiser.
func duck(on: bool) -> void:
	if music_player != null:
		music_player.volume_db = -10.0 if on else 0.0


## Neues Level: gemerkte Zustände vergessen.
func reset() -> void:
	_prev_state.clear()
	_prev_attack.clear()
	_prev_projectiles = 0


## Nach jedem Simulationsschritt: Ereignisse und Zustandswechsel vertonen.
func observe(world: World) -> void:
	for e: Dictionary in world.events:
		var s := event_sound(e)
		if s != &"":
			play(s, 0.0, _pitch(world.tick_count, s))
	for f in world.fighters:
		var s := state_sound(_prev_state.get(f.id, f.state), _prev_attack.get(f.id), f)
		if s != &"":
			# Gegner etwas leiser als Spieler
			play(s, 0.0 if f.team == 0 else -5.0, _pitch(world.tick_count + f.id, s))
		_prev_state[f.id] = f.state
		_prev_attack[f.id] = f.attack
	if world.projectiles.size() > _prev_projectiles:
		play(&"throw", -3.0)
	_prev_projectiles = world.projectiles.size()


## Kleine, aber feste Tonhöhen-Schwankung, damit Wiederholungen nicht nerven.
static func _pitch(seed_value: int, sound: StringName) -> float:
	if sound in [&"coin", &"fanfare", &"go", &"boss_horn", &"super"]:
		return 1.0
	return 1.0 + float((seed_value * 7) % 5 - 2) * 0.03


static func event_sound(e: Dictionary) -> StringName:
	match String(e.get("type", "")):
		"hit":
			return &"hit_heavy" if int(e.get("strength", 0)) >= HEAVY_HITSTOP else &"hit_light"
		"parry":
			return &"parry"
		"super":
			return &"super"
		"block":
			return &"block"
		"ko":
			return &"ko"
		"buff", "reinforce":
			return &"buff"
		"reflect":
			return &"reflect"
		"boss_intro", "boss_phase":
			return &"boss_horn"
		"boss_defeated":
			return &"fanfare"
		"section_clear":
			return &"go"
		"order_done":
			return &"coin"
		"shipped":
			return &"shipped"
		"drop_in":
			return &"thud"
		"band_throw", "team_throw":
			return &"throw"
		"high_five":
			return &"clap"
		"revive":
			return &"revive"
		"arm":
			return &"servo"
		"burst":
			return &"whoosh_big"
		"life_lost":
			return &"life_lost"
		"game_over":
			return &"game_over"
		"continue":
			return &"go"
		"item_pickup":
			return &"blip"
		"item_eat":
			return &"coin"
		"item_break":
			return &"thud"
		"team_hit":
			return &"clap"
		"juggle":
			return &"whoosh"
	return &""


## Geräusch beim Wechsel in einen neuen Zustand (Sprung, Schlag, Landung ...).
static func state_sound(prev: int, prev_attack: AttackData, f: Fighter) -> StringName:
	var was_attacking := prev == Fighter.State.ATTACK or prev == Fighter.State.AIR_ATTACK
	if f.is_attacking() and f.attack != null and (f.attack != prev_attack or not was_attacking):
		return &"whoosh_big" if f.attack.total_frames >= 24 else &"whoosh"
	if f.state == prev:
		return &""
	match f.state:
		Fighter.State.JUMP:
			return &"jump"
		Fighter.State.DODGE:
			return &"dash"
		Fighter.State.LAND:
			return &"land"
		Fighter.State.KNOCKDOWN:
			return &"thud" if prev == Fighter.State.LAUNCHED else &""
	return &""
