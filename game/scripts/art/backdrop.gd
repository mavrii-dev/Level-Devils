class_name Backdrop
extends Control
@export var chapter := 0

@export var room_color := TilePainter.ROOM
## Faint theme silhouette painted into the field: "none", "clock", "cards" or "bars".
@export_enum("none", "clock", "cards", "bars", "dawn") var motif := "none"
## Kept so older scenes keep loading; the room never scrolls on its own.
@export var auto_scroll_speed := 0.0
@export var follow_camera := true
@export var show_dust := false
@export var far_factor := 0.16
@export var mid_factor := 0.42

# Scenery is static and low contrast. Dark ink is reserved for playable geometry.
const SKIES := [
	"ffcf48","ffcc6a","ffd570","ffa654","fed584","ffb960","ffda58","fbbd80",
	"ffc888","ffe5a2","ffbd6b","ffac65","ffda83","f7c49e","ffad51","f9c595",
	"eebca7","ffce77","ffad75","ffca5c","ffd998","ff9967","eab6ba","ffdfa1",
	"ffb675","f3c6ae","ff9952","f8c99b","ffd260","ff973c","ffe394","d3c5ef"
]

func _draw() -> void:
	if not get_parent() is CanvasLayer or not get_parent().get_parent() is Level:
		draw_rect(Rect2(0,0,640,360),room_color)
		draw_rect(Rect2(0,276,640,84),TilePainter.WALL)
		return
	var n: int = get_parent().get_parent().level_number
	var sky := Color(SKIES[n-1])
	draw_rect(Rect2(0,0,640,360),sky)
	var shade := sky.lerp(Color("802332"),0.12)
	var light := sky.lerp(Color("fff9be"),0.38)
	match n:
		1,4,12,22,27:
			# A sunrise gives way to smoke stacks and the furnace.
			draw_circle(Vector2(488-10*n,95),33+n,light)
			for i in 34:
				var h := 26+posmod(i*47+n*15,66)
				draw_rect(Rect2(i*20,218-h,20,h+142),shade)
				if n>=12 and i%5==0:
					draw_rect(Rect2(i*20,80,10,170),shade)
					draw_rect(Rect2(i*20-3,77,16,8),shade)
		2,5,8,13,24:
			# Suspension cables in the rooms where the footing gives way.
			for i in 6:
				var x := 26+i*118
				var h := 50+posmod(83*i+n*13,85)
				draw_rect(Rect2(x,h,9,300),shade)
				for j in 2:
					draw_line(Vector2(x+4,h),Vector2(x-71+j*149,h+73),shade,3)
		3,10,16,18,25:
			var center := Vector2(320,118)
			if n in [10,16]:
				draw_arc(center,66,0,TAU,48,shade,4)
				for i in 12:
					var axis := Vector2.RIGHT.rotated(TAU*i/12)
					draw_line(center+axis*54,center+axis*61,shade,4)
				draw_line(center,center+Vector2(-30,-20),shade,5)
				draw_line(center,center+Vector2(16,-47),shade,3)
			else:
				for i in 4:
					var c := Vector2(69+i*163,90+((n*17+i*37)%64))
					draw_line(Vector2(c.x,34),c,shade,4)
					draw_circle(c,34,shade)
					draw_circle(c,24,sky)
					for j in 6:
						draw_line(c,c+Vector2.RIGHT.rotated(j*TAU/6)*25,shade,4)
		6,9,15,19,23,28,29,31,32:
			# Receding doorways echo rooms where the exit changes sides.
			var pitch := 76+n*2
			for i in 9:
				var x := i*pitch
				var y := 105+posmod(n*61+i*23,54)
				draw_circle(Vector2(x,y),pitch*0.33,shade)
				draw_rect(Rect2(x-pitch*0.33,y,pitch*0.66,260),shade)
				draw_circle(Vector2(x,y),pitch*0.26,sky)
				draw_rect(Rect2(x-pitch*0.26,y,pitch*0.52,260),sky)
		7,11,14,17,20,21,26:
			for i in 10:
				var x := i*72
				var y := 70+posmod(i*43+n*32,70)
				for j in 3:
					draw_rect(Rect2(x+j*9,y-j*5,6,250),shade)
	draw_rect(Rect2(0,0,640,34),TilePainter.WALL)
