class_name ConveyorBelt
extends Node2D
## A treadmill strip set flush into the floor. While the hero stands on it the belt
## drags them at `push_speed` px/s (+ right, - left). Real Area2D sensor on layer 8
## watching the player's hurtbox, and an animated chevron tread drawn on the floor.
## Origin = top-left of the belt along the floor line (y = 288).

@export var width := 240.0
@export var push_speed := -105.0
@export var tread_speed := 70.0
@export var belt_height := 10.0

var _t := 0.0
var _sensor: Area2D
var _shape: CollisionShape2D


func _ready() -> void:
	add_to_group("conveyors")
	_sensor = Area2D.new()
	_sensor.name = "Sensor"
	_sensor.collision_layer = 8
	_sensor.collision_mask = 2
	_sensor.monitoring = true
	_sensor.monitorable = false
	add_child(_sensor)
	_shape = CollisionShape2D.new()
	_shape.name = "Shape"
	var box := RectangleShape2D.new()
	box.size = Vector2(width - 4.0, 26.0)
	_shape.shape = box
	_shape.position = Vector2(width * 0.5, -11.0)
	_sensor.add_child(_shape)
	queue_redraw()


func _physics_process(delta: float) -> void:
	_t += delta
	queue_redraw()
	for area in _sensor.get_overlapping_areas():
		if not Trap.is_player_area(area):
			continue
		var pl := area.get_parent() as Player
		if pl == null or not pl.is_on_floor():
			continue
		pl.global_position.x += push_speed * delta
		# Belt chips/land sound at most once per touch is skipped: the strip is quiet.
		break


func _draw() -> void:
	var h := belt_height
	# Dark recessed tread strip with a gold lip so it reads as machinery.
	draw_rect(Rect2(0.0, -2.0, width, h), TilePainter.INK)
	draw_rect(Rect2(0.0, -2.0, width, 2.0), TilePainter.ORANGE_PALE)
	draw_rect(Rect2(0.0, h - 3.0, width, 1.0), TilePainter.ORANGE_HOT)
	# Moving chevrons pointing in the push direction.
	var dir := signf(push_speed)
	if dir == 0.0:
		dir = 1.0
	var spacing := 18.0
	var offset := fposmod(_t * tread_speed * dir, spacing)
	var x := -spacing + offset
	while x < width + spacing:
		var tip_x := x + 5.0 * dir
		if minf(x, tip_x) >= 2.0 and maxf(x, tip_x) <= width - 2.0:
			var tip := Vector2(tip_x, -2.0 + h * 0.5)
			var a := Vector2(x, -2.0 + 1.5)
			var b := Vector2(x, -2.0 + h - 1.5)
			draw_line(a, tip, TilePainter.GOLD, 2.0)
			draw_line(b, tip, TilePainter.GOLD, 2.0)
		x += spacing
