extends Node
## AudioManager (autoload): pooled SFX playback + crossfading music.
## All sounds are original and synthesized under game/tools/audio/generate_audio.py.

const SFX_DIR := "res://assets/audio/sfx/"
const MUSIC_DIR := "res://assets/audio/music/"

const SFX_NAMES: Array[String] = [
	"jump", "land", "death", "trap_click", "pop_spikes", "crumble_crack", "crumble_fall",
	"trapdoor_open", "block_slam", "spring", "door_taunt", "door_dash", "door_open",
	"checkpoint", "coin", "complete", "ui_move", "ui_select", "ui_back", "intro_fall",
	"intro_title", "respawn",
]

## Per-sound trim so the mix stays balanced.
const SFX_TRIM_DB := {
	"jump": -3.0,
	"land": 2.0,
	"death": 0.0,
	"trap_click": -2.0,
	"pop_spikes": 0.0,
	"crumble_crack": 1.0,
	"crumble_fall": -2.0,
	"trapdoor_open": 1.0,
	"block_slam": 2.0,
	"spring": -1.0,
	"door_taunt": 0.0,
	"door_dash": -1.0,
	"door_open": 0.0,
	"checkpoint": -1.0,
	"coin": -2.0,
	"complete": 1.0,
	"ui_move": 2.0,
	"ui_select": 1.0,
	"ui_back": 0.0,
	"intro_fall": -1.0,
	"intro_title": 2.0,
	"respawn": 1.0,
}

const MUSIC_GAIN_DB := {
	"menu_theme": -5.0,
	"level_theme": -8.0,
}

const POOL_SIZE := 16

var _sfx_cache: Dictionary = {}
var _music_cache: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _pool_index := 0
var _music_players: Array[AudioStreamPlayer] = []
var _active_music := 0
var _current_music := ""
var _music_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_bus("Music")
	_ensure_bus("SFX")
	for sfx_name in SFX_NAMES:
		var path: String = SFX_DIR + sfx_name + ".wav"
		if ResourceLoader.exists(path):
			_sfx_cache[sfx_name] = load(path)
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.bus = &"SFX"
		add_child(p)
		_pool.append(p)
	for i in 2:
		var mp := AudioStreamPlayer.new()
		mp.bus = &"Music"
		mp.volume_db = -60.0
		add_child(mp)
		_music_players.append(mp)


func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) != -1:
		return
	AudioServer.add_bus()
	var idx := AudioServer.bus_count - 1
	AudioServer.set_bus_name(idx, bus_name)
	AudioServer.set_bus_send(idx, &"Master")


func set_volumes(music_linear: float, sfx_linear: float) -> void:
	var mi := AudioServer.get_bus_index("Music")
	var si := AudioServer.get_bus_index("SFX")
	if mi != -1:
		AudioServer.set_bus_volume_db(mi, linear_to_db(maxf(music_linear, 0.0001)))
		AudioServer.set_bus_mute(mi, music_linear <= 0.001)
	if si != -1:
		AudioServer.set_bus_volume_db(si, linear_to_db(maxf(sfx_linear, 0.0001)))
		AudioServer.set_bus_mute(si, sfx_linear <= 0.001)


func has_sfx(sfx_name: String) -> bool:
	return _sfx_cache.has(sfx_name)


## Play a sound effect. pitch_jitter adds subtle variation (fraction of pitch).
func play_sfx(sfx_name: String, pitch_jitter := 0.05, volume_db := 0.0) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if not _sfx_cache.has(sfx_name):
		return
	var player: AudioStreamPlayer = null
	for i in POOL_SIZE:
		var idx := (_pool_index + i) % POOL_SIZE
		if not _pool[idx].playing:
			player = _pool[idx]
			_pool_index = (idx + 1) % POOL_SIZE
			break
	if player == null:
		player = _pool[_pool_index]
		_pool_index = (_pool_index + 1) % POOL_SIZE
	player.stream = _sfx_cache[sfx_name]
	player.volume_db = volume_db + float(SFX_TRIM_DB.get(sfx_name, 0.0))
	player.pitch_scale = maxf(0.2, 1.0 + randf_range(-pitch_jitter, pitch_jitter))
	player.play()


## Crossfade to a looping music track ("menu_theme", "level_theme").
func play_music(track: String, fade_time := 0.8) -> void:
	if DisplayServer.get_name() == "headless":
		_current_music = track
		return
	if track == _current_music:
		return
	if not _music_cache.has(track):
		var path: String = MUSIC_DIR + track + ".ogg"
		if not ResourceLoader.exists(path):
			return
		var stream: AudioStream = load(path)
		if stream is AudioStreamOggVorbis:
			(stream as AudioStreamOggVorbis).loop = true
		elif stream is AudioStreamWAV and stream is AudioStreamWAV:
			(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
		_music_cache[track] = stream
	_current_music = track
	var old := _music_players[_active_music]
	_active_music = 1 - _active_music
	var cur := _music_players[_active_music]
	if _music_tween and _music_tween.is_valid():
		_music_tween.kill()
	_music_tween = create_tween().set_parallel(true)
	if old.playing:
		_music_tween.tween_property(old, "volume_db", -60.0, fade_time)
		_music_tween.tween_callback(old.stop).set_delay(fade_time + 0.05)
	cur.stream = _music_cache[track]
	cur.volume_db = -45.0
	cur.play()
	var gain: float = float(MUSIC_GAIN_DB.get(track, -6.0))
	_music_tween.tween_property(cur, "volume_db", gain, fade_time).set_trans(Tween.TRANS_SINE)


func stop_music(fade_time := 0.5) -> void:
	_current_music = ""
	if _music_tween and _music_tween.is_valid():
		_music_tween.kill()
	var any_playing := false
	for mp in _music_players:
		if mp.playing:
			any_playing = true
	if not any_playing:
		return
	_music_tween = create_tween().set_parallel(true)
	for mp in _music_players:
		if mp.playing:
			_music_tween.tween_property(mp, "volume_db", -60.0, fade_time)
			_music_tween.tween_callback(mp.stop).set_delay(fade_time + 0.05)


func current_music() -> String:
	return _current_music
