extends Node

func capture(tag: String) -> void:
	if DisplayServer.get_name()=="headless":
		await get_tree().process_frame
		return
	await get_tree().create_timer(0.35).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/bait-%s.png" % tag)

func touch(index: int, point: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = point
	e.pressed = down
	get_viewport().push_input(e,true)

func _ready() -> void:
	GameManager.save_path = "user://display_test.cfg"
	GameManager.records = {}
	var menu := preload("res://scenes/main_menu.tscn").instantiate()
	add_child(menu)
	await capture("menu")
	menu.rooms_panel.open()
	await capture("select")
	assert(menu.rooms_panel._enter_buttons[1].disabled)
	menu.queue_free()
	await get_tree().process_frame
	var room: Level = preload("res://campaign/01.tscn").instantiate()
	add_child(room)
	for size in [Vector2i(800,600),Vector2i(1100,480)]:
		get_window().size = size
		await capture(str(size.x))
		assert(get_viewport().get_visible_rect().size == Vector2(640,360))
	touch(0,Vector2(124,318),true)
	touch(1,Vector2(592,318),true)
	await get_tree().create_timer(0.13).timeout
	assert(room.player.velocity.x > 0 and room.player.velocity.y < 0)
	touch(0,Vector2(124,318),false)
	touch(1,Vector2(592,318),false)
	assert(not Input.is_action_pressed("move_right") and not Input.is_action_pressed("jump"))
	print("DISPLAY AND MULTITOUCH PASS")
	room.queue_free()
	await get_tree().process_frame
	AudioManager.stop_music(0.01)
	for stream in AudioManager._pool:
		stream.stop()
	await get_tree().create_timer(0.5).timeout
	get_tree().quit()
