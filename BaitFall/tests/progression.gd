extends Node
## Keep the driver alive across actual menu and Next Room scene changes.

func _ready() -> void:
	call_deferred("run")


func wait_for_transition() -> void:
	for i in 140:
		await get_tree().physics_frame
		if not GameManager.is_transitioning():
			break


func run() -> void:
	GameManager.save_path = "user://progression_test.cfg"
	GameManager.records.clear()
	get_tree().current_scene = null
	GameManager.change_scene(GameManager.SCENE_MENU)
	await wait_for_transition()
	var menu := get_tree().current_scene
	menu.get_node("Menu/PlayTile").pressed.emit()
	for n in GameManager.level_count():
		await wait_for_transition()
		var room := get_tree().current_scene as Level
		if not room or room.level_number != n+1:
			push_error("Scene transition failed at room %d" % (n+1))
			get_tree().quit(1)
			return
		await preload("res://tests/campaign.gd").play_route(room,n)
		for tick in 120:
			if room.state == Level.STATE_COMPLETE:
				break
			await get_tree().physics_frame
		if room.state != Level.STATE_COMPLETE or not GameManager.has_record(n+1):
			push_error("Room %d failed at %s" % [n+1,room.player.position])
			get_tree().quit(1)
			return
		print("Finished ",room.level_title)
		if n+1 == GameManager.level_count():
			room.level_complete.menu_button.pressed.emit()
			for tick in 100: await get_tree().physics_frame
			assert(room.level_complete.sub_label.text == "MADE BY MAVRII")
			room.level_complete.menu_button.pressed.emit()
	await wait_for_transition()
	var passed := get_tree().current_scene.scene_file_path == GameManager.SCENE_MENU and GameManager.rooms_cleared() == GameManager.level_count()
	print("Campaign to menu ",passed)
	get_tree().quit(0 if passed else 1)
