class_name BlinkPlatform
extends StaticBody2D
## A timed card that flickers, then disappears until the next attempt.
## Origin = TOP-LEFT corner like GroundBlock.

@export var size := Vector2(128, 24):
	set(value):
		size = value
		if is_node_ready():
			_rebuild()
@export var on_time := 2.6
@export var warning_time := 0.5
@export var phase := 0.0

var _t := 0.0
var _solid := true
var _shape: CollisionShape2D


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	add_to_group("traps")
	add_to_group("blink_platforms")
	_shape = get_node_or_null("Shape") as CollisionShape2D
	if _shape == null:
		_shape = CollisionShape2D.new()
		_shape.name = "Shape"
		add_child(_shape)
	_rebuild()
	reset_trap()


func _rebuild() -> void:
	if _shape != null:
		var box := RectangleShape2D.new()
		box.size = size
		_shape.shape = box
		_shape.position = size * 0.5
	queue_redraw()


func _physics_process(delta: float) -> void:
	if not _solid:
		return
	_t += delta
	var left := time_until_off()
	if left <= 0.0:
		_solid = false
		Trap.set_shape_enabled(_shape, false)
		modulate.a = 0.0
	elif left < warning_time:
		modulate.a = 0.45 + 0.55 * absf(sin(_t * 34.0))


func _draw() -> void:
	# Cream slab with a red card frame and golden pips: a playing card you can stand on.
	TilePainter.draw_cream_block(self, Rect2(Vector2.ZERO, size))
	var inset := 3.0
	draw_rect(Rect2(inset, inset, size.x - inset * 2.0, size.y - inset * 2.0), TilePainter.RED_HOT, false, 1.0)
	var pip_y := size.y * 0.5
	var count := 3
	for i in count:
		var cx := size.x * float(i + 1) / float(count + 1)
		var r := 4.0
		var pts := PackedVector2Array([
			Vector2(cx, pip_y - r), Vector2(cx + r, pip_y),
			Vector2(cx, pip_y + r), Vector2(cx - r, pip_y),
		])
		draw_colored_polygon(pts, TilePainter.RED)


func is_solid() -> bool:
	return _solid


func time_until_off() -> float:
	return maxf(on_time - _t - phase, 0.0)


func reset_trap() -> void:
	_t = 0.0
	_solid = true
	modulate.a = 1.0
	Trap.set_shape_enabled(_shape, true)
