class_name Backdrop
extends Control
## The room itself: one flat amber field with a barely-there vignette.
## No parallax scenery, no stars, no dust -- Level Devil leaves the space empty
## so every platform edge and trap reads instantly.

@export var room_color := TilePainter.ROOM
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
	draw_texture_rect(_shade, Rect2(0.0, 0.0, 640.0, 360.0), false)
