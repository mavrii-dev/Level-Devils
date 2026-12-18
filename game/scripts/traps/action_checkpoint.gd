class_name ActionCheckpoint
extends Trap
## Looks exactly like an unlit checkpoint lantern, but walking past it saves nothing.
## Stand in its glow and jump once to light it for real. Until then it flickers
## and shows a JUMP prompt. Once lit it behaves like a normal checkpoint and stays
## lit across deaths.

signal activated(checkpoint: Node)

@export var respawn_offset := Vector2.ZERO

var active := false
var waiting := false
var _t := 0.0
var _sensor: Area2D
var _shape: CollisionShape2D


func _ready() -> void:
	super._ready()
	add_to_group("bonus_checkpoints")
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
	box.size = Vector2(34.0, 76.0)
	_shape.shape = box
	_shape.position = Vector2(0.0, -36.0)
	_sensor.add_child(_shape)
	Locale.changed.connect(queue_redraw)
	queue_redraw()


func _player_inside() -> Player:
	for area in _sensor.get_overlapping_areas():
		if Trap.is_player_area(area):
			return area.get_parent() as Player
	return null


func _physics_process(delta: float) -> void:
	_t += delta
	if active:
		queue_redraw()
		return
	var p := _player_inside()
	if p == null:
		if waiting:
			waiting = false
			queue_redraw()
		return
	if not waiting:
		waiting = true
		AudioManager.play_sfx("trap_click", 0.04, 0.0)
		queue_redraw()
	# Jumping in the lantern's glow is the extra action that lights it.
	if p.velocity.y * p.gravity_dir < -90.0:
		activate()


func activate() -> void:
	if active:
		return
	active = true
	waiting = false
	_t = 0.0
	AudioManager.play_sfx("checkpoint", 0.0, -1.0)
	activated.emit(self)
	queue_redraw()


func respawn_position() -> Vector2:
	return global_position + respawn_offset


func is_activated() -> bool:
	return active


func is_waiting() -> bool:
	return waiting


func reset_trap() -> void:
	if active:
		return
	waiting = false
	_t = 0.0
	queue_redraw()


func _draw() -> void:
	Checkpoint.draw_lantern(self, active, _t)
	if not active and waiting:
		var on := int(_t * 12.0) % 2 == 0
		draw_rect(Rect2(-7.0, -61.0, 14.0, 12.0), TilePainter.CREAM if on else TilePainter.RED_HOT, true)
		draw_rect(Rect2(-5.0, -59.0, 3.0, 3.0), TilePainter.GOLD if on else TilePainter.CREAM, true)
		# Prompt banner and an up arrow above the lantern.
		var bob := roundf(sin(_t * 8.0) * 2.0)
		var label := Locale.t("JUMP")
		var font := UiStyle.bold()
		var w := 62.0
		draw_rect(Rect2(-w * 0.5, -106.0 + bob, w, 18.0), TilePainter.RED_DEEP, true)
		draw_rect(Rect2(-w * 0.5 + 2.0, -104.0 + bob, w - 4.0, 14.0), TilePainter.RED, true)
		draw_string(font, Vector2(-w * 0.5, -93.0 + bob), label, HORIZONTAL_ALIGNMENT_CENTER, w, Locale.label_size(8), TilePainter.CREAM)
		var ay := -82.0 + bob
		draw_colored_polygon(PackedVector2Array([Vector2(0.0, ay), Vector2(-6.0, ay + 8.0), Vector2(6.0, ay + 8.0)]), TilePainter.CREAM)
