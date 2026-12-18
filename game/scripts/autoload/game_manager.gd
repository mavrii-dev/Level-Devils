extends Node
## GameManager (autoload): persisted settings, best run records, and scene transitions
## with a smooth full-screen fade.

signal settings_changed

const SETTINGS_PATH := "user://baitfall_settings.cfg"
const SCENE_INTRO := "res://scenes/intro.tscn"
const SCENE_MENU := "res://scenes/main_menu.tscn"
## Rooms in play order. `title` is the English source string; Locale translates it.
const LEVELS := [
	{"scene": "res://scenes/level_01.tscn", "title": "House Rules"},
	{"scene": "res://scenes/level_02.tscn", "title": "Second Thoughts"},
	{"scene": "res://scenes/level_03.tscn", "title": "Bad Habits"},
	{"scene": "res://scenes/level_04.tscn", "title": "The House Always Wins"},
	{"scene": "res://scenes/level_05.tscn", "title": "No Way Out"},
]

const FADE_COLOR := Color("2a0800")

var music_volume := 0.8
var sfx_volume := 0.9
var screen_shake := true
var fullscreen := false
## UI language code ("en", "zh"); the Locale autoload owns the table itself.
var locale := "en"

## Best run per room, keyed by room number: fewer deaths wins, then faster time.
var records := {}

var _fade_layer: CanvasLayer
var _fade_rect: ColorRect
var _transitioning := false
var _fade_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_overlay()
	load_settings()


func _build_overlay() -> void:
	_fade_layer = CanvasLayer.new()
	_fade_layer.name = "FadeLayer"
	_fade_layer.layer = 128
	_fade_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_fade_layer)
	_fade_rect = ColorRect.new()
	_fade_rect.name = "Fade"
	_fade_rect.color = FADE_COLOR
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.modulate = Color(1, 1, 1, 0)
	_fade_layer.add_child(_fade_rect)


# ---------------------------------------------------------------- settings ----
func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		music_volume = clampf(float(cfg.get_value("settings", "music_volume", music_volume)), 0.0, 1.0)
		sfx_volume = clampf(float(cfg.get_value("settings", "sfx_volume", sfx_volume)), 0.0, 1.0)
		screen_shake = bool(cfg.get_value("settings", "screen_shake", screen_shake))
		fullscreen = bool(cfg.get_value("settings", "fullscreen", fullscreen))
		locale = String(cfg.get_value("settings", "locale", locale))
		records = _read_records(cfg)
	_apply_settings()


## Read per-room records from a config, migrating a Room 01-only save from before
## Room 02 existed (`best_deaths` / `best_time`) into Room 01's record.
func _read_records(cfg: ConfigFile) -> Dictionary:
	var out := {}
	for level_number in range(1, LEVELS.size() + 1):
		var prefix := "level_%d_" % level_number
		if cfg.has_section_key("records", prefix + "deaths"):
			out[level_number] = {
				"deaths": int(cfg.get_value("records", prefix + "deaths", 0)),
				"time": float(cfg.get_value("records", prefix + "time", 0.0)),
			}
	if not out.has(1) and cfg.has_section_key("records", "best_deaths"):
		var legacy_deaths := int(cfg.get_value("records", "best_deaths", -1))
		if legacy_deaths >= 0:
			out[1] = {
				"deaths": legacy_deaths,
				"time": float(cfg.get_value("records", "best_time", 0.0)),
			}
	return out


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("settings", "music_volume", music_volume)
	cfg.set_value("settings", "sfx_volume", sfx_volume)
	cfg.set_value("settings", "screen_shake", screen_shake)
	cfg.set_value("settings", "fullscreen", fullscreen)
	cfg.set_value("settings", "locale", locale)
	for level_number in records.keys():
		var prefix := "level_%d_" % int(level_number)
		var rec: Dictionary = records[level_number]
		cfg.set_value("records", prefix + "deaths", int(rec["deaths"]))
		cfg.set_value("records", prefix + "time", float(rec["time"]))
	cfg.save(SETTINGS_PATH)


func _apply_settings() -> void:
	AudioManager.set_volumes(music_volume, sfx_volume)
	if DisplayServer.get_name() == "headless":
		return
	var want := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != want:
		DisplayServer.window_set_mode(want)


func set_music_volume(v: float) -> void:
	music_volume = clampf(v, 0.0, 1.0)
	AudioManager.set_volumes(music_volume, sfx_volume)
	settings_changed.emit()


func set_sfx_volume(v: float) -> void:
	sfx_volume = clampf(v, 0.0, 1.0)
	AudioManager.set_volumes(music_volume, sfx_volume)
	settings_changed.emit()


func set_screen_shake(enabled: bool) -> void:
	screen_shake = enabled
	settings_changed.emit()


func set_locale(code: String) -> void:
	locale = code
	settings_changed.emit()


func set_fullscreen(enabled: bool) -> void:
	fullscreen = enabled
	_apply_settings()
	settings_changed.emit()


# ------------------------------------------------------------------ rooms ----
func level_count() -> int:
	return LEVELS.size()


func level_scene(level_number: int) -> String:
	if level_number < 1 or level_number > LEVELS.size():
		return ""
	return String(LEVELS[level_number - 1]["scene"])


func level_title(level_number: int) -> String:
	if level_number < 1 or level_number > LEVELS.size():
		return ""
	return String(LEVELS[level_number - 1]["title"])


func has_next_level(level_number: int) -> bool:
	return level_number >= 1 and level_number < LEVELS.size()


func has_record(level_number: int) -> bool:
	return records.has(level_number)


func best_deaths_for(level_number: int) -> int:
	if not records.has(level_number):
		return -1
	return int(records[level_number]["deaths"])


func best_time_for(level_number: int) -> float:
	if not records.has(level_number):
		return 0.0
	return float(records[level_number]["time"])


func rooms_cleared() -> int:
	return records.size()


## Record a finished run for a room. Returns true when it beats the stored best.
func submit_result(level_number: int, deaths: int, seconds: float) -> bool:
	var is_best := not records.has(level_number)
	if not is_best:
		var prev: Dictionary = records[level_number]
		is_best = deaths < int(prev["deaths"]) or (deaths == int(prev["deaths"]) and seconds < float(prev["time"]))
	if is_best:
		records[level_number] = {"deaths": deaths, "time": seconds}
		save_settings()
	return is_best


# -------------------------------------------------------------- transitions ----
func is_transitioning() -> bool:
	return _transitioning


func fade_out(duration := 0.3) -> void:
	if _fade_tween and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_layer.visible = true
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	_fade_tween = create_tween()
	_fade_tween.tween_property(_fade_rect, "modulate:a", 1.0, maxf(duration, 0.01))
	await _fade_tween.finished


func fade_in(duration := 0.3) -> void:
	if _fade_tween and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_layer.visible = true
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	_fade_tween = create_tween()
	_fade_tween.tween_property(_fade_rect, "modulate:a", 0.0, maxf(duration, 0.01))
	await _fade_tween.finished
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_layer.visible = false


## Fade to black, switch scenes, fade back in. Safe to call from UI callbacks.
func change_scene(path: String, duration := 0.28) -> void:
	if _transitioning:
		return
	_transitioning = true
	get_tree().paused = false
	await fade_out(duration)
	var err := get_tree().change_scene_to_file(path)
	if err != OK:
		push_error("GameManager: failed to change scene to %s (error %d)" % [path, err])
	await get_tree().process_frame
	await get_tree().process_frame
	await fade_in(duration)
	_transitioning = false

## a comment