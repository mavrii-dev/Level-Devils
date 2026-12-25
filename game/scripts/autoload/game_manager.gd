extends Node
## GameManager (autoload): persisted settings, best run records, and scene transitions
## with a smooth full-screen fade.

signal settings_changed

var save_path := "user://eclipse.cfg"
const SCENE_INTRO := "res://scenes/intro.tscn"
const SCENE_MENU := "res://scenes/main_menu.tscn"
## Rooms in play order. `title` is the English source string; Locale translates it.
const LEVELS := [
	{"scene": "res://campaign/01.tscn", "title": "A Normal Day"},
	{"scene": "res://campaign/02.tscn", "title": "Nice Landing"},
	{"scene": "res://campaign/03.tscn", "title": "Heads Up"},
	{"scene": "res://campaign/04.tscn", "title": "Run."},
	{"scene": "res://campaign/05.tscn", "title": "Second Thoughts"},
	{"scene": "res://campaign/06.tscn", "title": "Almost There"},
	{"scene": "res://campaign/07.tscn", "title": "Don't Jump"},
	{"scene": "res://campaign/08.tscn", "title": "The Floor Is Listening"},
	{"scene": "res://campaign/09.tscn", "title": "Wrong Way"},
	{"scene": "res://campaign/10.tscn", "title": "Patience"},
	{"scene": "res://campaign/11.tscn", "title": "Muscle Memory"},
	{"scene": "res://campaign/12.tscn", "title": "Domino Effect"},
	{"scene": "res://campaign/13.tscn", "title": "No Safe Place"},
	{"scene": "res://campaign/14.tscn", "title": "One Last Thing"},
	{"scene": "res://campaign/15.tscn", "title": "Bait Fall"},
	{"scene": "res://campaign/16.tscn", "title": "Off Beat"},
	{"scene": "res://campaign/17.tscn", "title": "Echo"},
	{"scene": "res://campaign/18.tscn", "title": "Counterweight"},
	{"scene": "res://campaign/19.tscn", "title": "Last Call"},
	{"scene": "res://campaign/20.tscn", "title": "False Alarm"},
	{"scene": "res://campaign/21.tscn", "title": "Low Profile"},
	{"scene": "res://campaign/22.tscn", "title": "Short Lease"},
	{"scene": "res://campaign/23.tscn", "title": "Vanishing Act"},
	{"scene": "res://campaign/24.tscn", "title": "Thread the Needle"},
	{"scene": "res://campaign/25.tscn", "title": "Hold Your Breath"},
	{"scene": "res://campaign/26.tscn", "title": "Drift"},
	{"scene": "res://campaign/27.tscn", "title": "Hot Feet"},
	{"scene": "res://campaign/28.tscn", "title": "Duck Twice"},
	{"scene": "res://campaign/29.tscn", "title": "Catch Me"},
	{"scene": "res://campaign/30.tscn", "title": "The Gatekeeper"},
]
const SKINS := ["Ink","Berry","Lagoon","Moss","Grape","Cherry","Night","Cobalt","Plum","Ember","Mint","Rose","Glacier"]
const COLORS := ["000000","ac1251","007882","276528","6c2fa1","be1921","242055","0746af","711456","ab3306","087553","aa195d","284383"]
const PRICES := [0,2,2,2,4,4,4,6,6,6,8,8,8]
var wallet := 0
var skin := 0
var owned := [0]
var coins := {}
var secrets := {}

func dress(id: int) -> ShaderMaterial:
	if id == 0: return null
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/skin.gdshader")
	mat.set_shader_parameter("cloth",Color(COLORS[id]))
	mat.set_shader_parameter("style",id)
	return mat

func equip(id: int) -> bool:
	if id < 0 or id >= SKINS.size(): return false
	if id not in owned:
		if wallet < PRICES[id]: return false
		wallet -= PRICES[id]
		owned.append(id)
	skin = id
	save_settings()
	return true

func collect(room: int, slot: int) -> bool:
	var mask := int(coins.get(room,0))
	if mask & (1 << slot): return false
	coins[room] = mask | (1 << slot)
	wallet += 1
	save_settings()
	return true

func reset_rewards() -> void:
	wallet = 0
	skin = 0
	owned = [0]
	coins.clear()
	secrets.clear()

var lifetime_deaths := 0
const FADE_COLOR := Color("6b1606")

var music_volume := 0.8
var sfx_volume := 0.9
var screen_shake := true
var fullscreen := false
## UI language code ("en", "zh"); the Locale autoload owns the table itself.
var locale := "en"

## Independent fastest time and lowest death count for each cleared room.
var records := {}

var _fade_layer: CanvasLayer
var _fade_rect: ColorRect
var _transitioning := false
var _fade_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_overlay()
	load_settings()
	if OS.has_feature("mobile") and DisplayServer.get_name() != "headless":
		# Keep the screen awake while the player is stuck on a trap.
		DisplayServer.screen_set_keep_on(true)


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
	if cfg.load(save_path) == OK or cfg.load("user://baitfall_settings.cfg") == OK:
		music_volume = clampf(float(cfg.get_value("settings", "music_volume", music_volume)), 0.0, 1.0)
		sfx_volume = clampf(float(cfg.get_value("settings", "sfx_volume", sfx_volume)), 0.0, 1.0)
		screen_shake = bool(cfg.get_value("settings", "screen_shake", screen_shake))
		fullscreen = bool(cfg.get_value("settings", "fullscreen", fullscreen))
		locale = String(cfg.get_value("settings", "locale", locale))
		if cfg.has_section("campaign"):
			lifetime_deaths = int(cfg.get_value("campaign", "deaths", 0))
			records = _read_records(cfg)
			wallet = cfg.get_value("rewards","wallet",0)
			coins = cfg.get_value("rewards","coins",{})
			owned = cfg.get_value("rewards","owned",[0])
			skin = cfg.get_value("rewards","skin",0)
			secrets = cfg.get_value("rewards","secrets",{})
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
	cfg.set_value("campaign", "deaths", lifetime_deaths)
	for key in ["wallet","coins","owned","skin","secrets"]:
		cfg.set_value("rewards",key,get(key))
	if cfg.save(save_path) != OK:
		push_warning("Could not save campaign")


func _apply_settings() -> void:
	AudioManager.set_volumes(music_volume, sfx_volume)
	if DisplayServer.get_name() == "headless" or not OS.has_feature("pc"):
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
	if level_number in [31,32]: return "res://campaign/%d.tscn" % level_number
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
	var first := not records.has(level_number)
	var fastest := first or seconds < best_time_for(level_number)
	if fastest or deaths < best_deaths_for(level_number):
		records[level_number] = {
			"deaths": deaths if first else mini(deaths, best_deaths_for(level_number)),
			"time": seconds if fastest else best_time_for(level_number),
		}
		save_settings()
		return true
	return false


func continue_room() -> int:
	for n in range(1, level_count()+1):
		if not has_record(n):
			return n
	return level_count()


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
func change_scene(path: String, duration := 0.16, cleared_room := 0) -> void:
	if _transitioning:
		return
	_transitioning = true
	get_tree().paused = false
	await fade_out(duration)
	if has_next_level(cleared_room):
		var map := preload("res://scripts/UI/room_map.gd").new()
		_fade_layer.add_child(map)
		map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		await map.advance(cleared_room)
		map.queue_free()
	var err := get_tree().change_scene_to_file(path)
	if err != OK:
		push_error("GameManager: failed to change scene to %s (error %d)" % [path, err])
	await get_tree().process_frame
	await get_tree().process_frame
	await fade_in(duration)
	_transitioning = false

## a comment