class_name CrumblePlatform
extends StaticBody2D
## Deceptive platform: looks exactly like solid ground, but once the player lands on it
## it cracks, shakes for `crumble_delay` seconds, then collapses. It restores itself after
## `respawn_delay` (or when the level resets on death).
## Origin = TOP-LEFT corner. Collision on layer 5 ("platforms").

signal triggered(world_pos: Vector2, shake: float)

enum State { SOLID, SHAKING, FALLING, GONE }

@export var size := Vector2(128, 24):
	set(value):
		size = value
		if is_node_ready():
			_rebuild()
@export var crumble_delay := 0.55
@export var respawn_delay := 1.6
@export var fall_gravity := 1500.0

var _state: State = State.SOLID
var _timer := 0.0
var _t := 0.0
var _fall_vy := 0.0
var _shake_t := 0.0
var _shake_amount := 0.0
var _shake_offset := Vector2.ZERO
var _home := Vector2.ZERO
var _respawn_timer := 0.0
var _shape: CollisionShape2D
var _sensor: Area2D
var _sensor_shape: CollisionShape2D
var _cracks: Array[PackedVector2Array] = []


func _ready() -> void:
	collision_layer = 16
	collision_mask = 0
	add_to_group("traps")
	_home = position
	_build_nodes()
	_rebuild()
	reset_trap()


func _build_nodes() -> void:
	_shape = CollisionShape2D.new()
	_shape.name = "Shape"
	add_child(_shape)
	_sensor = Area2D.new()
	_sensor.name = "TopSensor"
	_sensor.collision_layer = 8
	_sensor.collision_mask = 2
	_sensor.monitoring = true
	_sensor.monitorable = false
	add_child(_sensor)
	_sensor_shape = CollisionShape2D.new()
	_sensor_shape.name = "Shape"
	_sensor.add_child(_sensor_shape)
	_sensor.area_entered.connect(_on_sensor_area_entered)


func _rebuild() -> void:
	var box := RectangleShape2D.new()
	box.size = size
	_shape.shape = box
	_shape.position = size * 0.5
	# thin landing strip just above the top surface (must overlap the player's hurtbox,
	# which ends two pixels above the feet)
	var strip := RectangleShape2D.new()
	strip.size = Vector2(size.x - 10.0, 12.0)
	_sensor_shape.shape = strip
	_sensor_shape.position = Vector2(size.x * 0.5, -4.0)
	_make_cracks()
	queue_redraw()


func _make_cracks() -> void:
	_cracks.clear()
	var w := size.x
	var h := size.y
	_cracks.append(PackedVector2Array([Vector2(w * 0.30, 0), Vector2(w * 0.27, h * 0.45), Vector2(w * 0.33, h * 0.8), Vector2(w * 0.29, h)]))
	_cracks.append(PackedVector2Array([Vector2(w * 0.62, 0), Vector2(w * 0.66, h * 0.4), Vector2(w * 0.60, h * 0.7)]))
	_cracks.append(PackedVector2Array([Vector2(w * 0.27, h * 0.45), Vector2(w * 0.2, h * 0.62), Vector2(w * 0.22, h)]))
	_cracks.append(PackedVector2Array([Vector2(w * 0.66, h * 0.4), Vector2(w * 0.74, h * 0.55), Vector2(w * 0.72, h)]))


func _on_sensor_area_entered(area: Area2D) -> void:
	if _state != State.SOLID:
		return
	if not Trap.is_player_area(area):
		return
	_start_shaking()


func _start_shaking() -> void:
	_state = State.SHAKING
	_timer = crumble_delay
	_shake_t = 0.0
	_shake_amount = 0.0
	AudioManager.play_sfx("crumble_crack", 0.05)
	queue_redraw()


func _start_falling() -> void:
	_state = State.FALLING
	_t = 0.0
	_fall_vy = 0.0
	_shake_offset = Vector2.ZERO
	Trap.set_shape_enabled(_shape, false)
	AudioManager.play_sfx("crumble_fall", 0.04, -2.0)
	triggered.emit(global_position + size * 0.5, 1.5)


func _physics_process(delta: float) -> void:
	match _state:
		State.SHAKING:
			_timer -= delta
			_shake_t += delta
			var k := 1.0 - clampf(_timer / maxf(crumble_delay, 0.001), 0.0, 1.0)
			_shake_amount = 1.0 + k * 2.2
			_shake_offset = Vector2(roundf(sin(_shake_t * 88.0) * _shake_amount), roundf(cos(_shake_t * 61.0) * 0.6))
			queue_redraw()
			if _timer <= 0.0:
				_start_falling()
		State.FALLING:
			_t += delta
			_fall_vy += fall_gravity * delta
			position.y += _fall_vy * delta
			rotation = sin(_t * 9.0) * 0.05 * minf(_t * 3.0, 1.0)
			modulate.a = clampf(1.0 - _t / 0.55, 0.0, 1.0)
			if _t >= 0.55 or position.y > _home.y + 340.0:
				_state = State.GONE
				visible = false
				_respawn_timer = respawn_delay
		State.GONE:
			_respawn_timer -= delta
			if _respawn_timer <= 0.0:
				_reset_soft()


## Restore without any pop effect (used by the respawn timer).
func _reset_soft() -> void:
	_restore()


## Full reset, called by the level on player death.
func reset_trap() -> void:
	_restore()


func _restore() -> void:
	_state = State.SOLID
	position = _home
	rotation = 0.0
	modulate = Color(1, 1, 1, 1)
	visible = true
	_fall_vy = 0.0
	_t = 0.0
	_shake_amount = 0.0
	_shake_offset = Vector2.ZERO
	_timer = 0.0
	if _shape != null:
		Trap.set_shape_enabled(_shape, true)
	queue_redraw()


func get_state() -> State:
	return _state


func _draw() -> void:
	TilePainter.draw_cream_block(self, Rect2(_shake_offset, size))
	if _state == State.SHAKING:
		# crack lines reveal as the shake progresses
		var k := 1.0 - clampf(_timer / maxf(crumble_delay, 0.001), 0.0, 1.0)
		var visible_cracks := int(ceil(k * float(_cracks.size())))
		for i in mini(visible_cracks, _cracks.size()):
			var pts := PackedVector2Array()
			for p in _cracks[i]:
				pts.append(p + _shake_offset)
			if pts.size() >= 2:
				draw_polyline(pts, TilePainter.INK, 1.0)
