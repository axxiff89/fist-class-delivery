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
## Sprecher mit Brabbel-Silben (voice_<wer>_0..2).
const SPEAKERS: Array[StringName] = [&"hilde", &"bruno", &"dex", &"fritz", &"gerda"]
const SYLLABLES := 3
const VOICES := 12
## Gleicher Effekt höchstens so oft gleichzeitig (sonst wird es Matsch).
const MAX_SAME := 2
## Silben einer Sprechblase: so viele Frames auseinander, höchstens so viele.
const SYLLABLE_FRAMES := 6
const MAX_SYLLABLES := 14
## Überblenden zwischen Musikstücken (Sekunden).
const MUSIC_FADE := 0.6
## Wichtige Effekte verdrängen beim Stimmenklau nie unwichtige zuerst.
const PRIORITY := {
	&"ko": 3, &"super": 3, &"fanfare": 3, &"boss_horn": 3, &"game_over": 3, &"life_lost": 3,
	&"hit_heavy": 2, &"parry": 2, &"revive": 2, &"coin": 2, &"go": 2, &"shipped": 2,
	&"whoosh": 0, &"land": 0, &"jump": 0, &"dash": 0, &"blip": 0,
}
## Derselbe Effekt höchstens alle n Frames, damit sich nichts aufstapelt.
const REPEAT_FRAMES := 3
## Ab diesem Hitstop klingt ein Treffer schwer.
const HEAVY_HITSTOP := 7
const MUSIC_BUS := &"Music"
const SFX_BUS := &"SFX"
const VOICE_BUS := &"Voice"

var streams: Dictionary = {}
var current_music: StringName = &""
var music_player: AudioStreamPlayer
## Zweiter Musik-Spieler fürs Überblenden.
var _music_old: AudioStreamPlayer
var _music_tween: Tween
var _ducked := false
## Gesprochene Silben, die noch kommen: [{frame, sound, pitch}]
var _speech: Array[Dictionary] = []
var speaking: StringName = &""
var _voice_player: AudioStreamPlayer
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
	setup_buses()
	music_player = AudioStreamPlayer.new()
	music_player.bus = MUSIC_BUS
	add_child(music_player)
	_music_old = AudioStreamPlayer.new()
	_music_old.bus = MUSIC_BUS
	add_child(_music_old)
	_voice_player = AudioStreamPlayer.new()
	_voice_player.bus = VOICE_BUS
	add_child(_voice_player)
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
		_music_old.stop()
		_voice_player.stop()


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
	for who in SPEAKERS:
		for i in SYLLABLES:
			var key := StringName("voice_%s_%d" % [who, i])
			streams[key] = load("res://assets/sounds/%s.wav" % key)


## Mischpult: Musik, Effekte und Stimmen auf eigenen Kanälen. Die Musik geht
## kurz zurück, wenn Effekte laut werden (Sidechain), und auf der Summe sitzt
## ein Limiter, damit viele Treffer auf einmal nicht übersteuern.
static func setup_buses() -> void:
	var music := _ensure_bus(MUSIC_BUS)
	_ensure_bus(SFX_BUS)
	_ensure_bus(VOICE_BUS)
	if AudioServer.get_bus_effect_count(music) == 0:
		var duck_fx := AudioEffectCompressor.new()
		duck_fx.sidechain = SFX_BUS
		duck_fx.threshold = -22.0
		duck_fx.ratio = 3.0
		duck_fx.attack_us = 5000.0
		duck_fx.release_ms = 260.0
		AudioServer.add_bus_effect(music, duck_fx)
	var master := AudioServer.get_bus_index(&"Master")
	if AudioServer.get_bus_effect_count(master) == 0:
		var limiter := AudioEffectHardLimiter.new()
		limiter.ceiling_db = -0.5
		limiter.pre_gain_db = 0.0
		AudioServer.add_bus_effect(master, limiter)


static func _ensure_bus(bus_name: StringName) -> int:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		AudioServer.add_bus()
		idx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, bus_name)
		AudioServer.set_bus_send(idx, &"Master")
	return idx


## Lautstärken in Prozent (0 = stumm).
func set_volumes(music_percent: int, sfx_percent: int, voice_percent: int = 100) -> void:
	for pair in [[MUSIC_BUS, music_percent], [SFX_BUS, sfx_percent], [VOICE_BUS, voice_percent]]:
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
	var p := _pick_player(sound)
	if p == null:
		return
	p.stream = streams[sound]
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.set_meta(&"sound", sound)
	p.play()


## Freie Stimme suchen. Sind alle belegt, die älteste mit der niedrigsten
## Wichtigkeit nehmen. Läuft derselbe Effekt schon MAX_SAME-mal, den ältesten
## davon neu starten statt noch einen obendrauf zu legen.
func _pick_player(sound: StringName) -> AudioStreamPlayer:
	var same: Array[AudioStreamPlayer] = []
	var free_p: AudioStreamPlayer = null
	var victim: AudioStreamPlayer = null
	var victim_score := INF
	for i in _players.size():
		var p := _players[(_next_voice + i) % _players.size()]
		if not p.playing:
			if free_p == null:
				free_p = p
			continue
		if p.get_meta(&"sound", &"") == sound:
			same.append(p)
		var prio: int = PRIORITY.get(p.get_meta(&"sound", &""), 1)
		var score := prio * 100.0 - p.get_playback_position() * 10.0
		if score < victim_score:
			victim_score = score
			victim = p
	_next_voice = (_next_voice + 1) % _players.size()
	if same.size() >= MAX_SAME:
		var oldest := same[0]
		for p in same:
			if p.get_playback_position() > oldest.get_playback_position():
				oldest = p
		return oldest
	if free_p != null:
		return free_p
	if victim != null and int(PRIORITY.get(victim.get_meta(&"sound", &""), 1)) > int(PRIORITY.get(sound, 1)):
		return null  # alles Wichtigere läuft gerade, dieser Effekt fällt weg
	return victim


func play_music(track: StringName) -> void:
	if track == current_music:
		return
	current_music = track
	if music_player == null or _silent:
		return
	if _music_tween != null:
		_music_tween.kill()
	# Altes Stück ausblenden, neues einblenden.
	var old := music_player
	music_player = _music_old
	_music_old = old
	music_player.stop()
	_music_tween = create_tween().set_parallel(true)
	if _music_old.playing:
		_music_tween.tween_property(_music_old, "volume_db", -40.0, MUSIC_FADE)
		_music_tween.chain().tween_callback(_music_old.stop)
	if track == &"":
		return
	music_player.stream = streams.get(StringName("music_" + track))
	if music_player.stream != null:
		music_player.volume_db = -30.0
		music_player.play()
		_music_tween.tween_property(music_player, "volume_db", _music_level(), MUSIC_FADE)


func _music_level() -> float:
	return -10.0 if _ducked else 0.0


## Musik in der Pause leiser.
func duck(on: bool) -> void:
	if on == _ducked:
		return
	_ducked = on
	if music_player != null and (_music_tween == null or not _music_tween.is_running()):
		music_player.volume_db = _music_level()


## Brabbel-Stimme zu einer Sprechblase: Silben des Sprechers in wechselnder
## Tonhöhe, ungefähr so lang wie der Text. Ein neuer Satz unterbricht den alten.
func say(who: StringName, text: String) -> void:
	if not who in SPEAKERS:
		return
	_speech.clear()
	speaking = who
	played.append(StringName("voice_" + who))
	if played.size() > 64:
		played.remove_at(0)
	var count := clampi(text.length() / 5, 2, MAX_SYLLABLES)
	var h := absi(hash(text))
	var frame := Engine.get_physics_frames()
	for i in count:
		var pick := (h >> (i % 20)) % 7
		var sound := StringName("voice_%s_%d" % [who, pick % SYLLABLES])
		# Satzmelodie: leicht fallend, Fragen und Ausrufe gehen am Ende hoch.
		var pitch := 1.0 + float(pick - 3) * 0.035 - float(i) / count * 0.06
		if i == count - 1 and (text.ends_with("?") or text.ends_with("!")):
			pitch += 0.12
		_speech.append({"frame": frame + i * SYLLABLE_FRAMES + (pick % 2), "sound": sound, "pitch": pitch})


func stop_speech() -> void:
	_speech.clear()
	speaking = &""


func _physics_process(_delta: float) -> void:
	if _speech.is_empty():
		return
	var frame := Engine.get_physics_frames()
	while not _speech.is_empty() and int(_speech[0].frame) <= frame:
		var syl: Dictionary = _speech.pop_front()
		if not _silent and _voice_player != null:
			_voice_player.stream = streams.get(syl.sound)
			_voice_player.pitch_scale = syl.pitch
			_voice_player.play()
	if _speech.is_empty():
		speaking = &""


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
