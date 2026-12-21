extends Node
## Positive entries jump at a world X coordinate. Negative entries mark a stop
## at abs(X), followed by a wait in physics ticks and a new travel direction.

const ROUTES := [
	[345,835],
	[248,438,760],
	[278,-450,49,1,737],
	[315,685,940],
	[350,705,890],
	[350,-987,10,-1,905],
	[700,910],
	[230,425,625,805,985],
	[-1082,15,-1,1065,915,765,622,438],
	[-239,70,1,-520,120,1],
	[190,440,980],
	[260,500,740,985],
	[230,430,693,880],
	[307,-520,55,1,837,-1121,68,1,1130],
	[530,790,-1166,70,-1,935,700,420],
	[270,510,750,990,1230,-1640,40,1,1670,1910,2150,2390,2710],
	[270,510,750,990,1230,1630,1830,2070,2310,-2510,19,1,2550,2790,3030,3290],
	[285,-505,32,1,590,900,1160,1450,1690,1930,2170,2585,-2805,32,1,2890,3200,3370,3580,3810],
	[270,510,750,990,1230,1630,1870,2110,-2530,58,-1,2280,2040,1800,1560,1320,1080,855,635,410,239,-103,2,1],
]
var failures := 0

func _ready() -> void:
	GameManager.save_path = "user://routes.cfg"
	GameManager.records = {}
	GameManager.lifetime_deaths = 0
	GameManager.music_volume = 0.45
	var previous_time := 0.0
	for i in ROUTES.size():
		var level: Level = load(GameManager.level_scene(i+1)).instantiate()
		if GameManager.continue_room() != i+1:
			failures += 1
		add_child(level)
		var p := level.player
		await get_tree().physics_frame
		for attempt in (0 if "--fresh" in OS.get_cmdline_user_args() else 2):
			Input.action_press("move_right")
			for tick in 330:
				await get_tree().physics_frame
				if not p.alive:
					break
			Input.action_release("move_right")
			if p.alive or level.state != Level.STATE_DEAD:
				failures += 1
				print("walk survived ",i+1)
				break
			for tick in 26:
				await get_tree().physics_frame
			if not p.alive or p.position.distance_to(level.respawn_point)>2:
				failures += 1
				print("respawn failed ",i+1)
		var steps := await play_route(level,i)
		if level.state != Level.STATE_EXITING or not steps.is_empty():
			failures += 1
			print("FAIL ",i+1," ",p.position," ",steps, " ",level.get("events"))
		else:
			while level.state == Level.STATE_EXITING:
				await get_tree().physics_frame
			if i>=15 and "--fresh" in OS.get_cmdline_user_args() and level.elapsed<=previous_time:
				push_error("Course %d must take longer than its predecessor" % (i+1))
				failures += 1
			previous_time = level.elapsed
			print("CLEAR ",i+1," ",level.elapsed," deaths ",level.deaths)
		level.queue_free()
		await get_tree().process_frame
	var expected_deaths := 0 if "--fresh" in OS.get_cmdline_user_args() else 2 * ROUTES.size()
	GameManager.records = {}
	GameManager.lifetime_deaths = -1
	GameManager.music_volume = 0.0
	GameManager.load_settings()
	if GameManager.rooms_cleared() != GameManager.level_count() or GameManager.continue_room() != GameManager.level_count() or GameManager.lifetime_deaths != expected_deaths or not is_equal_approx(GameManager.music_volume,0.45):
		failures += 1
	print("Reloaded ",GameManager.rooms_cleared()," records, ", GameManager.lifetime_deaths, " deaths. Failures ",failures)
	get_tree().quit(failures)


static func play_route(level: Level, i: int, inputs: Array = []) -> Array:
	var steps: Array = (ROUTES[i] if inputs.is_empty() else inputs).duplicate()
	var dir := 1
	var wait := 0
	var hold := 0
	for tick in 1800:
		await level.get_tree().physics_frame
		if level.state != Level.STATE_PLAYING:
			break
		if level.level_number in [9,19]:
			# Include the animated sprite's full bounds on both return jumps.
			var sprite := level.player.sprite
			var rect := sprite.get_global_transform_with_canvas() * sprite.get_rect()
			assert(rect.position.y >= 34, "Player overlaps the HUD")
			assert(rect.end.y <= 284, "Player overlaps the touch pads")
			if level.level_number == 9:
				var world_rect := sprite.global_transform * sprite.get_rect()
				for f in level.get("floors").values():
					# Allow one world unit of floor snap at the feet.
					if f.body.visible and world_rect.grow(-1).intersects(Rect2(f.body.position,f.box)):
						push_error("Player %s intersects platform at %s" % [world_rect,f.body.position])
						for action in ["move_left","move_right","jump"]:
							Input.action_release(action)
						return ["overlap"]
		if hold == 0:
			Input.action_release("jump")
		hold = maxi(hold-1,0)
		if wait > 0:
			wait -= 1
			continue
		if steps and level.player.position.x*dir >= absf(steps[0])*dir:
			var x: int = steps.pop_front()
			if x < 0:
				Input.action_release("move_right")
				Input.action_release("move_left")
				wait = steps.pop_front()
				dir = steps.pop_front()
				continue
			Input.action_press("jump")
			hold = 24
		Input.action_press("move_right" if dir==1 else "move_left")
	for action in ["move_left","move_right","jump"]:
		Input.action_release(action)
	return steps
