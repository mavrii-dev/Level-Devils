extends "res://scripts/episode.gd"
## The exit has grown a face. Bait its fist onto each seal, then dodge.
const SEALS := [326,952,640]
const BRASS := Color("ffb337")
const FIRE := Color("ff5025")
const IRON := Color("411427")
const NIGHT := Color("260f21")
enum Mode { INTRO, TRACK, WARN, SLAM, STUN, FALL, OPEN }
var mode := Mode.INTRO
var timer := 0.0
var locks := 3
var target := 640.0
var fist_y := 288.0
var waves: Array[float] = []
var arm_side := 1
var cycles := 0
var struck := false

func _build() -> void:
	slab(0,1280)
	door_origin = Vector2(640,560)

func reset_room() -> void:
	super.reset_room()
	mode = Mode.INTRO
	timer = 0
	locks = 3
	target = 640
	fist_y = 288
	arm_side = 1
	cycles = 0
	struck = false
	waves.clear()
	locked = true

func _begin(next: Mode) -> void:
	mode = next
	timer = 0
	match mode:
		Mode.TRACK:
			cycles += 1
			arm_side = -1 if cycles%2 else 1
			struck = false
		Mode.WARN:
			AudioManager.play_sfx("door_dash")
		Mode.STUN:
			player.camera.shake(5,0.22)
			AudioManager.play_sfx("block_slam")
			PixelBurst.spawn(fx,Vector2(target,548),BRASS,22,240,6,0.5,620,Vector2.UP,150)
			struck = absf(target-SEALS[3-locks]) <= 66
			if struck:
				locks -= 1
				AudioManager.play_sfx("coin")
		Mode.FALL:
			AudioManager.play_sfx("crumble_fall")
			player.camera.shake(6,0.48)
			PixelBurst.spawn(fx,Vector2(640,350),FIRE,46,350,10,1.15,500,Vector2.UP,360)
		Mode.OPEN:
			AudioManager.play_sfx("door_open")
			locked = false

func advance_course(x: float) -> void:
	timer += get_physics_process_delta_time()
	waves.clear()
	match mode:
		Mode.INTRO:
			if x>=190: _begin(Mode.TRACK)
		Mode.TRACK:
			target = clampf(x,70,1210)
			fist_y = 281+sin(clock*6)*8
			# Later patterns sweep the floor while the fist tracks the runner.
			if locks<3:
				var dir := 1 if locks==2 else -1
				var lead := 475*timer
				_wave(lead if dir==1 else 1280-lead)
				if locks==1: _wave(1280-lead+500)
			if timer>=track_duration(): _begin(Mode.WARN)
		Mode.WARN:
			fist_y = 282-32*timer/warning_duration()
			if timer>=warning_duration(): _begin(Mode.SLAM)
		Mode.SLAM:
			fist_y = 250+310*pow(minf(1,timer/0.18),2)
			_fist_hit()
			if timer>=0.18 and player.alive: _begin(Mode.STUN)
		Mode.STUN:
			fist_y = 560-274*smoothstep(0.45,1.05,timer)
			_fist_hit()
			if timer>=1.15: _begin(Mode.FALL if locks==0 else Mode.TRACK)
		Mode.FALL:
			if timer>=1.2: _begin(Mode.OPEN)

func track_duration() -> float:
	return 2.65 if locks==3 else (3.2 if locks==2 else 4.05)

func warning_duration() -> float:
	return 0.48+locks*0.11

func _fist_hit() -> void:
	hit(Rect2(target-68,fist_y-94,136,94))

func _wave(x: float) -> void:
	if x < 0 or x > 1280: return
	waves.append(x)
	hit(Rect2(x-22,522,44,38))

func draw_gate() -> void:
	if mode==Mode.OPEN:
		super.draw_gate()

func _draw() -> void:
	# Basalt pillars, furnace and hanging gate sit behind all live threats.
	paint(0,198,1280,362,Color("f88c41"))
	for i in 12:
		var x := i*112
		var h := 96+posmod(i*71,170)
		paint(x,560-h,72,h,Color("e76831"))
		paint(x-6,552-h,84,10,Color("e76831"))
	if mode!=Mode.OPEN:
		var fall := pow(timer/1.2,2)*410 if mode==Mode.FALL else 0.0
		_face(Vector2(640,318+fall))
	super._draw()
	paint(24,560,1232,12,IRON)
	paint(24,572,1232,190,NIGHT)
	for i in 3:
		var active := i==3-locks
		var x: int = SEALS[i]
		paint(x-68,554,136,18,BRASS if active else IRON)
		for j in 6:
			paint(x-57+j*20,558,12,8,LIT if active else NIGHT)
		if active:
			for j in 5: paint(x-15+j*3,508+j*4+4*sin(clock*6),30-j*6,4,LIT)
	if mode in [Mode.TRACK,Mode.WARN,Mode.SLAM,Mode.STUN]:
		_draw_fist()
	for x in waves:
		for i in 5:
			var h := 40-absf(i-2)*7
			paint(x-25+i*10,560-h,10,h,IRON)
			paint(x-23+i*10,566-h,6,h-6,FIRE)
	for i in 3:
		paint(497+i*98,607,90,20,IRON)
		paint(501+i*98,611,82,12,FIRE if i<locks else NIGHT)
	var cue := "BAIT THE FIST ONTO GOLD"
	match mode:
		Mode.WARN,Mode.SLAM: cue = "DODGE!"
		Mode.STUN: cue = "SEAL BROKEN" if struck else "AIM FOR GOLD"
		Mode.FALL,Mode.OPEN: cue = "GATE OPEN"
		Mode.TRACK:
			if not waves.is_empty(): cue = "JUMP THE WAVE"
	draw_string(UiStyle.bold(),Vector2(0,671),cue,HORIZONTAL_ALIGNMENT_CENTER,1280,20,LIT)

func _draw_fist() -> void:
	var hot := mode==Mode.WARN or mode==Mode.SLAM
	if mode in [Mode.TRACK,Mode.WARN]:
		var width := 136*clampf(timer/track_duration(),0,1)
		paint(target-68,544,136,8,IRON)
		paint(target-68,544,136 if hot else width,8,FIRE if hot else LIT)
		for y in range(int(fist_y),540,24):
			for side in [-68,64]: paint(target+side,y,4,12,FIRE if hot else IRON)
	paint(target-23,198,46,fist_y-198,IRON)
	paint(target-14,198,10,fist_y-198,Color("8b3431"))
	paint(target-70,fist_y-96,140,96,NIGHT)
	paint(target-64,fist_y-90,128,20,FIRE if hot else BRASS)
	for i in 4:
		paint(target-64+i*32,fist_y-64,28,58,Color("983b30"))
		paint(target-64+i*32,fist_y-64,28,12,Color("df6331"))
	paint(target+arm_side*52-17,fist_y-70,34,42,IRON)

func _face(c: Vector2) -> void:
	draw_set_transform(c.round())
	var flash := struck and mode==Mode.STUN and timer<0.24
	var shell := LIT if flash else IRON
	paint(-128,-74,256,160,NIGHT)
	paint(-110,-98,220,192,shell)
	paint(-80,-116,160,18,shell)
	paint(-94,-56,188,130,NIGHT)
	for side in [-1,1]:
		for i in 6:
			paint(side*(113+9*i)-16,-58-i*11,32-i*4,36-i*3,BRASS)
		var ex: int = side*50
		paint(ex-29,-26,58,36,FIRE)
		var look := clampf((player.position.x-640)/26,-16,16)
		paint(ex-6+look,-22,12,27,LIT)
		for i in 6:
			paint(ex+side*(i*10-25)-5,-25-i*5,10,16,shell)
		for i in 3:
			paint(side*(14+i*24)-8,38,16,14+8*i,LIT)
	paint(-18,-93,36,26,BRASS)
	paint(-7,-74,14,17,BRASS)
	for i in 3-locks:
		for j in 5: paint(-88+i*82+j%2*6,-80+j*10,8,12,NIGHT)
	draw_set_transform(Vector2.ZERO)
