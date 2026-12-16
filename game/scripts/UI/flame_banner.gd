class_name FlameBanner
extends Control
## The red title band from Level Devil's menu: a solid deep-red block whose
## lower edge burns into the amber room. Deterministic jagged teeth with a slow
## flicker so the menu breathes without any scenery.

@export var banner_color := TilePainter.RED
@export var edge_color := TilePainter.RED_HOT
@export var band_height := 110.0
@export var tooth := 14.0

var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(true)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var w := size.x
	draw_rect(Rect2(0.0, 0.0, w, band_height), banner_color, true)
	# a hair of lighter red along the top edge keeps the band from going flat
	draw_rect(Rect2(0.0, 0.0, w, 3.0), edge_color, true)

	var x := -tooth
	var i := 0
	while x < w + tooth:
		var n: float = sin(float(i) * 12.9898 + 4.1414) * 43758.5453
		var r: float = n - floor(n)
		var h: float = tooth * (0.45 + r * 0.9) + sin(_t * 2.0 + float(i) * 0.7) * 1.5
		var pts := PackedVector2Array([
			Vector2(x, band_height - 1.0),
			Vector2(x + tooth * 0.5, band_height + h),
			Vector2(x + tooth, band_height - 1.0),
		])
		draw_colored_polygon(pts, banner_color)
		x += tooth
		i += 1
