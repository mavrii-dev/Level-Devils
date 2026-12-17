extends Node
## GameManager (autoload): persisted settings, best run records, and scene transitions
## with a smooth full-screen fade.

signal settings_changed

const SETTINGS_PATH := "user://baitfall_settings.cfg"
const SCENE_INTRO := "res://scenes/intro.tscn"
const SCENE_MENU := "res://scenes/main_menu.tscn"
const SCENE_LEVEL := "res://scenes/level_01.tscn"

const FADE_COLOR := Color("2a0800")

var music_volume := 0.8
var sfx_volume := 0.9
var screen_shake := true
var fullscreen := false
## UI language code ("en", "zh"); the Locale autoload owns the table itself.
var locale := "en"

## Best run for the level: fewer deaths wins, then faster time.
var best_deaths := -1
var best_time := 0.0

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
		best_deaths = int(cfg.get_value("records", "best_deaths", best_deaths))
		best_time = float(cfg.get_value("records", "best_time", best_time))
	_apply_settings()


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("settings", "music_volume", music_volume)
	cfg.set_value("settings", "sfx_volume", sfx_volume)
	cfg.set_value("settings", "screen_shake", screen_shake)
	cfg.set_value("settings", "fullscreen", fullscreen)
	cfg.set_value("settings", "locale", locale)
	cfg.set_value("records", "best_deaths", best_deaths)
	cfg.set_value("records", "best_time", best_time)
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


## Record a finished run. Returns true when it beats the stored best.
func submit_result(deaths: int, seconds: float) -> bool:
	var is_best := best_deaths < 0 or deaths < best_deaths or (deaths == best_deaths and seconds < best_time)
	if is_best:
		best_deaths = deaths
		best_time = seconds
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