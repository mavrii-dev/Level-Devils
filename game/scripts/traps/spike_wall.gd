class_name SpikeWall
extends Node2D
## "No Way Out": a wall of red-hot spikes that erupts behind the player and sweeps
## right along a floor stretch. Origin = floor-left of the wall's starting position.
## A real trigger Area2D (layer 8) wakes it when the hero crosses `trigger_offset`;
## the hazard Area2D (layer 4) then chases them at `speed` px/s for `travel` px.
## Resets completely on death so the chase is repeatable.

signal triggered(world_pos: Vector2, shake: float)

@export var travel := 480.0
@export var speed := 155.0
@export var trigger_offset := 40.0
@export var wall_width := 40.0
@export var wall_height := 118.0
@export var play_sound := true

var _state := "dormant"  # dormant | chasing | stopped
var _distance := 0.0
var _t := 0.0
var _start_x := 0.0
var _hazard: Area2D
var _hazard_shape: CollisionShape2D
var _hazard_box: RectangleShape2D
var _trigger: Area2D
var _trigger_shape: CollisionShape2D


func _ready() -> void:
	add_to_group("traps")
	add_to_group("spike_walls")
	_start_x = position.x
	_hazard = Area2D.new()
	_hazard.name = "Hazard"
	_hazard.collision_layer = 4
	_hazard.collision_mask = 0
	_hazard.monitoring = false
	_hazard.monitorable = true
	_hazard.add_to_group("hazard")
	_hazard.position = Vector2(wall_width * 0.5, -wall_height * 0.5)
	add_child(_hazard)
	_hazard_shape = CollisionShape2D.new()
	_hazard_shape.name = "Shape"
	_hazard_box = RectangleShape2D.new()
	_hazard_box.size = Vector2(wall_width, wall_height)
	_hazard_shape.shape = _hazard_box
	_hazard.add_child(_hazard_shape)

	_trigger = Area2D.new()
	_trigger.name = "Trigger"
	_trigger.collision_layer = 8
	_trigger.collision_mask = 2
	_trigger.monitoring = true
	_trigger.monitorable = false
	_trigger.position = Vector2(trigger_offset, -70.0)
	add_child(_trigger)
	_trigger_shape = CollisionShape2D.new()
	_trigger_shape.name = "Shape"
	var tbox := RectangleShape2D.new()
	tbox.size = Vector2(28.0, 190.0)
	_trigger_shape.shape = tbox
	_trigger.add_child(_trigger_shape)
	_trigger.area_entered.connect(_on_trigger_area_entered)
	reset_trap()


func _on_trigger_area_entered(area: Area2D) -> void:
	if _state != "dormant":
		return
	if not Trap.is_player_area(area):
		return
	_wake()


func _wake() -> void:
	_state = "chasing"
	visible = true
	Trap.set_shape_enabled(_hazard_shape, true)
	_t = 0.0
	if play_sound:
		AudioManager.play_sfx("block_slam", 0.05, -2.0)
	triggered.emit(global_position + Vector2(wall_width * 0.5, -wall_height), 2.5)


func _physics_process(delta: float) -> void:
	if _state == "dormant":
		return
	_t += delta
	if _state == "chasing":
		_distance = minf(_distance + speed * delta, travel)
		position.x = _start_x + _distance
		if _distance >= travel - 0.01:
			_state = "stopped"
			if play_sound:
				AudioManager.play_sfx("block_slam", 0.02, -6.0)
			triggered.emit(global_position + Vector2(wall_width * 0.5, -wall_height), 1.4)
	# Rumble while moving (visual only; collisions stay true to the hazard box).
	queue_redraw()


func _draw() -> void:
	if _state == "dormant":
		return
	var jitter := Vector2.ZERO
	if _state == "chasing":
		jitter = Vector2(roundf(sin(_t * 83.0) * 1.4), roundf(cos(_t * 67.0) * 1.2))
	var x0 := wall_width
	var top := -wall_height
	# Glowing piston block behind the spikes.
	var body := Rect2(-wall_width, top, wall_width, wall_height)
	draw_rect(body, TilePainter.RED_DEEP)
	draw_rect(Rect2(-wall_width, top, 4.0, wall_height), TilePainter.RED)
	# Hot hazard stripe core.
	for i in 4:
		var ry := top + 8.0 + i * 28.0
		draw_rect(Rect2(-wall_width + 8.0, ry, wall_width - 12.0, 8.0), TilePainter.ORANGE_HOT)
	# Serrated teeth pointing right (and a row along the top).
	var teeth := 6
	var tooth_h := wall_height / float(teeth)
	for i in teeth:
		var ty := top + i * tooth_h + jitter.y
		var tip := Vector2(wall_width * 0.5 + 22.0, ty + tooth_h * 0.5)
		var a := Vector2(0.0, ty)
		var b := Vector2(0.0, ty + tooth_h)
		draw_colored_polygon(PackedVector2Array([a, tip, b]), TilePainter.CREAM)
		draw_polyline(PackedVector2Array([a, tip, b]), TilePainter.RED_DEEP, 2.0)
	# Warning eye that tracks forward.
	draw_circle(Vector2(-wall_width * 0.5 + jitter.x, top + 18.0), 5.0, TilePainter.CREAM)
	draw_circle(Vector2(-wall_width * 0.5 + jitter.x + 1.5, top + 18.0), 2.5, TilePainter.RED_HOT)


func reset_trap() -> void:
	_state = "dormant"
	_distance = 0.0
	_t = 0.0
	position.x = _start_x
	visible = false
	if _hazard_shape != null:
		Trap.set_shape_enabled(_hazard_shape, false)
	queue_redraw()


func is_chasing() -> bool:
	return _state == "chasing"


func is_dormant() -> bool:
	return _state == "dormant"


## Used by tests to trigger without an overlapping body.
func trigger_now() -> void:
	if _state == "dormant":
		_wake()
