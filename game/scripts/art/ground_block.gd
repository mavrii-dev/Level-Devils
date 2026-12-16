@tool
class_name GroundBlock
extends StaticBody2D
## Solid, indestructible piece of level geometry.
## Origin is the TOP-LEFT corner so level scenes can be laid out in plain pixel coordinates.
## Collision lives on physics layer 1 ("world").

enum Style { CREAM, SLATE, SLATE_STRIPED, SLATE_EDGE_TOP }

@export var size := Vector2(128, 64):
	set(value):
		size = value
		if is_inside_tree():
			_rebuild()
@export var style: Style = Style.CREAM:
	set(value):
		style = value
		queue_redraw()


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	_rebuild()


func _rebuild() -> void:
	var shape_node := get_node_or_null("Shape") as CollisionShape2D
	if shape_node == null:
		shape_node = CollisionShape2D.new()
		shape_node.name = "Shape"
		add_child(shape_node)
	var rect := RectangleShape2D.new()
	rect.size = size
	shape_node.shape = rect
	shape_node.position = size * 0.5
	queue_redraw()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	match style:
		Style.SLATE:
			TilePainter.draw_slate_block(self, rect, "none")
		Style.SLATE_STRIPED:
			TilePainter.draw_slate_block(self, rect, "bottom")
		Style.SLATE_EDGE_TOP:
			TilePainter.draw_slate_block(self, rect, "top")
		_:
			TilePainter.draw_cream_block(self, rect)
