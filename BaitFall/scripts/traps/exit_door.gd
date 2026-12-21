class_name ExitDoor
extends Trap
## The real exit door. It is clearly marked with a teal EXIT sign and lamp...
## and on the first approach it panics and hops `flee_step` pixels to the right
## (`max_flee` times). Once out of escapes, touching it completes the level.
## Origin = bottom-centre of the door.

signal reached

@export var max_flee := 1
@export var flee_step := 180.0
@export var flee_trigger_distance := 168.0
@export var player_min_height := 100.0

enum State { IDLE, FLEEING, OPEN }

var _state: State = State.IDLE
var _flee_remaining := 1
var _start_x := 0.0
var _tween: Tween
var _player: Node = null
var _anim_t := 0.0

@onready var door: Sprite2D = $Door
@onready var trigger: Area2D = $Trigger
@onready var trigger_shape: CollisionShape2D = $Trigger/Shape


func _ready() -> void:
	super._ready()
	_start_x = position.x
	trigger.collision_layer = 8
	trigger.collision_mask = 2
	trigger.monitorable = false
	var box := RectangleShape2D.new()
	box.size = Vector2(40.0, 60.0)
	trigger_shape.shape = box
	trigger.position = Vector2(0.0, -32.0)
	trigger.area_entered.connect(_on_trigger_area_entered)
	Locale.changed.connect(queue_redraw)
	_flee_remaining = max_flee
	reset_trap()


func _process(_delta: float) -> void:
	# animated EXIT sign needs a redraw while the door waits for the player
	if _state == State.IDLE:
		_anim_t += _delta
		queue_redraw()


func _draw() -> void:
	if _state == State.OPEN:
		return
	# cream EXIT plaque above the door + pulsing arrow, all in the room palette
	var pulse := 0.5 + 0.5 * sin(_anim_t * 5.0)
	draw_rect(Rect2(-27.0, -93.0, 54.0, 20.0), TilePainter.RED, true)
	draw_rect(Rect2(-25.0, -91.0, 50.0, 16.0), TilePainter.CREAM, true)
	var font := UiStyle.bold()
	draw_string(font, Vector2(-25.0, -80.0), Locale.t("EXIT"), HORIZONTAL_ALIGNMENT_CENTER, 50.0, Locale.label_size(8), TilePainter.RED.lerp(TilePainter.RED_HOT, pulse * 0.6))
	# bouncing chevrons pointing down at the door
	var bounce := roundf(sin(_anim_t * 6.0) * 2.0)
	for i in 2:
		var y := -71.0 + float(i) * 5.0 + bounce
		var c := TilePainter.RED if i == 0 else TilePainter.RED_HOT
		draw_colored_polygon(PackedVector2Array([Vector2(-5.0, y), Vector2(5.0, y), Vector2(0.0, y + 5.0)]), c)


func _on_trigger_area_entered(area: Area2D) -> void:
	if _state != State.IDLE:
		return
	if not is_player_area(area):
		return
	if _flee_remaining > 0:
		return
	_state = State.OPEN
	reached.emit()


func _physics_process(_delta: float) -> void:
	if _state != State.IDLE or _flee_remaining <= 0:
		return
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player")
	if _player == null:
		return
	var p := _player as Player
	if p == null or not p.alive:
		return
	var dx := p.global_position.x - global_position.x
	if p.global_position.y < player_min_height:
		return
	if dx > -flee_trigger_distance and dx < 36.0:
		_begin_flee()


func _begin_flee() -> void:
	_state = State.FLEEING
	_flee_remaining -= 1
	_set_trigger_enabled(false)
	AudioManager.play_sfx("door_taunt", 0.02)
	triggered.emit(global_position + Vector2(0, -32), 1.0)
	if _tween and _tween.is_valid():
		_tween.kill()
	var target_x := global_position.x + flee_step
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.tween_method(_shake_door, 0.0, 0.14, 0.14)
	_tween.tween_callback(_dash_start)
	_tween.tween_property(self, "position:x", target_x, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(_flee_finished)


func _shake_door(v: float) -> void:
	door.position = Vector2(roundf(sin(v * 85.0) * 2.5), -32.0)


func _dash_start() -> void:
	AudioManager.play_sfx("door_dash", 0.02)
	triggered.emit(global_position + Vector2(0, -32), 0.8)


func _flee_finished() -> void:
	door.position = Vector2(0.0, -32.0)
	triggered.emit(global_position + Vector2(0, -32), 0.8)
	_state = State.IDLE
	if _flee_remaining <= 0:
		_set_trigger_enabled(true)


func _set_trigger_enabled(enabled: bool) -> void:
	trigger.set_deferred("monitoring", enabled)


## Called by the level when the player reaches the door.
func open() -> void:
	_state = State.OPEN
	_set_trigger_enabled(false)
	if _tween and _tween.is_valid():
		_tween.kill()
	door.position = Vector2(0.0, -32.0)
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(door, "scale", Vector2(1.12, 1.08), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(door, "modulate", Color(1.25, 1.45, 1.45, 1.0), 0.22)
	triggered.emit(global_position + Vector2(0, -32), 1.5)


func reset_trap() -> void:
	if not is_node_ready():
		return
	_state = State.IDLE
	_flee_remaining = max_flee
	position.x = _start_x
	if _tween and _tween.is_valid():
		_tween.kill()
	door.position = Vector2(0.0, -32.0)
	door.scale = Vector2.ONE
	door.modulate = Color(1, 1, 1, 1)
	_set_trigger_enabled(_flee_remaining <= 0)


func flee_remaining() -> int:
	return _flee_remaining


func get_state() -> State:
	return _state
