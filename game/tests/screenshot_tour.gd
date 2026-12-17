extends Node
## Visual QA tour: boots each screen and a handful of in-level moments, saving PNG
## frames for manual inspection. Run windowed (needs a rendering context):
##   DISPLAY=:0 godot --path game res://tests/screenshot_tour.tscn

## Pass `-- zh` after `--` to run the whole tour in Chinese:
##   xvfb-run -a godot --path game res://tests/screenshot_tour.tscn -- zh
const SHOTS_EN := "/tmp/opencode/shots"
const SHOTS_ZH := "/tmp/opencode/shots_zh"
const INTRO := preload("res://scenes/intro.tscn")
const MENU := preload("res://scenes/main_menu.tscn")
const LEVEL := preload("res://scenes/level_01.tscn")

var SHOTS := SHOTS_EN
var _current: Node


func _ready() -> void:
	var want := "en"
	for arg in OS.get_cmdline_user_args():
		if arg.to_lower() in ["zh", "--zh", "zh_hans"]:
			want = "zh"
	if want == "zh":
		SHOTS = SHOTS_ZH
	DirAccess.make_dir_recursive_absolute(SHOTS)
	Locale.set_locale(want, false)
	await _tour()
	print("tour done")
	get_tree().quit()


func _tour() -> void:
	# ---------------------------------------------------------------- intro ----
	await _boot(INTRO)
	await _wait(0.8)
	await _snap("01_intro_crack")
	await _wait(0.75)
	await _snap("02_intro_collapse")
	await _wait(1.1)
	await _snap("03_intro_logo")
	await _wait(1.0)
	await _snap("04_intro_tagline")
	print("intro shots done, freeing intro")

	# ----------------------------------------------------------------- menu ----
	await _boot(MENU)
	await _wait(0.7)
	await _snap("05_menu")
	var settings := _current.get_node("SettingsPanel")
	settings.open()
	await _wait(0.4)
	await _snap("06_settings")
	settings.close()
	await _wait(0.2)
	var credits := _current.get_node("CreditsPanel")
	credits.open()
	await _wait(0.4)
	await _snap("07_credits")

	# ---------------------------------------------------------------- level ----
	await _boot(LEVEL)
	await _wait(0.7)
	await _snap("08_level_start")

	# hidden spikes shooting up while the player watches from safety
	level().player.global_position = Vector2(262, 288)
	_snap_camera()
	var spikes: PopSpikes = level().get_node("Traps/Trap1")
	spikes.trigger_now()
	await _wait(0.35)
	await _snap("09_spikes")

	# crumble bridge cracking underfoot
	await _boot(LEVEL)
	level().player.global_position = Vector2(846, 250)
	_snap_camera()
	await _wait(0.32)
	await _snap("10_crumble")

	# saw + spring / upper route
	await _boot(LEVEL)
	level().player.global_position = Vector2(1780, 288)
	_snap_camera()
	await _wait(0.45)
	await _snap("11_saw")
	level().player.global_position = Vector2(2216, 288)
	_snap_camera()
	await _wait(0.3)
	await _snap("12_spring")

	# trapdoor + drop block
	await _boot(LEVEL)
	level().player.global_position = Vector2(2430, 224)
	_snap_camera()
	await _wait(0.2)
	await _snap("13_upper_route")
	level().player.global_position = Vector2(2970, 288)
	_snap_camera()
	await _wait(0.86)
	await _snap("14_crusher")

	# real exit door with its EXIT sign
	await _boot(LEVEL)
	level().player.global_position = Vector2(3330, 288)
	_snap_camera()
	await _wait(0.3)
	await _snap("15_exit_door")

	# room clear overlay
	var spikes_final: PopSpikes = level().get_node("Traps/TrapFinal")
	spikes_final.auto_trigger = false
	spikes_final.trigger.set_deferred("monitoring", false)
	var door: ExitDoor = level().get_node("Traps/ExitDoor")
	door._flee_remaining = 0
	door._set_trigger_enabled(true)
	await _wait(0.2)
	level().player.global_position = Vector2(door.global_position.x, 288)
	await _wait(2.6)
	await _snap("16_complete")

	# pause menu (pauses the tree, so do it last)
	await _boot(LEVEL)
	await _wait(0.5)
	level().pause_menu.open()
	await _wait(0.35)
	await _snap("17_pause")

	# live language switch: press the LANGUAGE toggle inside the settings panel
	await _boot(MENU)
	var st := _current.get_node("SettingsPanel")
	st.open()
	await _wait(0.4)
	await _snap("18_settings_before_toggle")
	st.lang_toggle.pressed.emit()
	await _wait(0.45)
	await _snap("19_settings_after_toggle")
	st.close()
	await _wait(0.3)
	await _snap("20_menu_after_toggle")


func level() -> Level:
	return _current as Level


func _boot(scene: PackedScene) -> void:
	print("boot ", scene.resource_path)
	if _current != null and is_instance_valid(_current):
		_current.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	get_tree().paused = false
	_current = scene.instantiate()
	add_child(_current)
	await get_tree().process_frame
	await get_tree().process_frame


func _snap_camera() -> void:
	if _current is Level:
		level().player.camera.snap_to_target()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true).timeout


func _snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := "%s/%s.png" % [SHOTS, name]
	img.save_png(path)
	print("shot ", path, "  ", img.get_size())
