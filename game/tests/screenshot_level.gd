extends Node
## Level-only visual QA pass (no intro/menu), so scene changes cannot interfere.
##   DISPLAY=:0 godot --path game res://tests/screenshot_level.tscn

const SHOTS := "/tmp/opencode/shots"
const LEVEL := preload("res://scenes/level_01.tscn")

var _current: Level


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(SHOTS)
	await _boot()
	await _wait(0.5)
	await _snap("l1_start")

	_teleport(Vector2(1780, 288))
	await _wait(0.4)
	await _snap("l2_saw")

	_teleport(Vector2(2216, 288))
	await _wait(0.35)
	await _snap("l3_spring")

	_teleport(Vector2(2430, 224))
	await _wait(0.2)
	await _snap("l4_upper")

	_teleport(Vector2(2970, 288))
	await _wait(0.34)
	await _snap("l5_crusher")

	_teleport(Vector2(3330, 288))
	await _wait(0.3)
	await _snap("l6_exit")

	_current.pause_menu.open()
	await _wait(0.35)
	await _snap("l7_pause")
	_current.pause_menu.close()
	await _wait(0.2)

	_current.level_complete.present({
		"deaths": 1,
		"time": 41.3,
		"coins": 1,
		"total_coins": 3,
		"new_best": false,
	})
	await _wait(0.6)
	await _snap("l8_complete")
	print("level shots done")
	get_tree().quit()


func _boot() -> void:
	_current = LEVEL.instantiate()
	add_child(_current)
	for i in 4:
		await get_tree().process_frame


func _teleport(pos: Vector2) -> void:
	_current.player.global_position = pos
	_current.player.camera.snap_to_target()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true).timeout


func _snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [SHOTS, name])
	print("shot ", name, " ", img.get_size())
