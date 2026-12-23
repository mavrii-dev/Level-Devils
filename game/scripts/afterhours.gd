extends "res://scripts/marathon.gd"
## Each room has its own floor plan. Positions are world coordinates.
const ASH := [1580,1820,2060,2300,2540,2780,3020,3260,3500,3740]
const TREADS := [1580,1810,2050,2280,2530,2790,3030,3270,3500,3750]
const HEIGHTS := [510,460,405,355,410,470,530,490,440,390]
const PRESSES := [1724,2190,2560,3140,3480,4000]
var wheels: Array[Vector2] = []

func _build() -> void:
	super._build()
	if level_number < 30:
		slab(1280,1480)
		_build_tail()
	match level_number:
		20: row([0,330,-430,680,-790,1280])
		21: row([0,400,510,790,-890,1280])
		22: row([0,320,-430,610,-720,1280])
		23: row([0,300,400,575,680,850,950,1280])
		24: row([0,550,-670,1280])
		25: row([0,340,-450,740,-850,1280])
		26: row([0,390,-500,920,-1040,1280])
		27: row([0,280,-380,520,-620,760,-860,1000,-1100,1180,1280])
		28: row([0,440,550,840,950,1280])
		29: row([0,320,-430,900,-1010,1280])
		31: row([0,355,-470,825,-940,1280])
		32: row([0,320,430,630,740,940,1050,1280])

func advance_course(x: float) -> void:
	player.camera.position.x = clampf(x,640,bounds.end.x-640)
	wheels.clear()
	if level_number < 30:
		if level_number==28 and returning:
			_escape_jaws(x)
			return
		_ambush(x)
		_tail(x)
	match level_number:
		20:
			spikes(515,570,1,560,true)
			spikes(990,1050,since("late",x>870))
		21:
			if x > 300: drop(400)
			ceiling(590,650,since("duck",x>500),490)
		22:
			if standing(430) and since("step",true) > 0.38: drop(430)
			spikes(965,1020)
		23:
			for a in [300,575,850]:
				if x > a-70: drop(a)
		24:
			spikes(310,365)
			ceiling(800,900,since("roof",x>690),490)
			spikes(1030,1090,since("last",x>905))
		25:
			crusher(590,665,since("press",x>485),0.17,0.5,0.18)
			spikes(1010,1090,1,560,true)
		26:
			var slide_x := smoothstep(0,0.45,since("slide",x>525))*80
			spikes(770-slide_x,820-slide_x)
		27:
			for a in [380,620,860]:
				if since(str(a),standing(a)) > 0.48: drop(a)
		28:
			if x>320: drop(440)
			if x>720: drop(840)
			ceiling(640,710,1,501)
			spikes(250,305,1,560,true)
		29:
			spikes(625,685,since("middle",x>490))
		31:
			crusher(620,720,since("vault",x>510),0.2,0.65,0.2)
		32:
			for a in [320,630,940]:
				if x>a-110: drop(a)
			ceiling(530,555,1,496)
			ceiling(840,865,1,496)

# All ambushes use the room clock and reset with the other traps on death.
func _ambush(x: float) -> void:
	match level_number:
		20:
			var t := since("skid",x>=1040)
			if t>=0: _wheel(Vector2(1380-146*smoothstep(0,0.55,t),544))
		21:
			# A sliding shutter sweeps back across the player's path.
			var t := since("shutter",x>=955)
			if t>=0:
				var left := 1330-240*smoothstep(0.12,0.87,t)
				ceiling(left,left+95,1,560-225*smoothstep(1,1.26,t))
			spikes(1270,1330,since("pin",x>1150))
		22:
			# A second set follows the player over the first obstacle.
			spikes(1190,1265,since("chaser",x>=1040))
			ceiling(1310,1385,since("lid",x>1120),488)
		23:
			# The lock only arms once the player passes the switch.
			var t := since("lock",x>=1140)
			if t>=0:
				var release := since("unlock",x<=980 and player.is_on_floor())
				ceiling(1270,1370,1,560-290*smoothstep(0,0.3,release))
				spikes(1030,1090,t)
				if release==0: AudioManager.play_sfx("door_open")
		24:
			# The teeth converge on the one safe landing between jumps.
			var t := since("scissors",x>=1030)
			if t>=0:
				ceiling(1190,1245,1,560-260*smoothstep(0.95,1.18,t))
				spikes(1290,1350,t)
		25:
			# A delayed second stroke catches anyone following the first piston.
			var t := since("twin",x>=905)
			crusher(1050,1120,t,0.17,0.34,0.15)
			crusher(1090,1160,t-0.72,0.15,0.54,0.18)
			spikes(1280,1340,since("trip",x>1150))
		26:
			var t := since("drift",x>=1010)
			if t>=0: _wheel(Vector2(1420-286*smoothstep(0,1.15,t),540))
		27:
			if x>=1090: drop(1180)
			spikes(1280,1320,since("lip",x>=1110))
		28:
			# Two jaws descend in opposite order. The gap between is a refuge.
			var t := since("jaws",x>=890)
			crusher(1040,1090,t,0.18,0.66,0.18)
			crusher(1250,1320,t-0.98,0.18,0.94,0.2)
		29:
			var t := since("mimic",x>=1060)
			if t==0: AudioManager.play_sfx("door_dash")
			if t>=0:
				_wheel(Vector2(1260-70*smoothstep(0,0.38,t),540))
				ceiling(1330,1390,t,487)

func _wheel(center: Vector2) -> void:
	wheels.append(center)
	var body := Rect2(player.position-Vector2(7,36),Vector2(14,35))
	if center.distance_to(center.clamp(body.position,body.end)) < 24:
		player.die()

func _draw_wheel(center: Vector2) -> void:
	draw_circle(center,20,INK)
	for i in 10:
		var axis := Vector2.RIGHT.rotated(i*TAU/10+clock*6)
		draw_colored_polygon(PackedVector2Array([center+axis*27,
			center+axis.rotated(0.27)*17,center+axis.rotated(-0.32)*17]),INK)
	draw_circle(center,11,WALL)
	draw_circle(center,5,LIT)

func _draw() -> void:
	super._draw()
	for center in wheels:
		if level_number==22:
			# Extend a guide rail from the next live tile across the gap.
			paint(center.x,center.y-3,100,6,INK)
			paint(center.x+94,center.y,6,12,INK)
		if level_number==24:
			paint(center.x-74,center.y-4,74,8,INK)
			paint(center.x-74,center.y,6,22,INK)
		_draw_wheel(center)
	# The striped seams mark the trigger, not the impact point.
	var trigger: int = {20:1040,21:955,22:1040,23:1140,24:1030,25:905,
			26:1010,27:1090,28:890,29:1060}.get(level_number,-1)
	if trigger>0:
		for i in 3: paint(trigger+i*7,198,4,12,LIT)
	if level_number==23:
		var released := events.has("unlock")
		paint(950,552,30,8,LIT if released else Color("ff9121"))
		if events.has("lock") and not released:
			for i in 6: paint(1160+i*8,382-i*6,8,12+i*12,LIT)
	if level_number==29 and since("mimic")<0.32:
		draw_texture(DOOR_ART,Vector2(1224,496+maxf(0,since("mimic"))*860))
	_draw_tail()

func _finish(end: int, y := 560) -> void:
	bounds.size.x = end
	door_origin = Vector2(end-84,y)

func _build_tail() -> void:
	match level_number:
		20: # A hall of false alarms. Only solid teeth cast a dark base.
			row([1480,-1590,1970,-2080,2460,-2570,3020,3130,3590,-3700,4080])
			_finish(4080)
		21: # The roof exhales from left to right. Wait in the recesses.
			row([1480,-1580,1880,-1980,2390,-2490,2800,-2900,3520,-3630,4010])
			_finish(4010)
		22: # One fuse runs the entire bridge, including the last safe-looking tile.
			for a in ASH: slab(a,a+140)
			slab(3980,4460)
			_finish(4460)
		23: # Two separate locks opened by retracing a route with the echo.
			slab(1580,1810)
			slab(1910,2090)
			slab(2190,2610)
			slab(2720,3440)
			slab(3550,3950)
			_finish(3950)
		24: # A narrow moving loom, with a different rhythm after the middle shelf.
			for a in [1580,1840,2100,2360]: slab(a,a+140)
			slab(2620,3050)
			slab(3150,3340,510)
			slab(3440,3670,450)
			slab(3770,3940,500)
			slab(4040,4450)
			_finish(4450)
		25: # Solid mill floor. Pistons share pressure plates in pairs.
			slab(1480,4400)
			_finish(4400)
		26: # A balance lift feeds a pair of opposing rolling tracks.
			lift_pair(1580)
			row([2210,2810,-2920,3600,-3710,4360])
			_finish(4360)
		27: # Ascend, descend and outrun the heat to the high exit.
			for i in TREADS.size(): slab(TREADS[i],TREADS[i]+145,HEIGHTS[i])
			slab(3990,4350,340)
			_finish(4350,340)
		28: # Two jaws become a two-storey escape through their teeth.
			slab(1480,1920)
			slab(2020,2390)
			slab(2390,2640)
			slab(2060,2280,320)
			slab(1660,1960,320)
			slab(1320,1560,320)
			slab(990,1220,320)
			slab(680,880,320)
			slab(240,570,320)
			_finish(2680)
			door_origin = Vector2(330,320)
		29: # A door that takes three running starts, then vaults over the player.
			row([1480,1760,-1870,2270,-2390,2710,-2830,3380,-3490,4150])
			_finish(4150)
			door_origin = Vector2(1700,560)

func _tail(x: float) -> void:
	match level_number:
		20:
			landing_bait(1738)
			var t := since("false_floor",x>1740)
			if t>=0: _wheel(Vector2(1956-98*smoothstep(0,0.55,t),544))
			spikes(2222,2280,since("alarm",x>2110))
			spikes(2700,2760)
			spikes(2890,2950,1,560,true)
			if x>2890: drop(3020)
			ceiling(2840,2980,since("lie",jump_x>2760 and jump_x<2940),550)
			spikes(3310,3370,since("real",x>3160))
			spikes(3800,3860,1,560,true)
		21:
			for a in [1678,2110,2580,3100,3380]:
				var t := since(str(a),x>a-116)
				var tip := 501+59*sin(PI*clampf(t/1.03,0,1))
				ceiling(a,a+122,1,tip)
			spikes(3220,3280,1,560,true)
			spikes(3740,3810,since("puncture",x>3620))
		22:
			var t := since("fuse",x>=1420)
			if t>=0:
				for i in ASH.size():
					if t>1.27+i*240.0/260: drop(ASH[i])
				block(1200,minf(1252+251*t,3950),850)
				for offset in [0,720,1200,1920]:
					var roll := since("roll"+str(offset),x>1605+offset)
					if roll>=0 and not broken.has(1820+offset):
						_wheel(Vector2(1910+offset-156*smoothstep(0,0.73,roll),551))
			spikes(4140,4210,since("end",x>4000))
		23:
			echo_run(x)
			if echo_sprite.visible:
				for a in [1580,1910]:
					if echo_sprite.position.x>=a and echo_sprite.position.y>530: drop(a)
			var t := since("release",broken.has(1910))
			ceiling(2400,2470,1,550-300*smoothstep(1.04,1.28,t))
			var armed := since("second_lock",x>3150)
			if armed>=0:
				var opened := since("partner",x<=2840 and echo_sprite.position.x>2990)
				ceiling(3310,3370,1,560-310*smoothstep(0,0.25,opened))
				spikes(2930,3000,armed)
			spikes(3710,3770,since("escape",x>3550))
		24:
			for i in 4:
				var a := 1580+i*260
				var t := since(str(a),x>=a-165)
				slide(a,Vector2(20 if i%2==0 else -20,0),t,0.46)
				if since("fall"+str(a),standing(a))>0.48: drop(a)
				if i%2 and t>=0 and not broken.has(a):
					_wheel(floors[a].body.position+Vector2(194,-20))
			ceiling(2720,2920,1,494)
			for a in [3150,3440,3770]:
				var t := since("needle"+str(a),standing(a))
				if t>0.72: drop(a)
			spikes(4200,4260,since("thread",x>4070))
		25:
			for i in PRESSES.size():
				var a: int = PRESSES[i]
				var t := since(str(a),x>a-126)
				crusher(a,a+88,t,0.18,0.42+i*0.04,0.18)
				if i in [1,4]: crusher(a,a+88,t-0.89,0.13,0.5,0.16)
			for a in [1930,2830,3780]: spikes(a,a+66,since("plate"+str(a),x>a-130))
		26:
			counterweight(1580,false)
			for a in [2390,3110,3410,3940]:
				var t := since("drift"+str(a),x>a-174)
				if t>=0:
					var shift := 84 if a in [2390,3410] else -76
					_wheel(Vector2(a+shift*(1-smoothstep(0,0.53,t)),540))
			ceiling(4100,4180,1,494)
		27:
			var t := since("heat",x>1390)
			if t>=0:
				for a in TREADS:
					if since(str(a),standing(a))>0.44: drop(a)
				block(1210,1190+242*t,850)
		28:
			_escape_jaws(x)
		29:
			_runaway(x)

func _escape_jaws(x: float) -> void:
	if not returning:
		locked = true
		spikes(1650,1720)
		spikes(2160,2230,since("second",x>2010))
		if standing(2390):
			returning = true
			since("raise",true)
	if returning:
		var t := since("raise")
		slide(2390,Vector2(0,-240),t,1.1)
		locked = t<1.1
		if locked: return
		# Pull the lower lane away. No invisible kill plane under the top lane.
		for a in floors:
			if floors[a].origin.y==560 and a!=2390: drop(a)
		for a in [2060,1660,1320,990,680]:
			if since("snap"+str(a),standing(a))>(1.3 if a==1660 else 0.78): drop(a)
		spikes(1780,1830,since("top",x<=1970),320)
		if t>2: block(2770-(t-2)*218,2800,850)

func _runaway(x: float) -> void:
	var t := since("dash1",x>=1590)
	var u := since("dash2",x>=2010)
	var v := since("dash3",x>=2540)
	var back := since("turn",x>=3900)
	for time in [t,u,v,back]:
		if time==0: AudioManager.play_sfx("door_dash")
	door.position.x = 1700+420*smoothstep(0,0.4,t)+530*smoothstep(0,0.5,u)+1380*smoothstep(0,0.8,v)
	locked = back<0.48
	spikes(2070,2130,t)
	spikes(2510,2570,u)
	spikes(3030,3100,v)
	if back>=0:
		door.position.x -= 1040*smoothstep(0,0.65,back)
		door.position.y = 560-146*sin(PI*minf(1,back/0.65))
		spikes(3690,3750,back)
		if back>0.75: block(4160-(back-0.75)*236,4180,850)

func _draw_tail() -> void:
	match level_number:
		20:
			for x in [1738,2890,3800]: paint(x,562,60,4,LIT)
		21:
			for x in [1580,1994,2490,2984,3264]:
				paint(x,552,26,8,INK)
		22:
			var t := since("fuse")
			for i in ASH.size():
				if not broken.has(ASH[i]):
					paint(ASH[i]+10,574,120*clampf(1.27+i*240.0/260-t,0,1),6,LIT)
		23:
			paint(2790,552,50,8,LIT if events.has("partner") else INK)
			if events.has("second_lock") and not events.has("partner"):
				draw_string(UiStyle.bold(),Vector2(2790,380),"BACK TO THE PLATE",HORIZONTAL_ALIGNMENT_LEFT,460,20,INK)
		24:
			for a in [1580,1840,2100,2360]:
				if broken.has(a): continue
				var body: AnimatableBody2D = floors[a].body
				paint(body.position.x+10,574,120,4,LIT)
		25:
			for i in PRESSES.size():
				var a: int = PRESSES[i]
				paint(a-126,554,22,6,INK)
				paint(a,198,88,8,INK)
				if i in [1,4]: paint(a,210,88,6,INK)
		28:
			for x in [2390,2634]: paint(x,320,6,240,INK)
