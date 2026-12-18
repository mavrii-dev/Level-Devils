class_name PendulumBlade
extends Node2D
## A saw-blade pendulum hanging from a ceiling beam. Origin = pivot point.
## The blade swings on a sine curve (`length` px below the pivot, +/- `amplitude_deg`).
## Its bob is a real hazard Area2D on layer 4, so touching it kills the player.
## Not a Trap subclass: it never changes state, only keeps swinging, and resets its
## clock on respawn so every attempt is identical.

@export var length := 140.0
@export var amplitude_deg := 55.0
@export var period := 2.2
@export var phase := 0.0
@export var bob_radius := 20.0
@export var visual_scale := 0.78
@export var spin_speed := 7.0

var _t := 0.0
var _angle := 0.0
var _spin := 0.0
var _arm: Node2D
var _sprite: Sprite2D


func _ready() -> void:
	add_to_group("traps")
	add_to_group("pendulums")
	_arm = Node2D.new()
	_arm.name = "Arm"
	add_child(_arm)

	_sprite = Sprite2D.new()
	_sprite.name = "Bob"
	_sprite.texture = preload("res://assets/sprites/original/saw.png")
	_sprite.position = Vector2(0.0, length)
	_sprite.scale = Vector2(visual_scale, visual_scale)
	_arm.add_child(_sprite)

	var hazard := Area2D.new()
	hazard.name = "Hazard"
	hazard.collision_layer = 4
	hazard.collision_mask = 0
	hazard.monitoring = false
	hazard.monitorable = true
	hazard.position = Vector2(0.0, length)
	hazard.add_to_group("hazard")
	var shape := CollisionShape2D.new()
	shape.name = "Shape"
	var circle := CircleShape2D.new()
	circle.radius = bob_radius
	shape.shape = circle
	hazard.add_child(shape)
	_arm.add_child(hazard)

	reset_trap()


func _physics_process(delta: float) -> void:
	_t += delta
	_spin += spin_speed * delta
	_apply_angle()
	_sprite.rotation = _spin
	queue_redraw()


func _apply_angle() -> void:
	_angle = deg_to_rad(amplitude_deg) * sin(TAU * _t / period + phase)
	if _arm != null:
		_arm.rotation = _angle


func _draw() -> void:
	# Chain + pivot plate from the beam down to the blade.
	var bob := Vector2(-sin(_angle), cos(_angle)) * length
	draw_line(Vector2.ZERO, bob, TilePainter.INK, 5.0, true)
	draw_line(Vector2.ZERO, bob, TilePainter.ORANGE, 2.0, true)
	draw_circle(Vector2.ZERO, 8.0, TilePainter.INK)
	draw_circle(Vector2.ZERO, 5.0, TilePainter.CREAM_SHADE)
	draw_circle(Vector2.ZERO, 2.0, TilePainter.INK)


func reset_trap() -> void:
	if not is_node_ready() or _arm == null:
		return
	_t = 0.0
	_spin = 0.0
	_apply_angle()
	_sprite.rotation = 0.0
	queue_redraw()


## World-space centre of the swinging bob (handy for the input bot / tests).
func bob_world() -> Vector2:
	return global_position + Vector2(-sin(_angle), cos(_angle)) * length


## Horizontal half-width of the full swing arc.
func arc_half_width() -> float:
	return absf(sin(deg_to_rad(amplitude_deg))) * length


## Current horizontal velocity of the bob in px/s (positive = swinging right).
func bob_velocity_x() -> float:
	var omega := TAU / maxf(period, 0.01)
	var angle_rate := deg_to_rad(amplitude_deg) * cos(omega * _t + phase) * omega
	return -length * cos(_angle) * angle_rate
