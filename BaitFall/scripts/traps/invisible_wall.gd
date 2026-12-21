class_name InvisibleWall
extends StaticBody2D
## A solid blocker with no visible art until the player bumps into it. On contact
## it flashes a dashed warning silhouette for a moment so the player can learn it.
## Origin = top-left; collision on the world layer.

signal triggered(world_pos: Vector2, shake: float)

@export var size := Vector2(16, 56):
	set(value):
		size = value
		if is_node_ready():
			_rebuild()
@export var reveal_time := 0.55

var _shape: CollisionShape2D
var _sensor: Area2D
var _reveal := 0.0


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	add_to_group("traps")
	add_to_group("invisible_walls")
	_shape = get_node_or_null("Shape") as CollisionShape2D
	if _shape == null:
		_shape = CollisionShape2D.new()
		_shape.name = "Shape"
		add_child(_shape)
	_sensor = Area2D.new()
	_sensor.name = "Sensor"
	_sensor.collision_layer = 8
	_sensor.collision_mask = 2
	_sensor.monitoring = true
	_sensor.monitorable = false
	add_child(_sensor)
	var sensor_shape := CollisionShape2D.new()
	sensor_shape.name = "Shape"
	_sensor.add_child(sensor_shape)
	_sensor.set_meta("reveal_shape", sensor_shape)
	_sensor.area_entered.connect(_on_sensor_entered)
	_rebuild()
	reset_trap()


func _rebuild() -> void:
	if _shape != null:
		var box := RectangleShape2D.new()
		box.size = size
		_shape.shape = box
		_shape.position = size * 0.5
	if _sensor != null:
		var s := _sensor.get_meta("reveal_shape", null) as CollisionShape2D
		if s != null:
			var box2 := RectangleShape2D.new()
			box2.size = size + Vector2(10, 10)
			s.shape = box2
			s.position = size * 0.5
	queue_redraw()


func _on_sensor_entered(area: Area2D) -> void:
	if not Trap.is_player_area(area):
		return
	if _reveal <= 0.0:
		AudioManager.play_sfx("trap_click", 0.04, 0.0)
		triggered.emit(global_position + size * 0.5, 0.5)
	_reveal = reveal_time
	queue_redraw()


func _physics_process(delta: float) -> void:
	if _reveal > 0.0:
		_reveal = maxf(0.0, _reveal - delta)
		queue_redraw()


func reset_trap() -> void:
	_reveal = 0.0
	if is_node_ready() and _sensor != null:
		_sensor.set_deferred("monitoring", true)
	queue_redraw()


func _draw() -> void:
	if _reveal <= 0.0:
		return
	var a := clampf(_reveal / maxf(reveal_time, 0.001), 0.0, 1.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color(TilePainter.RED_DEEP, 0.35 * a), true)
	var pts := PackedVector2Array([
		Vector2(0, 0), Vector2(size.x, 0), Vector2(size.x, size.y),
		Vector2(0, size.y), Vector2(0, 0),
	])
	draw_polyline(pts, Color(TilePainter.CREAM, a), 1.5)
	# diagonal warning hatching
	var step := 10.0
	var x := -size.y
	while x < size.x:
		draw_line(Vector2(maxf(0.0, x), maxf(0.0, -x)), Vector2(minf(size.x, x + size.y), minf(size.y, size.x - x)), Color(TilePainter.RED_HOT, 0.55 * a), 1.0)
		x += step
