extends Node
## UI-only visual QA: intro frames, main menu, settings and credits.
##   DISPLAY=:0 godot --path game res://tests/screenshot_ui.tscn

const SHOTS := "/tmp/opencode/shots"

var _current: Node


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(SHOTS)

	await _boot("res://scenes/intro.tscn")
	await _wait(0.95)
	await _snap("u1_intro_crack")
	await _wait(1.15)
	await _snap("u2_intro_logo")
	await _wait(1.0)
	await _snap("u3_intro_tagline")

	_free_current()
	await _boot("res://scenes/main_menu.tscn")
	await _wait(0.5)
	await _snap("u4_menu")

	var menu := _current
	menu.settings_panel.open()
	await _wait(0.3)
	await _snap("u5_settings")
	menu.settings_panel.close()
	menu.credits_panel.open()
	await _wait(0.3)
	await _snap("u6_credits")
	menu.credits_panel.close()

	print("ui shots done")
	get_tree().quit()


func _boot(path: String) -> void:
	_current = load(path).instantiate()
	add_child(_current)
	for i in 4:
		await get_tree().process_frame


func _free_current() -> void:
	if _current != null:
		_current.queue_free()
		_current = null
	for i in 3:
		await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true).timeout


func _snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [SHOTS, name])
	print("shot ", name, " ", img.get_size())
