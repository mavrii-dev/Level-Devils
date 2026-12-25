extends Node

var jumps := 0
var failures := 0


func check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
	print("PASS " if condition else "FAIL ",label)


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _ready() -> void:
	GameManager.save_path = "user://controller_test.cfg"
	var level: Level = preload("res://campaign/01.tscn").instantiate()
	add_child(level)
	var p := level.player
	p.jumped.connect(func() -> void: jumps += 1)
	await frames(4)
	var floor_y := p.position.y
	Input.action_press("jump")
	await frames(3)
	Input.action_release("jump")
	await frames(9)
	var short_height := floor_y - p.position.y
	await frames(24)
	check(p.is_on_floor() and short_height > 15 and short_height < 55, "short jump and floor")
	Input.action_press("jump")
	await frames(21)
	check(floor_y-p.position.y > 88 and floor_y-p.position.y < 93, "full jump")
	Input.action_release("jump")
	await frames(1)
	Input.action_press("jump")
	await frames(3)
	Input.action_release("jump")
	check(jumps == 2 and p.velocity.y > 0, "no double jump")
	# Press just before landing, inside the shorter jump buffer.
	await frames(16)
	Input.action_press("jump")
	await frames(8)
	check(jumps == 3 and p.velocity.y < 0, "buffered landing jump")
	Input.action_release("jump")
	await frames(40)
	Input.action_press("move_right")
	for frame in 100:
		await frames(1)
		if not p.is_on_floor():
			break
	Input.action_press("jump")
	await frames(2)
	check(jumps == 4 and p.velocity.y < 0,"coyote jump after collapse")
	Input.action_release("jump")
	Input.action_release("move_right")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_R
	key.pressed = true
	get_viewport().push_input(key)
	check(p.alive and level.deaths==0 and p.position.distance_to(level.spawn_point.position)<1, "R restarts without counting a death")
	p.die()
	await frames(27)
	check(p.alive and p.position.distance_to(level.spawn_point.position)<1 and level.deaths==1,"respawn within 450 ms")
	key.physical_keycode = KEY_ESCAPE
	get_viewport().push_input(key)
	check(get_tree().paused, "pause")
	level.pause_menu.close()
	check(not get_tree().paused, "resume")
	var limit: float = level.get("remaining")
	await frames(20)
	check(level.get("remaining") == limit, "deadline waits for input")
	Input.action_press("move_right")
	await frames(5)
	Input.action_release("move_right")
	var left: float = level.get("remaining")
	level.pause_menu.open()
	await frames(10)
	check(left < limit and level.get("remaining") == left, "pause freezes the countdown")
	level.pause_menu.close()
	await frames(10)
	check(level.get("remaining") < left, "stopping does not stop the countdown")
	level._restart()
	check(level.get("remaining") == limit, "retry restores the deadline")
	Input.action_press("jump")
	await frames(2)
	Input.action_release("jump")
	await frames(ceili(limit * Engine.physics_ticks_per_second))
	check(level.state == Level.STATE_DEAD and level.deaths == 2, "timeout costs one death")
	await frames(27)
	check(p.alive and level.get("remaining") == limit, "respawn resets the countdown")
	get_tree().quit(failures)
