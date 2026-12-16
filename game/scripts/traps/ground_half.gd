@tool
class_name GroundHalf
extends StaticBody2D
## One sliding half of a trapdoor. Cream block art + solid collider on layer 5 ("platforms").
## Origin = top-left of the half.

@export var art_size := Vector2(48, 32):
	set(value):
		art_size = value
		if is_inside_tree():
			_rebuild()


func _ready() -> void:
	collision_layer = 16
	collision_mask = 0
	_rebuild()


func _rebuild() -> void:
	var shape_node := get_node_or_null("Shape") as CollisionShape2D
	if shape_node == null:
		shape_node = CollisionShape2D.new()
		shape_node.name = "Shape"
		add_child(shape_node)
	var rect := RectangleShape2D.new()
	rect.size = art_size
	shape_node.shape = rect
	shape_node.position = art_size * 0.5
	queue_redraw()


func _draw() -> void:
	TilePainter.draw_cream_block(self, Rect2(Vector2.ZERO, art_size))
