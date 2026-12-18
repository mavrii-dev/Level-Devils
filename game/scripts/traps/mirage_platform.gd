class_name MiragePlatform
extends Node2D
## A platform-shaped lie: identical cream slab art, but no collision at all.
## A slow shimmer and an occasional one-frame glitch are the only hints.
## Origin = top-left.

@export var size := Vector2(128, 24):
	set(value):
		size = value
		if is_node_ready():
			queue_redraw()
@export var base_alpha := 0.94
@export var glitch_period := 2.1
@export var phase := 0.0

var _t := 0.0


func _ready() -> void:
	add_to_group("traps")
	add_to_group("mirages")


func _process(delta: float) -> void:
	_t += delta
	var local := fposmod(_t + phase, glitch_period)
	if local > glitch_period - 0.09:
		modulate.a = 0.45
	else:
		modulate.a = base_alpha + 0.025 * sin(_t * 3.7 + phase)


func reset_trap() -> void:
	_t = 0.0
	modulate.a = base_alpha


func _draw() -> void:
	TilePainter.draw_cream_block(self, Rect2(Vector2.ZERO, size))
