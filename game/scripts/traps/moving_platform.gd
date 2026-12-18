class_name MovingPlatform
extends AnimatableBody2D
## A real moving slab. It travels back and forth between its home and home + travel,
## pausing at both ends. AnimatableBody2D with sync_to_physics carries the player.
## Origin = top-left corner (same convention as ground slabs).

@export var size := Vector2(112, 24):
	set(value):
		size = value
		if is_node_ready():
			_rebuild()
@export var travel := Vector2(160, 0)
@export var speed := 90.0
@export var pause_time := 0.35
@export var start_delay := 0.0

var _home := Vector2.ZERO
var _progress := 0.0
var _dir := 1.0
var _pause := 0.0
var _shape: CollisionShape2D
var _needs_snap := false


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	sync_to_physics = true
	add_to_group("traps")
	add_to_group("moving_platforms")
	_home = position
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
	if _needs_snap:
		_needs_snap = false
		position = _home
	if _pause > 0.0:
		_pause -= delta
		return
	var length := travel.length()
	if length < 0.5:
		return
	_progress += _dir * speed * delta / length
	if _progress >= 1.0:
		_progress = 1.0
		_dir = -1.0
		_pause = pause_time
	elif _progress <= 0.0:
		_progress = 0.0
		_dir = 1.0
		_pause = pause_time
	position = _home + travel * _progress


func reset_trap() -> void:
	_progress = 0.0
	_dir = 1.0
	_pause = start_delay
	# AnimatableBody2D with sync_to_physics ignores teleports made from a process
	# callback, so apply the snap on the next physics tick.
	_needs_snap = true


func progress() -> float:
	return _progress


func _draw() -> void:
	TilePainter.draw_cream_block(self, Rect2(Vector2.ZERO, size))
	# Red mechanical arrows stamped into the slab so it reads as a moving part.
	var mid := size * 0.5
	var dir := signf(travel.x if absf(travel.x) > absf(travel.y) else travel.y)
	if dir == 0.0:
		dir = 1.0
	if absf(travel.x) >= absf(travel.y):
		for i in 3:
			var cx := size.x * float(i + 1) / 4.0
			var tip := Vector2(cx + 5.0 * dir, mid.y)
			draw_colored_polygon(PackedVector2Array([tip, Vector2(cx - 3.0 * dir, mid.y - 4.0), Vector2(cx - 3.0 * dir, mid.y + 4.0)]), TilePainter.RED)
	else:
		for i in 3:
			var cy := size.y * float(i + 1) / 4.0
			var tip := Vector2(mid.x, cy + 4.0 * dir)
			draw_colored_polygon(PackedVector2Array([tip, Vector2(mid.x - 5.0, cy - 2.0 * dir), Vector2(mid.x + 5.0, cy - 2.0 * dir)]), TilePainter.RED)
