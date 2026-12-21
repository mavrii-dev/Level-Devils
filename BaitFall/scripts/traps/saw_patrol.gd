class_name SawPatrol
extends Area2D
## Spinning saw blade that patrols back and forth between its start position and
## start + `travel`, pausing briefly at each end. Touching it kills the player.
## The node is a hazard area itself (physics layer 3 "hazards").

@export var travel := Vector2(280, 0)
@export var speed := 140.0
@export var pause_time := 0.45
@export var initial_pause := 0.25
## Visual spin speed in radians/second (negative = counter-clockwise).
@export var spin_speed := 9.0
@export var radius := 24.0

var _start_position := Vector2.ZERO
var _dir := 1
var _pause := 0.0
var _shape: CollisionShape2D

@onready var sprite: Sprite2D = $Sprite


func _enter_tree() -> void:
	if _start_position == Vector2.ZERO:
		_start_position = position


func _ready() -> void:
	add_to_group("traps")
	add_to_group("hazard")
	collision_layer = 4
	collision_mask = 0
	monitoring = false
	monitorable = true
	_shape = CollisionShape2D.new()
	_shape.name = "Shape"
	var circle := CircleShape2D.new()
	circle.radius = radius
	_shape.shape = circle
	add_child(_shape)
	reset_trap()


func _physics_process(delta: float) -> void:
	sprite.rotation += spin_speed * delta
	if _pause > 0.0:
		_pause -= delta
		return
	var target := _start_position + travel if _dir > 0 else _start_position
	position = position.move_toward(target, speed * delta)
	if position.distance_to(target) < 0.5:
		position = target
		_dir = -_dir
		_pause = pause_time


func reset_trap() -> void:
	position = _start_position
	_dir = 1
	_pause = initial_pause
	if is_node_ready():
		sprite.rotation = 0.0


## Current position along the patrol (used by tests).
func patrol_progress() -> float:
	var length := travel.length()
	if length <= 0.01:
		return 0.0
	return (position - _start_position).dot(travel / length) / length
