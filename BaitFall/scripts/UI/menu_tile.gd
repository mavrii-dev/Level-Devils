class_name MenuTile
extends Button
## Compact map controls. Narrow tiles use the icon and localized tooltip.
const FONT := preload("res://assets/fonts/Silkscreen-Bold.ttf")

@export var kind := "play"        # play | rooms | settings | credits | quit
@export var tile_label := "PLAY"
var accent := Color("bd6d14")

var _hover := false


func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	focus_entered.connect(_set_hover.bind(true))
	focus_exited.connect(_set_hover.bind(false))
	mouse_entered.connect(_set_hover.bind(true))
	mouse_exited.connect(_set_hover.bind(false))
	button_down.connect(queue_redraw)
	button_up.connect(queue_redraw)
	resized.connect(queue_redraw)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	add_theme_color_override("font_color", Color(0, 0, 0, 0))
	Locale.changed.connect(queue_redraw)
	queue_redraw()


func _set_hover(value: bool) -> void:
	_hover = value
	queue_redraw()


func _draw() -> void:
	var lit := _hover or has_focus() or button_pressed
	var base := Color("5525a1") if kind == "play" else accent
	var ink := Color("fff47b")
	draw_rect(Rect2(0,3,size.x,size.y),base.darkened(0.35))
	draw_rect(Rect2(Vector2.ZERO,size),base.lightened(0.12) if lit else base)
	if lit:
		draw_rect(Rect2(Vector2.ZERO,size),ink,false,2)
	var compact := size.x < 50
	draw_set_transform(Vector2(size.x/2 if compact else 17,16),0,Vector2.ONE * 0.75)
	_draw_icon(Rect2())
	draw_set_transform(Vector2.ZERO)
	if not compact:
		draw_string(FONT,Vector2(29,20),Locale.t(tile_label),HORIZONTAL_ALIGNMENT_CENTER,
			size.x-34,Locale.label_size(8),ink)


func _draw_icon(body: Rect2) -> void:
	var c := body.get_center()
	var red := Color("fff47b")
	match kind:
		"play":
			var pts := PackedVector2Array([
				Vector2(c.x - 7.0, c.y - 11.0),
				Vector2(c.x + 11.0, c.y),
				Vector2(c.x - 7.0, c.y + 11.0),
			])
			draw_colored_polygon(pts, red)
			draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[0]]), TilePainter.RED_DEEP, 2.0)
		"rooms":
			# two by two little doorways: one of them is lying to you
			for i in 4:
				var rx := c.x - 13.0 + float(i % 2) * 14.0
				var ry := c.y - 13.0 + float(i / 2) * 14.0
				draw_rect(Rect2(rx, ry, 12.0, 12.0), red, true)
				if i == 3:
					# the fake one: hollow, with a tiny taunt notch
					draw_rect(Rect2(rx + 3.0, ry + 4.0, 6.0, 5.0), accent, true)
					draw_rect(Rect2(rx + 5.0, ry + 6.0, 2.0, 3.0), red, true)
				else:
					draw_rect(Rect2(rx + 3.0, ry + 3.0, 6.0, 6.0), accent, true)
					draw_rect(Rect2(rx + 3.0, ry + 3.0, 6.0, 2.0), accent, true)
		"settings":
			# three sliders with chunky knobs
			for i in 3:
				var y := c.y - 10.0 + float(i) * 10.0
				draw_rect(Rect2(c.x - 13.0, y, 26.0, 3.0), red, true)
				var kx: float = c.x - 13.0 + float([4.0, 15.0, 8.0][i])
				draw_rect(Rect2(kx - 3.0, y - 3.0, 7.0, 9.0), red, true)
				draw_rect(Rect2(kx - 1.0, y, 3.0, 3.0), accent, true)
		"credits":
			# page with three lines
			draw_rect(Rect2(c.x - 10.0, c.y - 13.0, 20.0, 26.0), red, true)
			draw_rect(Rect2(c.x - 7.0, c.y - 10.0, 14.0, 20.0), accent, true)
			for i in 3:
				draw_rect(Rect2(c.x - 5.0, c.y - 7.0 + float(i) * 5.0, 10.0, 2.0), red, true)
		"quit":
			# doorway: dark opening with a cheeky arrow leaving it
			draw_rect(Rect2(c.x - 11.0, c.y - 13.0, 14.0, 26.0), red, true)
			draw_rect(Rect2(c.x - 8.0, c.y - 10.0, 8.0, 20.0), accent, true)
			draw_rect(Rect2(c.x + 1.0, c.y - 2.0, 7.0, 4.0), red, true)
			var head := PackedVector2Array([
				Vector2(c.x + 3.0, c.y - 7.0),
				Vector2(c.x + 11.0, c.y),
				Vector2(c.x + 3.0, c.y + 7.0),
			])
			draw_colored_polygon(head, red)
