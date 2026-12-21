extends Control

signal chosen(room: int)

const RUNNER := preload("res://assets/sprites/levil_devil/player.png")
const LAND := Color("ffac34")
const RIM := Color("cf7d18")
const GLOW := Color("fffa80")
const PAPER := Color("fff1c5")
# Each point is the threshold of a cave. Bends specify the route between them.
const STOPS := [
	Vector2(104,149), Vector2(154,103), Vector2(181,149), Vector2(131,196),
	Vector2(181,222), Vector2(159,273), Vector2(225,241), Vector2(221,184),
	Vector2(266,126), Vector2(287,197), Vector2(314,266), Vector2(352,212),
	Vector2(404,242), Vector2(417,184), Vector2(403,129), Vector2(462,152),
	Vector2(474,207), Vector2(527,233), Vector2(541,177)
]
const BENDS := [
	Vector2(114,109), Vector2(193,105), Vector2(171,178), Vector2(146,218),
	Vector2(142,244), Vector2(199,279), Vector2(238,214), Vector2(214,143),
	Vector2(291,149), Vector2(303,221), Vector2(316,221), Vector2(379,206),
	Vector2(431,231), Vector2(380,157), Vector2(442,119), Vector2(452,185),
	Vector2(494,238), Vector2(549,218)
]
var current := 1
var advancing := false
var travel := 0.0
var clock := 0.0
var hovered := 0
static var terrain: ImageTexture

func _ready() -> void:
	var banner := preload("res://scripts/UI/flame_banner.gd").new()
	banner.position = Vector2(120,-14)
	banner.scale = Vector2.ONE * 0.625
	add_child(banner)
	banner.mouse_filter = MOUSE_FILTER_IGNORE
	current = GameManager.continue_room()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_exited.connect(func(): hovered = 0)
	if terrain == null:
		terrain = ImageTexture.create_from_image(_landscape())

func room_position(room: int) -> Vector2:
	return STOPS[room-1]

func route(room: int, t: float) -> Vector2:
	var bend: Vector2 = BENDS[room-1]
	return room_position(room).lerp(bend,t).lerp(bend.lerp(room_position(room+1),t),t)

func _process(delta: float) -> void:
	clock += delta
	queue_redraw()

func advance(room: int) -> void:
	advancing = true
	current = room
	var tween := create_tween()
	tween.tween_interval(0.16)
	tween.tween_property(self, "travel", 1.0, 0.60)
	tween.tween_callback(func():
		current += 1
		travel = 0.0
	)
	tween.tween_interval(0.30)
	await tween.finished

func _gui_input(event: InputEvent) -> void:
	if advancing or GameManager.is_transitioning():
		return
	if not (event is InputEventMouse or event is InputEventScreenTouch):
		return
	hovered = 0
	var nearest := 25.0
	for n in range(1, GameManager.level_count()+1):
		var distance := (room_position(n) - Vector2(0,8)).distance_to(event.position)
		if distance < nearest:
			nearest = distance
			hovered = n if n == current or GameManager.has_record(n) else 0
	mouse_default_cursor_shape = CURSOR_POINTING_HAND if hovered else CURSOR_ARROW
	var click: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed
	var tap: bool = event is InputEventScreenTouch and event.pressed
	if hovered and (click or tap):
		chosen.emit(hovered)
		accept_event()

func _draw() -> void:
	draw_texture(terrain, Vector2.ZERO)
	draw_string(UiStyle.bold(), Vector2(461,104), str(GameManager.lifetime_deaths), HORIZONTAL_ALIGNMENT_CENTER, 80, 12, Color("85400c"))
	for n in range(1, STOPS.size()+1):
		if n == current or n == hovered or GameManager.has_record(n):
			_light_cave(n)
	_runner()
	if advancing:
		draw_string(UiStyle.bold(), Vector2(0,338), Locale.fmt("ROOM %02d  //  %s", [current, Locale.t(GameManager.level_title(current))]), HORIZONTAL_ALIGNMENT_CENTER, 640, 16, PAPER)

func _light_cave(n: int) -> void:
	var p := room_position(n)
	var active := current == n or hovered == n
	var color := GLOW if active else Color("ae3614")
	var w := 15 if n == STOPS.size() else 9
	draw_rect(Rect2(p.x-w,p.y-14,2*w,14),color)
	draw_rect(Rect2(p.x-w+2,p.y-18,2*w-4,4),color)
	draw_rect(Rect2(p.x-w+5,p.y-20,2*w-10,2),color)
	if GameManager.has_record(n) and n != current:
		for i in 3:
			draw_rect(Rect2(p.x-5+i*2,p.y-9+i*2,3,3), PAPER)
		for i in 5:
			draw_rect(Rect2(p.x-1+i*2,p.y-5-i*2,3,3), PAPER)

func _runner() -> void:
	var pos := room_position(current)
	var frame := 0
	var right := current == STOPS.size() or room_position(current+1).x > pos.x
	if travel > 0:
		pos = route(current,travel)
		frame = 1 if int(travel*8)%2 == 0 else 3
		pos.y -= absf(sin(travel*PI*4))*2
	else:
		var y := pos.y - 37 + roundf(2*sin(clock*5))
		for i in 4:
			draw_rect(Rect2(pos.x-8+i*2, y+i*2, 16-i*4, 2), Color("ac5112"))
			draw_rect(Rect2(pos.x-7+i*2, y+i*2-1, 14-i*4, 2), GLOW)
	var height := 26 + roundi(sin(clock*4))
	draw_set_transform(pos.round()+Vector2(0,2), 0, Vector2(-1 if right else 1, 1))
	draw_texture_rect_region(RUNNER, Rect2(-8,-height,16,height), Rect2(frame*40,0,40,64))
	draw_set_transform(Vector2.ZERO)

# Paint the cliffs on a two-pixel grid, once for all menu and transition scenes.
func _rock(img: Image, outline: PackedVector2Array, color: Color, depth := 0) -> void:
	var bounds := Rect2(outline[0], Vector2.ZERO)
	for p in outline:
		bounds = bounds.expand(p)
	for y in range(int(bounds.position.y),int(bounds.end.y),2):
		for x in range(int(bounds.position.x),int(bounds.end.x),2):
			if Geometry2D.is_point_in_polygon(Vector2(x,y),outline):
				if depth:
					img.fill_rect(Rect2i(x,y+2,2,depth),RIM)
				img.fill_rect(Rect2i(x,y,2,2),color)

func _landscape() -> Image:
	var img := Image.create(640,360,false,Image.FORMAT_RGBA8)
	img.fill(Color("6b1405"))
	# Layered banks of red clouds framing the island.
	for side in 2:
		for layer in 3:
			var color: Color = [Color("541004"),Color("942709"),Color("ce4d28")][layer]
			for i in 7:
				var base := 12 + i*62 - layer*8 + side*14
				var width := 52 - layer*14 + roundi(13*sin(i*7.8+layer+side*2))
				for y in range(maxi(0,base-50),mini(360,base),2):
					var radius := sqrt(maxf(0,1-pow((base-y)/50.0,2)))
					var span := roundi(width*radius/2)*2
					img.fill_rect(Rect2i(640-span if side else 0,y,span,2),color)
	_rock(img,[
		Vector2(58,147),Vector2(89,110),Vector2(114,97),Vector2(136,71),Vector2(170,68),
		Vector2(201,82),Vector2(234,73),Vector2(272,80),Vector2(319,98),Vector2(305,132),
		Vector2(297,158),Vector2(325,167),Vector2(351,157),Vector2(358,120),Vector2(392,90),
		Vector2(432,94),Vector2(453,113),Vector2(489,125),Vector2(500,144),Vector2(558,141),
		Vector2(582,166),Vector2(572,192),Vector2(601,220),Vector2(568,218),Vector2(550,251),
		Vector2(511,259),Vector2(471,242),Vector2(436,265),Vector2(401,278),Vector2(366,266),
		Vector2(343,292),Vector2(297,299),Vector2(264,275),Vector2(248,254),Vector2(217,273),
		Vector2(187,301),Vector2(143,302),Vector2(105,271),Vector2(127,240),Vector2(88,221),
		Vector2(96,188),Vector2(66,173)
	], LAND, 12)
	_rock(img,[Vector2(457,80),Vector2(488,63),Vector2(521,66),Vector2(550,85),Vector2(530,105),Vector2(491,113),Vector2(467,98)],LAND,8)
	# Tombstone and skull above the lifetime death count.
	for box in [Rect2i(489,67,24,21),Rect2i(493,63,16,6),Rect2i(486,85,30,4)]:
		img.fill_rect(box,Color("655054"))
	for box in [Rect2i(494,71,14,9),Rect2i(497,69,8,13)]:
		img.fill_rect(box,Color("b69b89"))
	for x in [496,503]:
		img.fill_rect(Rect2i(x,74,3,3),Color("655054"))
	for n in range(1,STOPS.size()):
		for i in 72:
			var p := route(n,i/72.0)
			var normal := (route(n,(i+1)/72.0)-p).normalized().orthogonal()
			for sign_dir in [-1,1]:
				if (i+sign_dir*7+n*3)%29 < 5:
					continue
				var v: Vector2 = (p+normal*sign_dir*4).round()
				img.fill_rect(Rect2i(Vector2i(v),Vector2i(2,2)),RIM)
	for n in range(1,STOPS.size()+1):
		_cave(img,Vector2i(room_position(n)),n == STOPS.size())
	return img

func _cave(img: Image, p: Vector2i, last: bool) -> void:
	var w := 15 if last else 9
	var shadow := Color("a4610e")
	if last:
		for side in [-1,1]:
			for i in 6:
				var horn := p + Vector2i(side*(14+i)-3,-20-i*2)
				img.fill_rect(Rect2i(horn,Vector2i(7-i,5)),shadow)
	for layer in [3,0]:
		var color := RIM if layer else shadow
		for step in 4:
			var radius: int = w + layer - [0,2,5,7][step]
			var height: int = [14,18,20,21][step] + layer
			img.fill_rect(Rect2i(p.x-radius,p.y-height,radius*2,height),color)
	img.fill_rect(Rect2i(p.x-w-5,p.y,w*2+10,2),RIM)
	for i in 9:
		var dx := (i*13+p.y)%(2*w+14)-w-7
		img.fill_rect(Rect2i(p.x+dx,p.y+2+(i*7+p.x)%4,2,1),RIM)
