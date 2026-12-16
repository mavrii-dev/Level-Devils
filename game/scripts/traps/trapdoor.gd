class_name Trapdoor
extends Node2D
## Deceptive floor slab that is visually identical to solid ground.
## When the player steps on it, a click telegraphs the trap for `open_delay` seconds,
## then the two halves slide apart into the neighbouring slabs, opening a deadly gap.
## Origin = TOP-LEFT corner of the closed door. Draws behind normal ground (z_index -1)
## so the halves appear to retract underneath their neighbours.

signal triggered(world_pos: Vector2, shake: float)

@export var size := Vector2(96, 32):
	set(value):
		size = value
		if is_node_ready():
			_apply_layout()
@export var open_delay := 0.12
@export var open_time := 0.14

enum State { CLOSED, ARMED, OPENING, OPEN }

var _state: State = State.CLOSED
var _timer := 0.0
var _t := 0.0
var _half_w := 48.0
var _tween: Tween

@onready var left_half: GroundHalf = $Left
@onready var right_half: GroundHalf = $Right
@onready var sensor: Area2D = $Sensor
@onready var sensor_shape: CollisionShape2D = $Sensor/Shape


func _ready() -> void:
	add_to_group("traps")
	sensor.collision_layer = 8
	sensor.collision_mask = 2
	sensor.monitoring = true
	sensor.monitorable = false
	sensor.area_entered.connect(_on_sensor_area_entered)
	_apply_layout()
	reset_trap()


func _apply_layout() -> void:
	_half_w = size.x * 0.5
	left_half.position = Vector2.ZERO
	left_half.art_size = Vector2(_half_w, size.y)
	right_half.position = Vector2(_half_w, 0.0)
	right_half.art_size = Vector2(_half_w, size.y)
	var strip := RectangleShape2D.new()
	strip.size = Vector2(size.x - 8.0, 12.0)
	sensor_shape.shape = strip
	sensor.position = Vector2(size.x * 0.5, -4.0)


func _on_sensor_area_entered(area: Area2D) -> void:
	if _state != State.CLOSED:
		return
	if not Trap.is_player_area(area):
		return
	_state = State.ARMED
	_timer = open_delay
	_t = 0.0
	AudioManager.play_sfx("trap_click", 0.04, 0.0)
	triggered.emit(global_position + size * 0.5, 0.5)


func _physics_process(delta: float) -> void:
	match _state:
		State.ARMED:
			_timer -= delta
			_t += delta
			# rattle the halves while the mechanism unlocks
			var off := roundf(sin(_t * 110.0) * 1.5)
			left_half.position.x = off
			right_half.position.x = _half_w - off
			if _timer <= 0.0:
				_begin_open()
		_:
			pass


func _begin_open() -> void:
	_state = State.OPENING
	_t = 0.0
	sensor.set_deferred("monitoring", false)
	left_half.position.x = 0.0
	right_half.position.x = _half_w
	Trap.set_shape_enabled(left_half.get_node("Shape"), false)
	Trap.set_shape_enabled(right_half.get_node("Shape"), false)
	AudioManager.play_sfx("trapdoor_open", 0.04)
	triggered.emit(global_position + Vector2(size.x * 0.5, 0), 1.6)
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(left_half, "position:x", -_half_w, open_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_property(right_half, "position:x", _half_w * 2.0, open_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.chain().tween_callback(_on_opened)


func _on_opened() -> void:
	if _state == State.OPENING:
		_state = State.OPEN


func is_open() -> bool:
	return _state == State.OPEN or _state == State.OPENING


func reset_trap() -> void:
	if not is_node_ready():
		return
	_state = State.CLOSED
	_timer = 0.0
	_t = 0.0
	if _tween and _tween.is_valid():
		_tween.kill()
	left_half.position = Vector2.ZERO
	right_half.position = Vector2(_half_w, 0.0)
	Trap.set_shape_enabled(left_half.get_node("Shape"), true)
	Trap.set_shape_enabled(right_half.get_node("Shape"), true)
	sensor.set_deferred("monitoring", true)
