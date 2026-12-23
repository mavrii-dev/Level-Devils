extends Node
## Deliberately take the bait. Check where each mistake ends the run so that
## accidentally dying much later cannot make a broken trap pass.
const Driver := preload("res://tests/campaign.gd")
const CASES := [
	[16, "jump at decoy", [270,510,750,990,1230,1430], 1560,1660],
	[16, "repeat first beat", [270,510,750,990,1230,1670,1910], 1810,2040],
	[17, "camp on first island", [270,-475,100,1], 450,520],
	[17, "outrun echo switch", [270,520,745,1010,1240,1630,1830,2070,2310,2550], 2650,2750],
	[18, "rush first lift", [285,590], 610,730],
	[19, "jump onto lift", [275,535,790,1005,1250,1630,1870,2110,2320], 2360,2470],
	# Old opening routes must now fail at the new trap, not a later gap.
	[20,"ignore the skid",[285,635,900],1150,1260],
	[21,"rush the shutter",[355,745],1030,1210],
	[22,"skip the second jump",[275,565,875],1170,1210],
	[23,"miss the return switch",[255,530,805],1250,1290],
	[24,"run under the scissors",[220,505,940],1170,1210],
	[25,"trust the first opening",[295,-500,56,1,695,-945,42,1],1060,1170],
	[26,"ignore the rolling wheel",[345,600,875],1110,1330],
	[27,"trust the bridge extension",[235,475,715,955],1180,1410],
	[28,"race both jaws",[395,795],1020,1070],
	[29,"enter the decoy",[275,535,855],1130,1250],
	[30,"run past the seals",[2000],1200,1250],
	[20,"leap over painted spikes",[1450,1675],1810,1905],
	[21,"jump into low tunnel",[1450,1645],1660,1820],
	[22,"stop on burning bridge",[1450,-1640,110,1],1630,1700],
	[23,"rush the echo gate",[1450,1770,2050],2370,2430],
	[24,"wait on moving slab",[1460,-1640,95,1],1630,1700],
	[25,"ignore the press",[1500],1700,1800],
	[26,"outrun the pulley",[1465,1770],1780,1860],
	[30,"stand on gold during impact",[-322,300,1],315,345],
]

func _ready() -> void:
	GameManager.save_path = "user://missteps.cfg"
	var failures := 0
	for test in CASES:
		var level: Level = load(GameManager.level_scene(test[0])).instantiate()
		add_child(level)
		await get_tree().physics_frame
		var inputs: Array = test[2]
		if test[0]>=20 and inputs[0]>=1400:
			inputs = Driver.ROUTES[test[0]-1] + inputs
		await Driver.play_route(level,test[0]-1,inputs)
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
