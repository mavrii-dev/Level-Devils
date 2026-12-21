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

func _draw() -> void:
	# Flat playfield. Keep the HUD away from the jump arc.
	draw_rect(Rect2(0,0,640,360),TilePainter.ROOM)
	if get_parent() is CanvasLayer:
		draw_rect(Rect2(0,0,640,34),TilePainter.WALL)
	else:
		draw_rect(Rect2(0,276,640,84),TilePainter.WALL)
