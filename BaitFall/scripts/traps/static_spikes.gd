class_name StaticSpikes
extends Node2D
## Always-visible spike strip used to build dense, readable platforming beats.
## Works like PopSpikes' art/hazard, but never hides or resets: floors use
## origin = bottom-centre, ceilings use origin = top-centre with from_ceiling.
## Hazard Area2D lives on layer 4 and is tagged "hazard" for the player's hurtbox.

@export var spike_count := 3
@export var from_ceiling := false

const SPIKE_W := 30.0
const SPIKE_H := 28.0

@onready var sprite: Sprite2D = $Sprite
@onready var hazard: Area2D = $Hazard
@onready var hazard_shape: CollisionShape2D = $Hazard/Shape


func _ready() -> void:
	hazard.add_to_group("hazard")
	hazard.collision_layer = 4
	hazard.collision_mask = 0
	hazard.monitoring = false
	hazard.monitorable = true
	var w := SPIKE_W * float(spike_count)
	sprite.region_enabled = true
	sprite.region_rect = Rect2(0, 0, w, SPIKE_H)
	sprite.centered = false
	var box := RectangleShape2D.new()
	box.size = Vector2(w - 10.0, 22.0)
	hazard_shape.shape = box
	if from_ceiling:
		sprite.flip_v = true
		sprite.position = Vector2(-w * 0.5, 0.0)
		hazard_shape.position = Vector2(0.0, 11.0)
	else:
		sprite.position = Vector2(-w * 0.5, -SPIKE_H)
		hazard_shape.position = Vector2(0.0, -11.0)
