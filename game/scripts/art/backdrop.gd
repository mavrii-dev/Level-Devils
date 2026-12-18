class_name Backdrop
extends Control
## The room itself: one flat field in the room's signature colour plus a barely-there
## vignette. No parallax scenery, no stars, no dust -- Level Devil leaves the space empty
## so every platform edge and trap reads instantly. Each room can still set a different
## `room_color` and a faint low-contrast `motif` so rooms have their own mood.

@export var room_color := TilePainter.ROOM
## Faint theme silhouette painted into the field: "none", "clock", "cards" or "bars".
@export_enum("none", "clock", "cards", "bars") var motif := "none"
## Kept so older scenes keep loading; the room never scrolls on its own.
@export var auto_scroll_speed := 0.0
@export var follow_camera := true
@export var show_dust := false
@export var far_factor := 0.16
@export var mid_factor := 0.42

var _shade: Texture2D = preload("res://assets/backgrounds/bg_room.png")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED


func _draw() -> void:
	draw_rect(Rect2(0.0, 0.0, 640.0, 360.0), room_color, true)
	draw_motif()
	draw_texture_rect(_shade, Rect2(0.0, 0.0, 640.0, 360.0), false)


func draw_motif() -> void:
	match motif:
		"clock":
			# Detention-hall wall clock, way off in the haze.
			var pale := room_color.lightened(0.16)
			var dark := room_color.darkened(0.16)
			var c := Vector2(492.0, 96.0)
			draw_arc(c, 122.0, 0.0, TAU, 48, pale, 10.0, true)
			draw_arc(c, 104.0, 0.0, TAU, 48, dark, 2.0, true)
			for i in 12:
				var a := TAU * float(i) / 12.0
				var inner := c + Vector2(cos(a), sin(a)) * 86.0
				var outer := c + Vector2(cos(a), sin(a)) * 100.0
				draw_line(inner, outer, pale, 4.0 if i % 3 == 0 else 2.0)
			draw_line(c, c + Vector2(46.0, -28.0), dark, 7.0, true)
			draw_line(c, c + Vector2(-22.0, 64.0), dark, 5.0, true)
			draw_circle(c, 8.0, pale)
			# faint wainscot band
			draw_rect(Rect2(0.0, 300.0, 640.0, 3.0), dark, true)
		"cards":
			# Card-room pips drifting in the haze.
			var pale := room_color.lightened(0.15)
			var dark := room_color.darkened(0.13)
			var centers := [Vector2(84.0, 88.0), Vector2(238.0, 208.0), Vector2(412.0, 74.0), Vector2(566.0, 214.0)]
			for i in centers.size():
				var c: Vector2 = centers[i]
				var r := 34.0 + 8.0 * float(i % 2)
				if i % 2 == 0:
					var pts := PackedVector2Array([
						c + Vector2(0, -r), c + Vector2(r * 0.72, 0),
						c + Vector2(0, r), c + Vector2(-r * 0.72, 0),
					])
					draw_colored_polygon(pts, pale)
					draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), dark, 3.0, true)
				else:
					# club: three circles + stem
					draw_circle(c + Vector2(0, -r * 0.45), r * 0.45, pale)
					draw_circle(c + Vector2(-r * 0.5, r * 0.1), r * 0.42, pale)
					draw_circle(c + Vector2(r * 0.5, r * 0.1), r * 0.42, pale)
					var stem := PackedVector2Array([
						c + Vector2(-r * 0.2, r * 0.36), c + Vector2(r * 0.2, r * 0.36),
						c + Vector2(r * 0.42, r), c + Vector2(-r * 0.42, r),
					])
					draw_colored_polygon(stem, pale)
			# roulette rings in the corner
			draw_arc(Vector2(40.0, 330.0), 110.0, 0.0, TAU, 40, dark, 6.0, true)
			draw_arc(Vector2(40.0, 330.0), 78.0, 0.0, TAU, 32, pale, 3.0, true)
		"bars":
			# Last corridor: heavy gate shadows and a shaft of light.
			var dark := room_color.darkened(0.18)
			var pale := room_color.lightened(0.1)
			for i in 17:
				var bx := 12.0 + i * 40.0
				draw_rect(Rect2(bx, 0.0, 10.0, 360.0), dark, true)
			draw_rect(Rect2(0.0, 0.0, 640.0, 20.0), dark, true)
			draw_rect(Rect2(0.0, 322.0, 640.0, 6.0), dark, true)
			var beam := PackedVector2Array([
				Vector2(260.0, 0.0), Vector2(360.0, 0.0),
				Vector2(520.0, 360.0), Vector2(300.0, 360.0),
			])
			draw_colored_polygon(beam, Color(pale, 0.10))
