extends Node
## Mobile / touch QA: pads, multi-touch, slide between directions, pause and exit
## releasing held actions, Android Back handling in rooms and on the main menu.

var failures := 0


func check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
	print("PASS " if condition else "FAIL ", label)


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func touch(index: int, point: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = point
	e.pressed = down
	get_viewport().push_input(e, true)


func drag(index: int, point: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = index
	e.position = point
	get_viewport().push_input(e, true)


func _ready() -> void:
	GameManager.save_path = "user://mobile_test.cfg"
	GameManager.records = {}
	check(HUD.touch_enabled(), "touch controls enabled (--touch)")

	var room: Level = preload("res://campaign/01.tscn").instantiate()
	add_child(room)
	await frames(3)
	var tc: TouchControls = room.hud.touch_controls
	check(tc != null, "touch controls installed")
	check(tc.is_active() and tc.visible, "touch controls start active")
	var names_ok := tc.pads.size() == 3
	for i in tc.pads.size():
		names_ok = names_ok and tc.pads[i].name == TouchControls.PAD_NAMES[i]
		names_ok = names_ok and tc.pads[i].position.is_equal_approx(TouchControls.PAD_CENTERS[i])
		names_ok = names_ok and (tc.pads[i].shape as RectangleShape2D).size == TouchControls.HIT_SIZE
	check(names_ok, "pads keep expected names, centres and hit boxes")

	# Right pad moves the player and a second finger jumps at the same time.
	touch(0, Vector2(124, 318), true)
	touch(1, Vector2(592, 318), true)
	await frames(5)
	check(Input.is_action_pressed("move_right"), "right pad holds move_right")
	check(Input.is_action_pressed("jump"), "jump pad holds jump")
	check(room.player.velocity.x > 0.0 and room.player.velocity.y < 0.0, "move + jump reach the player")
	var right_face: Panel = tc._faces[1]
	check(right_face.position.y > -TouchControls.FACE_SIZE.y * 0.5, "pressed pad gets visual feedback")
	touch(1, Vector2(592, 318), false)
	await frames(1)
	check(not Input.is_action_pressed("jump") and Input.is_action_pressed("move_right"), "jump release keeps move_right")

	# Sliding the same finger from the right pad to the left pad switches direction.
	drag(0, Vector2(48, 318))
	await frames(1)
	check(Input.is_action_pressed("move_left") and not Input.is_action_pressed("move_right"), "slide switches right to left")
	touch(0, Vector2(48, 318), false)
	await frames(1)
	check(not Input.is_action_pressed("move_left") and not Input.is_action_pressed("move_right"), "lift releases slide direction")
	check(right_face.position.y == -TouchControls.FACE_SIZE.y * 0.5, "released pad returns to rest")

	# Opening pause hides the pads and releases anything being held.
	touch(0, Vector2(48, 318), true)
	touch(1, Vector2(592, 318), true)
	await frames(2)
	check(Input.is_action_pressed("move_left") and Input.is_action_pressed("jump"), "pads held before pause")
	room.pause_menu.open()
	await get_tree().process_frame
	check(get_tree().paused, "pause menu pauses the tree")
	check(not tc.is_active() and not tc.visible, "pause hides touch pads")
	check(not Input.is_action_pressed("move_left") and not Input.is_action_pressed("jump"), "pause releases held touch actions")
	touch(0, Vector2(48, 318), false)
	touch(1, Vector2(592, 318), false)

	# Hardware Back closes pause; another Back opens it again.
	room.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await get_tree().process_frame
	check(not get_tree().paused and not room.pause_menu.visible, "back closes pause menu")
	check(tc.is_active() and tc.visible, "resume restores touch pads")
	touch(0, Vector2(124, 318), true)
	await frames(3)
	check(Input.is_action_pressed("move_right") and room.player.velocity.x > 0.0, "pads work again after resume")
	touch(0, Vector2(124, 318), false)
	await frames(1)
	room.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await get_tree().process_frame
	check(get_tree().paused and room.pause_menu.visible, "back opens pause menu while playing")
	room.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await get_tree().process_frame
	check(not get_tree().paused and not room.pause_menu.visible, "back resumes from pause again")

	# Reaching the exit releases held controls and disables the pads.
	touch(0, Vector2(124, 318), true)
	await frames(1)
	check(Input.is_action_pressed("move_right"), "holding move_right before exit")
	room._on_door_reached()
	await frames(1)
	check(not tc.is_active() and not Input.is_action_pressed("move_right"), "exit releases held touch action")
	await frames(70)
	check(room.state == Level.STATE_COMPLETE, "room finishes after exit")
	touch(0, Vector2(124, 318), false)
	room.queue_free()
	await get_tree().process_frame

	# Freeing a live room with a held pad must not leave the action pressed.
	var room2: Level = preload("res://campaign/01.tscn").instantiate()
	add_child(room2)
	await frames(2)
	touch(0, Vector2(48, 318), true)
	await frames(1)
	check(Input.is_action_pressed("move_left"), "room2 pad held")
	room2.queue_free()
	await get_tree().process_frame
	check(not Input.is_action_pressed("move_left"), "freeing room releases held touch action")

	# Android Back on the main menu closes panels, then starts quitting.
	var menu = preload("res://scenes/main_menu.tscn").instantiate()
	add_child(menu)
	await get_tree().process_frame
	for entry in [["options", menu.settings_panel], ["credits", menu.credits_panel], ["rooms", menu.rooms_panel]]:
		var panel = entry[1]
		panel.open()
		await get_tree().process_frame
		check(panel.is_open(), "menu %s panel opens" % entry[0])
		menu.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
		await get_tree().process_frame
		check(not panel.is_open(), "back closes menu %s panel" % entry[0])
	menu.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await get_tree().process_frame
	check(menu._quitting, "back on main menu starts quitting")

	print("MOBILE PASS" if failures == 0 else "MOBILE FAILURES %d" % failures)
	AudioManager.stop_music(0.01)
	for stream in AudioManager._pool:
		stream.stop()
	get_tree().quit(failures)
