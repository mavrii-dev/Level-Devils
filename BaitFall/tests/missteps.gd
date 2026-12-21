extends Node
## Deliberately take the bait. Check where each mistake ends the run so that
## accidentally dying much later cannot make a broken trap pass.
const Driver := preload("res://tests/campaign.gd")
const CASES := [
	[16, "jump at decoy", [270,510,750,990,1230,1430], 1560,1660],
	[16, "repeat first beat", [270,510,750,990,1230,1670,1910], 1810,2040],
	[17, "camp on first island", [270,-475,100,1], 450,520],
	[17, "outrun echo switch", [270,510,750,990,1230,1630,1830,2070,2310,2550], 2650,2750],
	[18, "rush first lift", [285,590], 610,730],
	[19, "jump onto lift", [270,510,750,990,1230,1630,1870,2110,2320], 2360,2470],
]

func _ready() -> void:
	GameManager.save_path = "user://missteps.cfg"
	var failures := 0
	for test in CASES:
		var level: Level = load(GameManager.level_scene(test[0])).instantiate()
		add_child(level)
		await get_tree().physics_frame
		await Driver.play_route(level,test[0]-1,test[2])
		var x := level.player.position.x
		var ok: bool = level.state==Level.STATE_DEAD and x>=test[3] and x<=test[4]
		print("PASS " if ok else "FAIL ",test[1]," at ",x)
		if not ok: failures += 1
		for tick in 26: await get_tree().physics_frame
		if level.state!=Level.STATE_PLAYING or level.player.position.distance_to(level.respawn_point)>2:
			failures += 1
		level.queue_free()
		await get_tree().process_frame
	get_tree().quit(failures)
