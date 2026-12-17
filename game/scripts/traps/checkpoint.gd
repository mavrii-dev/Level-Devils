class_name Checkpoint
extends Area2D
## Lantern post that becomes the new respawn point when the player touches it.
## It stays lit across deaths. Origin = ground position at the foot of the pole.

signal activated(checkpoint: Checkpoint)

@export var respawn_offset := Vector2.ZERO

var active := false
var _t := 0.0

@onready var _shape: CollisionShape2D = $Shape


func _ready() -> void:
	collision_layer = 8
	collision_mask = 2
	monitoring = true
	monitorable = false
	add_to_group("checkpoints")
	_shape.shape = _make_box(Vector2(26.0, 68.0))
	_shape.position = Vector2(0.0, -34.0)
	area_entered.connect(_on_area_entered)


func _make_box(size: Vector2) -> RectangleShape2D:
	var box := RectangleShape2D.new()
	box.size = size
	return box


func _on_area_entered(area: Area2D) -> void:
	if active:
		return
	var owner_node := area.get_parent()
	if owner_node is Player and (owner_node as Player).alive:
		activate()


func activate() -> void:
	if active:
		return
	active = true
	_t = 0.0
	queue_redraw()
	AudioManager.play_sfx("checkpoint", 0.0, -1.0)
	activated.emit(self)


func respawn_position() -> Vector2:
	return global_position + respawn_offset


func _process(delta: float) -> void:
	if active:
		_t += delta
		queue_redraw()


func _draw() -> void:
	draw_lantern(self, active, _t)


## The lantern post in shared so the room's fake checkpoint can wear the exact same
## silhouette before it springs its trap. `glow` is the stepped halo shown when lit.
static func draw_lantern(ci: CanvasItem, active: bool, t: float = 0.0, glow := true) -> void:
	if active and glow:
		var pulse := 0.5 + 0.5 * sin(t * 3.2)
		for i in 3:
			var grow := 6.0 + float(i) * 7.0
			var a := (0.10 - float(i) * 0.028) * (0.75 + 0.25 * pulse)
			ci.draw_rect(Rect2(-14.0 - grow, -66.0 - grow, 28.0 + grow * 2.0, 26.0 + grow * 2.0), Color(TilePainter.CREAM.r, TilePainter.CREAM.g, TilePainter.CREAM.b, a), true)
	# base plate
	ci.draw_rect(Rect2(-12.0, -6.0, 24.0, 6.0), TilePainter.RED, true)
	ci.draw_rect(Rect2(-10.0, -5.0, 20.0, 2.0), TilePainter.BLOCK_HI, true)
	# pole: gold shaft inside a red silhouette so it reads on amber
	ci.draw_rect(Rect2(-4.0, -50.0, 8.0, 45.0), TilePainter.RED, true)
	ci.draw_rect(Rect2(-2.0, -49.0, 4.0, 43.0), TilePainter.BLOCK, true)
	ci.draw_rect(Rect2(-2.0, -49.0, 1.0, 43.0), TilePainter.BLOCK_HI, true)
	ci.draw_rect(Rect2(-6.0, -27.0, 12.0, 3.0), TilePainter.RED, true)
	# lantern housing
	ci.draw_rect(Rect2(-11.0, -68.0, 22.0, 4.0), TilePainter.RED, true)
	ci.draw_rect(Rect2(-10.0, -64.0, 20.0, 18.0), TilePainter.RED, true)
	ci.draw_rect(Rect2(-8.0, -62.0, 16.0, 14.0), TilePainter.RED_DEEP, true)
	if active:
		ci.draw_rect(Rect2(-7.0, -61.0, 14.0, 12.0), TilePainter.CREAM, true)
		ci.draw_rect(Rect2(-5.0, -58.0, 5.0, 5.0), TilePainter.GOLD, true)
		ci.draw_rect(Rect2(-2.0, -53.0, 5.0, 3.0), TilePainter.ORANGE_HOT, true)
	else:
		ci.draw_rect(Rect2(-7.0, -61.0, 14.0, 12.0), TilePainter.ROOM_DEEP, true)
		ci.draw_rect(Rect2(-5.0, -59.0, 3.0, 3.0), TilePainter.RED_HOT, true)
		ci.draw_rect(Rect2(-1.0, -56.0, 4.0, 2.0), TilePainter.RED, true)
	# finial
	ci.draw_rect(Rect2(-2.0, -72.0, 4.0, 4.0), TilePainter.RED, true)
