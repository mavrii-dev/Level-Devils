extends Level
## A single physics clock drives each room. Floor dictionary keys are the
## original left edge, even when a slab moves. No persistent trap timers.
var floors := {}
var events := {}
var broken := {}
var clock := 0.0
var danger: Array = []
var locked := false
var jump_x := -1.0
var victory: Label
var door_origin := Vector2(1190,560)
var returning := false

# Two-storey rooms need extra headroom. Move the frame and its border together
# so a full jump on the return path clears the 34 px HUD.
var upper_margin := 0
const RETURN_STEPS := [590,740,890]

func _ready() -> void:
	bounds.size.y = 850
	kill_y = 744
	player.camera.zoom = Vector2.ONE * 0.5
	player.camera.position_smoothing_enabled = false
	player.camera.top_level = true
	upper_margin = 64 if level_number in [9,19,27,28] else 0
	player.camera.position = Vector2(640,490 - upper_margin)
	player.platform_on_leave = CharacterBody2D.PLATFORM_ON_LEAVE_DO_NOTHING
	player.jumped.connect(func(): jump_x = player.position.x)
	door.visible = false
	door.trigger.set_deferred("monitoring",false)
	door.trigger.collision_mask = 0
	if level_number == 6:
		door_origin.x = 1100
	_build()
	super._ready()
	victory = UiStyle.make_label("LEVEL COMPLETE!",24,TilePainter.RED,true)
	victory.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	victory.size = Vector2(640,40)
	hud.root.add_child(victory)
	reset_room()

func _build() -> void:
	match level_number:
		1: row([0,370,490,1280])
		2: row([0,310,-400,770,-865,925,1280])
		4: row([0,360,-450,730,-825,1280])
		5: row([0,220,320,760,850,910,1000,1280])
		6: row([0,400,-500,1060,1200,1280])
		7: row([0,950,1050,1280])
		8: row([0,260,-350,470,-550,670,-750,870,-950,1070,-1140,1280])
		9:
			row([0,1130,1280])
			slab(100,260,320)
			slab(260,350,320)
			# Keep the turn clear and leave a run-up on every landing.
			slab(350,550,320)
			for i in RETURN_STEPS.size():
				var a:int = RETURN_STEPS[i]
				slab(a,a+110,380+60*i)
		10: row([0,880,1040,1280])
		12: row([0,235,300,-390,540,-630,780,-870,1020,-1110,1280])
		13:
			slab(0,250)
			slab(340,470,520)
			slab(550,625)
			slab(625,700)
			slab(790,930,500)
			slab(1010,1140,550)
			slab(1140,1280)
		14:
			row([0,320,-420,465,850,-950,995,1280])
			slab(1145,1240,495)
		15: row([0,290,390,550,680,1280])
		_: slab(0,1280)

func row(edges: Array) -> void:
	for i in range(1,edges.size()):
		if edges[i] > 0:
			slab(absi(edges[i-1]),edges[i])

func slab(a:int,b:int,y:int=560) -> void:
	var node := AnimatableBody2D.new()
	node.sync_to_physics = false
	node.position = Vector2(a,y)
	var thin := level_number >= 16 or y != 560 or (level_number in [8,12,13] and a > 0 and b < 1280)
	var box := RectangleShape2D.new()
	box.size = Vector2(b-a,38 if thin else 312)
	# A 48-unit runner fits beneath the lowest tread even after walking back.
	if level_number == 9 and a in RETURN_STEPS:
		box.size.y = 10
	var shape := CollisionShape2D.new()
	shape.shape = box
	shape.position = box.size/2
	shape.one_way_collision = (level_number == 9 and y != 560) or level_number >= 16
	node.add_child(shape)
	add_child(node)
	floors[a] = {"body":node,"box":box.size,"origin":node.position}

func enable(a:int,on:bool) -> void:
	var body: AnimatableBody2D = floors[a].body
	body.collision_layer = 1 if on else 0
	body.visible = on

func reset_room() -> void:
	clock = 0
	jump_x = -1
	events.clear()
	danger.clear()
	broken.clear()
	returning = false
	victory.hide()
	locked = level_number in [6,9,14,15]
	player.control_enabled = true
	door.position = door_origin
	door.trigger.collision_mask = 0
	for a in floors:
		floors[a].body.position = floors[a].origin
		enable(a,true)
	if level_number == 9:
		for a in RETURN_STEPS: enable(a,false)
	if level_number == 14: enable(1145,false)
	queue_redraw()

func since(key:String,condition:bool=false) -> float:
	if not events.has(key):
		if not condition: return -1.0
		events[key] = clock
	return clock-events[key]

func drop(a:int) -> void:
	if broken.has(a): return
	broken[a] = clock
	enable(a,false)
	AudioManager.play_sfx("crumble_fall",0.06,-4)
	player.camera.shake(1.5,0.11)
	PixelBurst.spawn(fx,floors[a].body.position+Vector2(floors[a].box.x/2,0),TilePainter.WALL,5,148,5,0.42,840,Vector2.UP,170)

func standing(a:int) -> bool:
	var p: Vector2 = player.position - floors[a].body.position
	return player.is_on_floor() and absf(p.y)<3 and p.x>=-6 and p.x<=floors[a].box.x+6

func hit(r:Rect2) -> void:
	if r.intersects(Rect2(player.position-Vector2(7,36),Vector2(14,35))):
		player.die()

func block(a:float,b:float,bottom:float) -> void:
	if bottom<=0 or b<=a: return
	var rect := Rect2(a,0,b-a,bottom)
	danger.append([rect,0])
	hit(rect)

func spikes(a:float,b:float,t:float=1.0,y:float=560,fake:bool=false) -> void:
	if t<0: return
	if t==0: AudioManager.play_sfx("pop_spikes",0.04,-3)
	var h := minf(32,t*320)
	# Clip the collision triangles and their artwork to the same live surface.
	# Broken tiles, gaps and disabled bridges cannot host teeth.
	for floor_data in floors.values():
		var body: AnimatableBody2D = floor_data.body
		if not body.visible or absf(body.position.y-y)>0.5: continue
		var left := maxf(a,body.position.x)
		var right := minf(b,body.position.x+floor_data.box.x)
		if right-left>=2:
			teeth(Rect2(left,y-h,right-left,h),-1,fake)

func teeth(r:Rect2,dir:int,fake:bool=false) -> void:
	if r.size.y<=0: return
	danger.append([r,dir,fake])
	if fake: return
	# Test only the portion of the triangular teeth under the player's feet.
	var n := maxi(1,roundi(r.size.x/20))
	var w := r.size.x/n
	for j in n:
		var cx := r.position.x+(j+0.5)*w
		var f := 1.0-maxf(absf(cx-player.position.x)-7,0)/(w*0.5)
		if f<=0: continue
		if dir<0 and player.position.y>r.end.y-r.size.y*f+2 and player.position.y-36<r.end.y:
			player.die()
		if dir>0 and player.position.y-36<r.position.y+r.size.y*f-2:
			player.die()

func ceiling(a:float,b:float,t:float,tip:float=455,duration:float=0.1) -> void:
	if t<0: return
	var bottom := minf(t/duration,1)*tip
	block(a,b,bottom-32)
	teeth(Rect2(a,bottom-32,b-a,32),1)

func crusher(a:int,b:int,t:float,down:float,hold:float,up:float) -> void:
	if t<0 or t>=down+hold+up: return
	var ratio := clampf(minf(t/down,(down+hold+up-t)/up),0,1)
	block(a,b,560*ratio)
	if t>=down and t<down+0.01666:
		AudioManager.play_sfx("block_slam")
		player.camera.shake(3,0.14)

func slide(a:int,offset:Vector2,t:float,duration:float) -> void:
	floors[a].body.position = floors[a].origin + offset*clampf(t/duration,0,1)

func _physics_process(delta:float) -> void:
	super._physics_process(delta)
	if state != STATE_PLAYING: return
	player.position.x = clampf(player.position.x,32,bounds.end.x-32)
	clock += delta
	danger.clear()
	var x := player.position.x
	var t:float
	match level_number:
		1:
			if x>=364: drop(370)
			t = since("sting",x>=845)
			# The teeth flick toward the takeoff point after breaking the surface.
			var flick := 38 * smoothstep(0.07,0.22,t)
			spikes(938-flick,998-flick,t)
		2:
			spikes(460,510,since("sting",x>=350))
			if x>=750: drop(865)
		3:
			spikes(350,420)
			spikes(820,880)
			crusher(492,570,since("slam",x>=415)-0.1,0.25,0.55,0.25)
			ceiling(940,1030,since("roof",x>=760),485,0.25)
		4:
			t = since("chase",x>=165)
			if t>=0: block(-100,-20+t*230,850)
			spikes(1000,1060,since("sting",x>=925))
		5:
			spikes(420,500,since("sting",x>=340))
			if events.has("sting") and x<300: drop(220)
			if x>=720:
				drop(760)
				drop(910)
			if since("island",standing(850))>=0.32: drop(850)
		6:
			t = since("dash",x>=985)
			if t==0: AudioManager.play_sfx("door_dash")
			if t>=0: door.position.x = 670+430*pow(maxf(0,1-t/0.32),3)
			locked = t<0.32
			if x>=1040: drop(1060)
			spikes(790,850,since("sting",t>=0 and x<920))
		7:
			spikes(360,430,1,560,true)
			ceiling(180,650,since("bait",jump_x>=180 and jump_x<=470))
			spikes(780,850)
			if x>=895: drop(950)
		8:
			if since("a",standing(350))>=0.45: drop(350)
			if since("b",standing(550))>=0.28: drop(550)
			t = since("lift",standing(750))
			slide(750,Vector2(0,-60),t,0.2)
			if t>=0.55: drop(750)
			spikes(1030,1070,since("sting",standing(950))-0.35)
		9:
			t = since("turn",x>=1080)
			if t>=0:
				drop(1130)
				if t==0:
					for a in RETURN_STEPS: enable(a,true)
				door.position = Vector2(1190,560+t*850) if t<0.2 else Vector2(160,320)
				locked = t<0.2
				if since("step",standing(740))>=0.38:
					drop(740)
					drop(0)
				spikes(360,404,since("sting",x<515 and player.position.y<=322),320)
				if x<405 and player.position.y<=322: drop(260)
		10:
			crusher(300,420,since("slam",x>=230),0.25,0.65,0.25)
			t = since("double",x>=515)
			crusher(600,720,t,0.20,0.45,0.20)
			crusher(600,720,t-1.05,0.15,0.55,0.2)
			if since("sink",x>=880)>=0.85: drop(880)
		11:
			spikes(250,310)
			spikes(500,560)
			spikes(750,810,1,560,true)
			ceiling(620,970,since("bait",jump_x>=620 and jump_x<=825))
			t = clampf(since("slide",x>=915)/0.16,0,1)
			spikes(1000+45*t,1060+45*t)
		12:
			t = since("race",x>=235)
			for pair in [[0,0.15],[235,0.4],[390,1.30],[630,2.20],[870,3.15]]:
				if t>=pair[1]: drop(pair[0])
			spikes(1110,1150,t-3.55)
		13:
			t = since("down",standing(340))
			slide(340,Vector2(0,60),t-0.15,0.3)
			if t>=0.75: drop(340)
			t = since("split",standing(550) or standing(625))
			if t>=0.25: drop(550)
			if t>=0.80: drop(625)
			slide(790,Vector2(24,0),since("move",x>=715),0.20)
			ceiling(1080,1140,since("roof",standing(1010)),475,0.12)
		14:
			if x>=275: drop(420)
			crusher(580,670,since("slam",x>=510),0.2,0.45,0.2)
			if x>=765: drop(950)
			t = since("prank",x>=1120)
			if t>=0:
				door.position.y = 560-65*minf(1,t/0.18)
				enable(1145,true)
				ceiling(1040,1140,minf(t,(1.05-t)/2),470)
				locked = t<1.05
		15: finale(x)
		_: advance_course(x)
	jump_x = -1
	if player.alive and not locked and absf(x-door.position.x)<24 and absf(player.position.y-door.position.y)<26:
		_on_door_reached()
	queue_redraw()

func advance_course(_x:float) -> void:
	pass

func finale(x:float) -> void:
	var t := since("victory",x>=1166 and player.position.y>=535)
	if t<0:
		ceiling(180,500,since("bait",jump_x>=250 and jump_x<=400))
		if x>=505: drop(550)
		var s := since("sting",x>=810)
		var dx := 50*clampf(s/0.30,0,1)
		spikes(900-dx,960-dx,s)
		return
	if t==0:
		AudioManager.play_sfx("complete")
		player.control_enabled = false
		player.velocity = Vector2.ZERO
		victory.show()
	victory.position.y = 128 + pow(maxf(t-0.85,0),2)*6200
	if t<1.08:
		door.position.y = 560+maxf(0,t-0.85)*850
		return
	if not returning:
		returning = true
		victory.hide()
		AudioManager.play_sfx("door_taunt")
		player.control_enabled = true
		door.position = Vector2(80,560)
		locked = false
	if t>=1.73: block(1300-(t-1.73)*195,1400,850)
	spikes(810,875,since("back",x<=970))
	if x<=450: drop(290)

const INK := TilePainter.RED
const LIT := TilePainter.CREAM
const WALL := TilePainter.WALL
const DOOR_ART := preload("res://assets/sprites/on_amber/door.png")

func paint(x:float,y:float,w:float,h:float,c:Color) -> void:
	draw_rect(Rect2(roundf(x),roundf(y),w,h),c)

func terrain(pos:Vector2,size:Vector2) -> void:
	paint(pos.x,pos.y,size.x,size.y,WALL)
	paint(pos.x,pos.y,size.x,4,Color("99371b"))
	if size.y<=40: paint(pos.x,pos.y+size.y-4,size.x,4,INK)

func draw_gate() -> void:
	var x := door.position.x
	var y := door.position.y
	draw_texture(DOOR_ART,Vector2(roundf(x)-36,roundf(y)-64))
	if state==STATE_EXITING:
		paint(x-24,y-52,48,52,INK)
	else:
		paint(x+12,y-30,6,6,INK)

func _draw() -> void:
	# The bottom bed is only visible through gaps.
	var width := int(bounds.end.x)
	paint(0,764,width,100,WALL)
	for i in ceili(width/16.0):
		var base_point := Vector2(i*16,764)
		draw_colored_polygon(PackedVector2Array([base_point,base_point+Vector2(8,-20),base_point+Vector2(16,0)]),WALL)
	var top := 110 - upper_margin
	paint(-16,top,40,860-top,WALL)
	paint(width-24,top,40,860-top,WALL)
	paint(-8,top,width+16,88,WALL)
	for a in floors:
		var f:Dictionary = floors[a]
		if f.body.visible:
			var pos:Vector2 = f.body.position
			if level_number==12 and events.has("race"):
				var time_left:float = {0:0.15,235:0.4,390:1.30,630:2.2,870:3.15}.get(a,100.0)-since("race")
				if time_left<0.12: pos.y+=2*sin(clock*120)
			if level_number==5 and a==850 and events.has("island"): pos.y+=2*sin(clock*120)
			terrain(pos,f.box)
		elif broken.has(a):
			var t:float = (clock-broken[a])/0.11
			if t<1:
				if f.box.y>40:
					# Retract from the seam, leaving a clean permanent opening.
					var half:float = f.box.x*0.5*pow(1-t,3)
					paint(f.body.position.x,560,half,f.box.y,WALL)
					paint(f.body.position.x+f.box.x-half,560,half,f.box.y,WALL)
				else:
					terrain(f.body.position+Vector2(0,260*t*t),f.box)
	if level_number==7:
		paint(144,484,10,76,INK)
		paint(86,448,126,56,INK)
		draw_string(UiStyle.bold(),Vector2(86,485),"JUMP!",HORIZONTAL_ALIGNMENT_CENTER,126,24,LIT)
	_draw_signals()
	draw_gate()
	for item in danger:
		var r:Rect2 = item[0]
		var dir:int = item[1]
		if dir==0:
			draw_rect(r,WALL)
			if r.end.y<720 and r.end.y>210:
				paint(r.position.x,r.end.y-6,r.size.x,6,INK)
			elif r.end.y>=720:
				var side := r.position.x if returning else r.end.x-6
				paint(side,198,6,652,INK)
			continue
		if dir<0:
			paint(r.position.x,r.end.y,r.size.x,4,INK if not item[2] else LIT)
		var n := maxi(1,roundi(r.size.x/20))
		var w := r.size.x/n
		var base := r.end.y if dir<0 else r.position.y
		for i in n:
			var a := Vector2(r.position.x+w*i,base)
			var b := a+Vector2(w,0)
			var tip := a+Vector2(w*0.5,dir*r.size.y)
			draw_colored_polygon(PackedVector2Array([a,b,tip]),INK)


func _timer_strip(a: int, key: String, duration: float) -> void:
	var f: Dictionary = floors[a]
	if not f.body.visible: return
	var remaining := 1.0-clampf(since(key)/duration,0,1)
	var pos: Vector2 = f.body.position
	paint(pos.x+6,pos.y+9,(f.box.x-12)*remaining,5,LIT)

func _draw_signals() -> void:
	match level_number:
		1,2,5,6,7,14,15:
			var seams: Dictionary = {1:[370],2:[865],5:[220,760,910],6:[1060],7:[950],14:[420,950],15:[290,550]}
			for a in seams[level_number]:
				if not floors[a].body.visible: continue
				for i in 4: paint(a+4*(i%2),560+4*i,4,4,INK)
			if level_number==5: _timer_strip(850,"island",0.32)
		3:
			paint(492,198,78,10,INK)
			paint(415,555,26,5,LIT)
		4:
			for x in [172,518,858]:
				for i in 5: paint(x+5*i,584+i*3,5,30-6*i,LIT)
		8:
			_timer_strip(350,"a",0.45)
			_timer_strip(550,"b",0.28)
			_timer_strip(750,"lift",0.55)
		9:
			if events.has("turn"):
				_timer_strip(740,"step",0.38)
		10:
			for x in [300,600]:
				paint(x,198,120,7,INK)
			paint(600,211,120,7,INK)
			_timer_strip(880,"sink",0.85)
		11:
			for i in 4:
				paint(250+250*i,578,60,6,LIT)
		12:
			if events.has("race"):
				for a in [235,390,630,870]:
					if floors[a].body.visible: paint(a,567,10,24,LIT)
		13:
			_timer_strip(340,"down",0.75)
			_timer_strip(550,"split",0.25)
			_timer_strip(625,"split",0.8)
