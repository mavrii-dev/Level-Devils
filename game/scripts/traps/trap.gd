class_name Trap
extends Node2D
## Base class for everything that resets when the player dies.
## Nodes extending Trap are added to the "traps" group and receive reset_trap()
## from the level on every respawn.

signal triggered(world_pos: Vector2, shake: float)

@export var reset_on_death := true


func _ready() -> void:
	add_to_group("traps")


## Return the trap to its initial state. Override in subclasses.
func reset_trap() -> void:
	pass


## Toggle a collision shape safely (deferred, so it is legal inside physics callbacks).
static func set_shape_enabled(shape: CollisionShape2D, enabled: bool) -> void:
	if shape == null:
		return
	shape.set_deferred("disabled", not enabled)


## True when `area` belongs to a living player (hazard/sensor areas overlap the player's hurtbox).
static func is_player_area(area: Area2D) -> bool:
	if area == null:
		return false
	var owner_node := area.get_parent()
	return owner_node is Player and (owner_node as Player).alive
