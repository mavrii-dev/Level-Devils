extends Node

var selected := 0

func _ready() -> void:
	GameManager.save_path = "user://room_map_test.cfg"
	GameManager.records.clear()
	for n in range(1, 7):
		GameManager.submit_result(n, 0, 1.0)
	var menu := preload("res://scenes/main_menu.tscn").instantiate()
	add_child(menu)
	await get_tree().process_frame
	var map := menu.get_node("RoomMap")
	assert(map.current == 7)
	assert(map.header.get_size() == Vector2(640,64))
	menu.play_button.pressed.disconnect(menu._on_play_pressed)
	menu.play_button.pressed.connect(func(): selected = 7)
	var play := InputEventMouseButton.new()
	play.position = menu.get_node("RoomTitle").get_rect().get_center()
	play.button_index = MOUSE_BUTTON_LEFT
	play.pressed = true
	get_viewport().push_input(play,true)
	play.pressed = false
	get_viewport().push_input(play,true)
	assert(selected == 7)
	selected = 0
	assert(menu.get_node("Menu").get_rect().end.x <= 640)
	assert(menu.get_node("RoomTitle").get_rect().end.x < menu.quit_button.position.x)
	assert(map.STOPS.size() == GameManager.level_count())
	for n in range(1, GameManager.level_count()):
		assert(map.route(n,0) == map.room_position(n))
		assert(map.route(n,1) == map.room_position(n+1))
	map.chosen.disconnect(menu._on_room_chosen)
	map.chosen.connect(func(n: int): selected = n)
	for n in [8, 7, 2]:
		var tap := InputEventScreenTouch.new()
		tap.position = map.room_position(n) + Vector2(0, 15)
		tap.pressed = true
		get_viewport().push_input(tap, true)
		assert(selected == (0 if n == 8 else n))
		tap.pressed = false
		get_viewport().push_input(tap, true)
	map.current = GameManager.level_count()
	for n in range(1, GameManager.level_count()+1):
		GameManager.submit_result(n,0,1.0)
		var click := InputEventMouseButton.new()
		click.position = map.room_position(n) - Vector2(0,10)
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		get_viewport().push_input(click,true)
		assert(selected == n)
		click.pressed = false
		get_viewport().push_input(click,true)
	for n in [1, 6, 7, 13, 18]:
		map.advance(n)
		await get_tree().create_timer(0.42).timeout
		assert(map.current == n and map.travel > 0 and map.travel < 1)
		await get_tree().create_timer(0.7).timeout
		assert(map.current == n+1 and map.travel == 0)
	print("ROOM MAP PASS")
	get_tree().quit()
