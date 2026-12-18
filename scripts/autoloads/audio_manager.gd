extends Node

## Autoload singleton managing Master, Music, and SFX buses,
## event-based SFX playback with direct-disk WAV/OGG loading and silent fallback,
## and adaptive music state crossfading (village, exploration, combat, level_complete).

@export var music_crossfade_duration: float = 1.2
@export var combat_music_timeout: float = 4.0

var _sfx_cache: Dictionary = {}
var _music_cache: Dictionary = {}
var _warned_audio: Dictionary = {}

var _sfx_players: Array[AudioStreamPlayer] = []
const MAX_SFX_PLAYERS: int = 8

var _music_player_a: AudioStreamPlayer
var _music_player_b: AudioStreamPlayer
var _active_music_player: AudioStreamPlayer
var _current_music_state: String = ""
var _base_exploration_state: String = "exploration"
var _base_prefix: String = ""
var _boss_mode: bool = false
var _current_prefix: String = ""
var _combat_timer: float = 0.0
var _crossfade_tween: Tween = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_buses()
	_setup_players()
	apply_saved_volumes()

func _setup_buses() -> void:
	if AudioServer.get_bus_index("Music") == -1:
		var idx = AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, "Music")
		AudioServer.set_bus_send(idx, "Master")
	if AudioServer.get_bus_index("SFX") == -1:
		var idx = AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, "SFX")
		AudioServer.set_bus_send(idx, "Master")

func _setup_players() -> void:
	for i in range(MAX_SFX_PLAYERS):
		var p := AudioStreamPlayer.new()
		p.name = "SFXPlayer_%d" % i
		p.bus = "SFX"
		add_child(p)
		_sfx_players.append(p)
	
	_music_player_a = AudioStreamPlayer.new()
	_music_player_a.name = "MusicPlayerA"
	_music_player_a.bus = "Music"
	add_child(_music_player_a)
	
	_music_player_b = AudioStreamPlayer.new()
	_music_player_b.name = "MusicPlayerB"
	_music_player_b.bus = "Music"
	add_child(_music_player_b)
	
	_active_music_player = _music_player_a

func apply_saved_volumes() -> void:
	set_music_volume(GameState.music_volume if "music_volume" in GameState else 0.8)
	set_sfx_volume(GameState.sfx_volume if "sfx_volume" in GameState else 0.85)

func set_music_volume(linear_val: float) -> void:
	var clamped := clampf(linear_val, 0.0, 1.0)
	var idx := AudioServer.get_bus_index("Music")
	if idx != -1:
		AudioServer.set_bus_mute(idx, clamped <= 0.001)
		AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(0.001, clamped)))

func set_sfx_volume(linear_val: float) -> void:
	var clamped := clampf(linear_val, 0.0, 1.0)
	var idx := AudioServer.get_bus_index("SFX")
	if idx != -1:
		AudioServer.set_bus_mute(idx, clamped <= 0.001)
		AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(0.001, clamped)))

func _process(delta: float) -> void:
	if _combat_timer > 0.0:
		_combat_timer -= delta
		if _combat_timer <= 0.0 and _current_music_state == "combat":
			set_music_state(_base_exploration_state, _base_prefix)

## Event-based SFX playback: looks up res://assets/audio/sfx/<event_name>.ogg or .wav.
## If missing, skips silently without errors.
func play_sfx(event_name: String, pitch_variance: float = 0.05) -> void:
	if event_name.is_empty():
		return
	var stream: AudioStream = _load_sfx_stream(event_name)
	if stream == null:
		return
	
	var player: AudioStreamPlayer = null
	for p in _sfx_players:
		if not p.playing:
			player = p
			break
	if player == null:
		player = _sfx_players[0]
	
	player.stream = stream
	player.pitch_scale = randf_range(1.0 - pitch_variance, 1.0 + pitch_variance) if pitch_variance > 0.0 else 1.0
	player.play()

## Plays an SFX at an exact pitch (used for rising "streak" sounds)
func play_sfx_pitch(event_name: String, pitch: float, volume_db: float = 0.0) -> void:
	var stream: AudioStream = _load_sfx_stream(event_name)
	if stream == null:
		return
	var player: AudioStreamPlayer = null
	for p in _sfx_players:
		if not p.playing:
			player = p
			break
	if player == null:
		player = _sfx_players[0]
	player.stream = stream
	player.pitch_scale = pitch
	player.volume_db = volume_db
	player.play()
	# reset volume for the next normal play_sfx on this player
	player.finished.connect(func(): player.volume_db = 0.0, CONNECT_ONE_SHOT)

## Adaptive music state switch ("village", "exploration", "combat", "level_complete").
## Looks for res://assets/audio/music/<level>_<state>.ogg/.wav or res://assets/audio/music/<state>.ogg/.wav.
## If missing, fades out smoothly to silence.
func set_music_state(state: String, level_prefix: String = "") -> void:
	if state in ["village", "exploration", "menu"]:
		_base_exploration_state = state
		_base_prefix = level_prefix
	elif level_prefix.is_empty() and state == "combat":
		level_prefix = _base_prefix
	if state == _current_music_state and level_prefix == _current_prefix:
		return
	_current_music_state = state
	_current_prefix = level_prefix
	
	var stream: AudioStream = null
	if not level_prefix.is_empty():
		stream = _load_music_stream("%s_%s" % [level_prefix, state])
	if stream == null:
		stream = _load_music_stream(state)
	
	var next_player: AudioStreamPlayer = _music_player_b if _active_music_player == _music_player_a else _music_player_a
	var prev_player: AudioStreamPlayer = _active_music_player
	_active_music_player = next_player
	
	if _crossfade_tween and _crossfade_tween.is_valid():
		_crossfade_tween.kill()
		_crossfade_tween = null
	
	if stream == null and not prev_player.playing:
		next_player.stop()
		return
	
	_crossfade_tween = create_tween()
	_crossfade_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	
	if stream != null:
		next_player.stream = stream
		next_player.volume_db = -40.0
		next_player.play()
		_crossfade_tween.parallel().tween_property(next_player, "volume_db", 0.0, music_crossfade_duration)
	else:
		next_player.stop()
	
	if prev_player.playing:
		_crossfade_tween.parallel().tween_property(prev_player, "volume_db", -40.0, music_crossfade_duration)
		_crossfade_tween.tween_callback(prev_player.stop)

func notify_combat() -> void:
	if _boss_mode:
		return
	_combat_timer = combat_music_timeout
	if _current_music_state != "level_complete":
		set_music_state("combat")

func _load_sfx_stream(event_name: String) -> AudioStream:
	if _sfx_cache.has(event_name):
		return _sfx_cache[event_name]
	var candidates: Array[String] = [
		"res://assets/audio/sfx/%s.ogg" % event_name,
		"res://assets/audio/sfx/%s.wav" % event_name,
	]
	for path in candidates:
		var s := _load_audio_file_safe(path)
		if s != null:
			_sfx_cache[event_name] = s
			return s
	_sfx_cache[event_name] = null
	return null

func _load_music_stream(track_name: String) -> AudioStream:
	if _music_cache.has(track_name):
		return _music_cache[track_name]
	var candidates: Array[String] = [
		"res://assets/audio/music/%s.ogg" % track_name,
		"res://assets/audio/music/%s.wav" % track_name,
	]
	for path in candidates:
		var s := _load_audio_file_safe(path)
		if s != null:
			# Music always loops seamlessly
			if s is AudioStreamOggVorbis:
				(s as AudioStreamOggVorbis).loop = true
			elif s is AudioStreamWAV:
				var w := s as AudioStreamWAV
				w.loop_mode = AudioStreamWAV.LOOP_FORWARD
				w.loop_begin = 0
				w.loop_end = w.data.size() / 2
			_music_cache[track_name] = s
			return s
	_music_cache[track_name] = null
	return null

func _load_audio_file_safe(res_path: String) -> AudioStream:
	var global_path: String = ProjectSettings.globalize_path(res_path)
	if res_path.ends_with(".wav") and (FileAccess.file_exists(res_path) or FileAccess.file_exists(global_path)):
		var s := AudioStreamWAV.load_from_file(global_path)
		if s != null:
			return s
	if res_path.ends_with(".ogg") and (FileAccess.file_exists(res_path) or FileAccess.file_exists(global_path)):
		var s := AudioStreamOggVorbis.load_from_file(global_path)
		if s != null:
			return s
	if ResourceLoader.exists(res_path):
		return load(res_path) as AudioStream
	return null


## Boss fight: hold the boss track until the fight ends
func set_boss_music(on: bool) -> void:
	_boss_mode = on
	if on:
		_combat_timer = 0.0
		set_music_state("boss")
	else:
		set_music_state(_base_exploration_state, _base_prefix)
