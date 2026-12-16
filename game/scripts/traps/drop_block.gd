class_name DropBlock
extends Trap
## A spiked crusher block hanging from a ceiling slab.
## When the player enters the trigger zone the block rumbles for `shake_time` seconds,
## then slams down `fall_distance` pixels. It stays for `stay_time`, retracts and rearms.
## A player who keeps running passes safely; hesitating underneath is fatal.
## Origin = centre of the block at its resting position.

@export var fall_distance := 78.0
@export var shake_time := 0.62
@export var fall_accel := 1800.0
@export var stay_time := 0.3
@export var retract_time := 0.4
@export var rearm_time := 0.3
## Player-sensing rectangle relative to the origin (local coordinates).
@export var trigger_zone := Rect2(-110, -39, 220, 158)

enum State { IDLE, SHAKE, FALL, STAY, RETRACT, COOLDOWN }

var _state: State = State.IDLE
var _t := 0.0
var _timer := 0.0
var _vy := 0.0
var _start_y := 0.0
var _impact_y := 0.0

@onready var sprite: Sprite2D = $Sprite
@onready var hazard: Area2D = $Hazard
@onready var hazard_shape: CollisionShape2D = $Hazard/Shape
@onready var trigger: Area2D = $Trigger
@onready var trigger_shape: CollisionShape2D = $Trigger/Shape


func _ready() -> void:
	super._ready()
	_start_y = position.y
	_impact_y = _start_y + fall_distance
	hazard.add_to_group("hazard")
	hazard.collision_layer = 4
	hazard.collision_mask = 0
	hazard.monitoring = false
	hazard.monitorable = true
	var box := RectangleShape2D.new()
	box.size = Vector2(64.0, 76.0)
	hazard_shape.shape = box
	hazard_shape.position = Vector2(0.0, 5.0)
	trigger.collision_layer = 8
	trigger.collision_mask = 2
	trigger.monitoring = true
	trigger.monitorable = false
	var tbox := RectangleShape2D.new()
	tbox.size = trigger_zone.size
	trigger_shape.shape = tbox
	trigger.position = trigger_zone.position + trigger_zone.size * 0.5
	trigger.area_entered.connect(_on_trigger_area_entered)
	reset_trap()


func _on_trigger_area_entered(area: Area2D) -> void:
	if _state != State.IDLE:
		return
	if not is_player_area(area):
		return
	_start_shake()


func _start_shake() -> void:
	_state = State.SHAKE
	_t = 0.0
	AudioManager.play_sfx("trap_click", 0.04, 1.0)
	triggered.emit(global_position + Vector2(0, -40), 0.8)


func _begin_fall() -> void:
	_state = State.FALL
	_vy = 0.0
	sprite.position = Vector2.ZERO
	set_shape_enabled(hazard_shape, true)
	AudioManager.play_sfx("crumble_fall", 0.05, -5.0)


func _impact() -> void:
	position.y = _impact_y
	_state = State.STAY
	_timer = stay_time
	sprite.position = Vector2(0, 3)
	AudioManager.play_sfx("block_slam", 0.03)
	triggered.emit(global_position + Vector2(0, 41), 4.5)


func _begin_retract() -> void:
	_state = State.RETRACT
	_t = 0.0
	set_shape_enabled(hazard_shape, false)


func _physics_process(delta: float) -> void:
	match _state:
		State.SHAKE:
			_t += delta
			sprite.position = Vector2(roundf(sin(_t * 74.0) * 2.0), 0.0)
			if _t >= shake_time:
				_begin_fall()
		State.FALL:
			_vy += fall_accel * delta
			position.y += _vy * delta
			if position.y >= _impact_y:
				_impact()
		State.STAY:
			_timer -= delta
			if _timer <= 0.0:
				_begin_retract()
		State.RETRACT:
			_t += delta
			var k := clampf(_t / retract_time, 0.0, 1.0)
			var eased := 1.0 - pow(1.0 - k, 2.0)
			position.y = lerpf(_impact_y, _start_y, eased)
			if k >= 1.0:
				position.y = _start_y
				_state = State.COOLDOWN
				_timer = rearm_time
		State.COOLDOWN:
			_timer -= delta
			if _timer <= 0.0:
				_state = State.IDLE
			pass
		_:
			pass


func reset_trap() -> void:
	if not is_node_ready():
		return
	_state = State.IDLE
	_t = 0.0
	_timer = 0.0
	_vy = 0.0
	position.y = _start_y
	sprite.position = Vector2.ZERO
	set_shape_enabled(hazard_shape, false)


func get_state() -> State:
	return _state
