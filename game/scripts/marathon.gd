extends "res://scripts/episode.gd"
## Long courses share the original controller, death handling and physics clock.
## Each bridge starts on approach so pausing before a section costs no timing.

const ECHO_DELAY := 48
var history: Array[Vector2] = []
var echo_sprite: Sprite2D
var beats := {}
var prediction := -1.0
var pulleys: Array[int] = []

const ECHO_LEDGES := [390,655,880,1140]

func _build() -> void:
	door_origin = door.position
	echo_sprite = Sprite2D.new()
	echo_sprite.texture = player.sprite.texture
	echo_sprite.hframes = player.sprite.hframes
	echo_sprite.scale = Vector2.ONE * 0.75
	echo_sprite.modulate = Color(1,1,1,0.36)
	add_child(echo_sprite)
	match level_number:
		16:
			slab(0,300)
			islands(400,4)
			slab(1360,1700)
			islands(1800,3)
			slab(2520,3040)
		17:
			slab(0,300)
			for i in ECHO_LEDGES.size():
				var a: int = ECHO_LEDGES[i]
				slab(a,a+[160,120,160,130][i])
			slab(1360,1850)
			islands(1950,5)
			slab(3150,3600)
		18:
			slab(0,300)
			lift_pair(400)
			slab(1030,1480)
			islands(1580,3)
			slab(2300,2600)
			lift_pair(2700)
			slab(3330,3600)
			slab(3700,3840)
			slab(3940,4160)
		19:
			slab(0,300)
			slab(400,560,515)
			slab(650,820,505)
			slab(910,1050,510)
			slab(1150,1300)
			slab(1380,1660)
			islands(1760,2)
			slab(2240,2440)
			slab(2440,2660)
			slab(2260,2440,320)
			islands(1060,5,320)
			slab(610,960,320)
			slab(380,510,320)
			slab(40,280,320)

func islands(first:int,count:int,y:int=560) -> void:
	for i in count:
		var a := first + i*240
		slab(a,a+140,y)

func lift_pair(a:int) -> void:
	pulleys.append(a)
	slab(a,a+220,500)
	slab(a+310,a+530,620)

func reset_room() -> void:
	super.reset_room()
	player.camera.position.x = 640
	history.clear()
	echo_sprite.hide()
	beats.clear()
	prediction = -1
	if level_number == 19:
		locked = true
		door.position = Vector2(140,320)
	# Show the first bridge state before the first physics step.
	advance_course(80)

func advance_course(x:float) -> void:
	player.camera.position.x = clampf(x,640,bounds.end.x-640)
	match level_number:
		16:
			bridge(400,4,1,since("beat",x>=240))
			landing_bait(1490)
			# Running straight into the second bridge misses the first downbeat.
			bridge(1800,3,1,since("rest",x>=1630),1.18)
			var t := since("lunge",x>=2670)
			var dx := 58*smoothstep(0.02,0.27,t)
			spikes(2830-dx,2890-dx,t)
		17:
			echo_run(x)
			if echo_sprite.visible and echo_sprite.position.y>=534:
				for a in ECHO_LEDGES:
					if echo_sprite.position.x>=a: drop(a)
			landing_bait(1500)
			spikes(1700,1750)
			echo_islands(1950,5)
			# The same echo that destroys the launch pad retracts the next
			# crusher. Leave a little before it arrives, or lose the floor.
			var release := since("release",broken.has(2430))
			ceiling(2670,2810,1,550-300*smoothstep(0.07,0.25,release))
			# The ghost steps on the switch behind the runner.
			spikes(3350,3410,since("switch",echo_sprite.visible and echo_sprite.position.x>=3000))
		18:
			counterweight(400,false)
			spikes(1220,1280)
			bridge(1580,3,1,since("beat",x>=1420))
			landing_bait(2410)
			counterweight(2700,true)
			spikes(3440,3490)
			if since("last",standing(3700))>=0.28: drop(3700)
		19:
			last_call(x)

# A full-speed jump at a harmless row predicts the landing, then grows teeth
# there. Releasing early or braking in the air lets the player change the answer.
func landing_bait(a:int) -> void:
	spikes(a,a+56,1,560,true)
	if prediction<0 and jump_x>=a-155 and jump_x<a+30:
		prediction = jump_x + player.velocity.x*0.70
		since("read",true)
	if prediction>=0:
		spikes(prediction-29,prediction+29,since("read")-0.32)

func bridge(first:int,count:int,dir:int,t:float,delay:float=0.36) -> void:
	const PERIOD := 240.0/260.0
	var phase := (maxf(t,0)-delay)/PERIOD
	for i in count:
		var a := first + i*240*dir
		var solid := posmod(floori(phase)+i,2)==0
		enable(a,solid)
		beats[a] = fposmod(phase,1.0)

func echo_run(x:float) -> void:
	if x<180 and history.is_empty(): return
	history.append(player.position)
	if history.size()<=ECHO_DELAY: return
	var past:Vector2 = history.pop_front()
	echo_sprite.position = past - Vector2(0,24)
	echo_sprite.flip_h = history[0].x >= past.x
	echo_sprite.frame = 2 if past.y<555 else (1 if int(clock*9)%2 else 3)
	echo_sprite.show()

func echo_islands(first:int,count:int) -> void:
	if not echo_sprite.visible: return
	for i in count:
		var a := first+i*240
		if echo_sprite.position.x>=a and echo_sprite.position.y>=534:
			drop(a)

func counterweight(a:int,reverse:bool) -> void:
	var t := since(str(a),standing(a))
	var travel := clampf(t/0.6,0,1)
	# The second pair only holds level for a moment before recoiling.
	if reverse: travel -= clampf((t-1.16)/0.32,0,1)
	floors[a].body.position.y = 500+60*travel
	floors[a+310].body.position.y = 620-60*travel
	var tip := 548-270*smoothstep(0.83,1.02,t)
	ceiling(a+222,a+308,1,tip)
	if reverse and t>1.30: drop(a)

func last_call(x:float) -> void:
	if not returning:
		echo_run(x)
		for a in [400,650,910,1150]:
			if since("stair"+str(a),standing(a))>0.50: drop(a)
		landing_bait(1480)
		echo_islands(1760,2)
		# The false row is followed by a real one at the next takeoff.
		spikes(1690,1730,since("second",x>=1570))
		# Jumping at the lift summons a low ceiling over its entrance.
		if jump_x>=2200 and jump_x<2440: since("roof",true)
		var roof := since("roof")
		if roof>=0 and roof<0.9: ceiling(2380,2450,roof,495)
		if standing(2440):
			returning = true
			echo_sprite.hide()
			since("lift",true)
	if returning:
		var t := since("lift")
		slide(2440,Vector2(0,-240),t,1.1)
		locked = t<1.1
		if t>=1.1:
			# No retreat to the lower lane once the lift docks.
			hit(Rect2(0,415,bounds.end.x,340))
			if t>1.65: block(bounds.end.x-(t-1.65)*248,bounds.end.x,850)
		if since("landing",standing(610)) > 1.16: drop(610)
		spikes(745,795,since("sting",x<=935),320)
		# A full jump off the crumbling tile lands just shy of the handle.
		spikes(176,208,since("handle",x<=340),320)
		if since("tile",standing(380))>=0.24: drop(380)
	bridge(2020,5,-1,since("back",returning and x<=2310))

func _draw() -> void:
	super._draw()
	for a in beats:
		var body:AnimatableBody2D = floors[a].body
		var y := body.position.y
		if not body.visible:
			for dx in range(0,140,20):
				paint(a+dx,y,12,4,INK)
				paint(a+dx,y+34,12,4,INK)
			paint(a,y,4,38,INK)
			paint(a+136,y,4,38,INK)
		# Two pips extinguish in sequence as the switch approaches.
		for i in 2:
			paint(a+56+i*18,y+14,10,10,LIT if beats[a]<(i+1)*0.5 else INK)
	for a in pulleys:
		paint(a+110,240,310,5,INK)
		for b in [a,a+310]:
			var wheel := Vector2(b+110,242)
			if floors[b].body.visible:
				paint(b+108,242,5,floors[b].body.position.y-242,INK)
			draw_circle(wheel,15,INK)
			draw_circle(wheel,8,LIT)
	if prediction>=0 and since("read")<0.32:
		paint(prediction-29,554,58,6,INK)
	if level_number==17:
		for a in [2430,2910]:
			if not broken.has(a): paint(a+60,554,36,6,INK)
	if level_number==19:
		paint(2440,320,6,240,INK)
		paint(2654,320,6,240,INK)
		if returning and since("lift")>=1.1:
			paint(0,415,bounds.end.x,350,INK)
