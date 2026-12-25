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
	[270,520,745,1010,1240,1630,1830,2070,2310,-2510,19,1,2550,2790,3030,3290],
	[285,-505,32,1,590,900,1160,1450,1690,1930,2170,2585,-2805,32,1,2890,3200,3370,3580,3810],
	[275,535,790,1005,1250,1630,1870,2110,-2530,58,-1,2280,2040,1800,1560,1320,1080,855,635,410,239,-103,2,1],
	[285,635,900,1150],
	[355,745,-985,78,1,1190],
	[275,565,875,1110],
	[255,530,805,-1170,8,-1,1155,-960,6,1,965],
	[220,505,940,-1130,50,1,1210],
	[295,-500,56,1,695,-945,92,1,1200],
	[345,600,875,1135],
	[235,475,715,955,1170],
	[395,795,-975,60,1,-1150,53,1],
	[275,535,855,1100],
	[], # Room 30 uses live boss cues.
]
const FINISHES := [
	[1450,1778,1975,2135,2425,2610,2970,3220,3550],
	[1450,-1622,36,1,1850,-2050,36,1,2350,-2520,36,1,2760,-3040,36,1,-3310,36,1,3490,3680],
	[1450,1690,1930,2170,2410,2650,2890,3130,3370,3610,3850,4060],
	[1450,1770,2050,-2260,52,1,2570,-3170,5,-1,3055,-2810,4,1,2870,3400,3620],
	[1460,1710,1950,2230,2465,3020,3310,3630,3900,4110],
	[-1620,44,1,1850,-2090,96,1,-2460,54,1,2740,-3040,54,1,-3380,96,1,3690,-3900,60,1],
	[1465,-1685,32,1,1770,2080,2300,2770,3020,3320,3560,3850],
	[1455,1700,1940,2175,2410,2640,2900,3150,3390,3620,3870],
	[1560,1880,2070,-2490,65,-1,2430,2100,1870,1680,1360,1020,710],
	[1720,1980,2230,2440,2670,2940,3340,-3920,10,-1,3810,3530,3150],
]

static func solution(i: int) -> Array:
	var steps: Array = ROUTES[i].duplicate()
	if i>=19 and i<29: steps.append_array(FINISHES[i-19])
	return steps

var failures := 0

func _ready() -> void:
	GameManager.save_path = "user://routes.cfg"
	GameManager.records = {}
	GameManager.reset_rewards()
	GameManager.lifetime_deaths = 0
	GameManager.music_volume = 0.45
	var previous_time := 0.0
	for i in ROUTES.size():
		var level: Level = load(GameManager.level_scene(i+1)).instantiate()
		if GameManager.continue_room() != i+1:
			failures += 1
		add_child(level)
		var heading := level.hud.root.get_node("RoomHeading") as Label
		for pip in level.hud.crumbs:
			# Include the full size of the 1.6x pickup pulse.
			assert(not pip.get_rect().grow(4).intersects(heading.get_rect()))
			assert(pip.get_rect().position.x-4 >= 76)
		assert(not heading.get_rect().intersects(level.hud.deaths_label.get_rect()))
		assert(heading.get_minimum_size().x <= heading.size.x)
		var p := level.player
		await get_tree().physics_frame
		for attempt in (0 if "--fresh" in OS.get_cmdline_user_args() else 2):
			Input.action_press("move_right")
			for tick in (700 if i == 29 else 330):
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
			if i>=15 and i<19 and "--fresh" in OS.get_cmdline_user_args() and level.elapsed<=previous_time:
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
	if GameManager.wallet != 3 * ROUTES.size():
		push_error("Missing campaign pickups: %s" % GameManager.coins)
		failures += 1
	print("Reloaded ",GameManager.rooms_cleared()," records, ", GameManager.lifetime_deaths, " deaths. Failures ",failures)
	get_tree().quit(failures)


static func play_route(level: Level, i: int, inputs: Array = []) -> Array:
	if i==29 and inputs.is_empty(): return await fight(level)
	var steps: Array = solution(i) if inputs.is_empty() else inputs.duplicate()
	var dir := 1
	var wait := 0
	var hold := 0
	for tick in 2400:
		await level.get_tree().physics_frame
		if level.state != Level.STATE_PLAYING:
			break
		for hazard in level.get("danger"):
			if hazard[1]!=-1: continue
			var r: Rect2 = hazard[0]
			var supported := false
			for f in level.get("floors").values():
				var xy: Vector2 = f.body.position
				if f.body.visible and absf(xy.y-r.end.y)<0.51 and xy.x<=r.position.x+0.01 and xy.x+f.box.x>=r.end.x-0.01:
					supported = true
					break
			assert(supported,"Unsupported spike in room %d at %s" % [i+1,r])
		if level.level_number in [9,19,27,28] and level.player.position.y<=561:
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

# Steer by the same visible warning, floor plates and waves as the player.
static func fight(room) -> Array:
	var jump_ticks := 0
	var previous_locks := 3
	for tick in 2200:
		await room.get_tree().physics_frame
		if room.state != Level.STATE_PLAYING: break
		assert(room.locks == previous_locks or room.locks == previous_locks-1)
		assert(room.locked or (room.locks==0 and room.mode==room.Mode.OPEN))
		previous_locks = room.locks
		var x: float = room.player.position.x
		var dest: float = 640
		if room.locks>0: dest = room.SEALS[3-room.locks]
		if room.mode in [room.Mode.WARN,room.Mode.SLAM,room.Mode.STUN]:
			dest = room.target + (155 if room.target<640 else -155)
		for wave in room.waves:
			var ahead: float = (wave-x)*(-1 if room.locks==2 else 1)
			if ahead>0 and ahead<128 and room.player.is_on_floor(): jump_ticks = 24
		if jump_ticks>0:
			Input.action_press("jump")
			jump_ticks -= 1
		else: Input.action_release("jump")
		for dir in [-1,1]:
			var action := "move_left" if dir<0 else "move_right"
			if (dest-x)*dir>6: Input.action_press(action)
			else: Input.action_release(action)
	for action in ["move_left","move_right","jump"]: Input.action_release(action)
	return [] if room.locks==0 else ["locks",room.locks,room.mode,room.timer]
