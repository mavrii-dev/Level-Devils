class_name ReactivePlatform
extends StaticBody2D
## A slab that behaves like solid ground until the player gets close. Then it
## shakes, reveals red seams, and changes behaviour:
##   VANISH - flickers out of existence
##   SLIDE  - shoots sideways out from under the player
##   DROP   - drops away into the pit
## It returns after `restore_time` and stays put until the next respawn, so a
## patient player can always cross after watching the trick once.

signal triggered(world_pos: Vector2, shake: float)

enum Mode { VANISH, SLIDE, DROP }
enum State { IDLE, WARN, ACTED, GONE }

@export var size := Vector2(128, 24):
	set(value):
		size = value
		if is_node_ready():
			_rebuild()
@export var mode: Mode = Mode.VANISH
@export var approach_distance := 86.0
@export var warn_time := 0.28
@export var restore_time := 1.8
@export var slide_vector := Vector2(-160, 0)
@export var drop_distance := 320.0

var _state: State = State.IDLE
var _home := Vector2.ZERO
var _spent := false
var _timer := 0.0
var _t := 0.0
var _shape: CollisionShape2D
var _tween: Tween


func _ready() -> void:
	collision_layer = 16
	collision_mask = 0
	add_to_group("traps")
	add_to_group("reactive_platforms")
	_home = position
	_shape = get_node_or_null("Shape") as CollisionShape2D
	if _shape == null:
		_shape = CollisionShape2D.new()
		_shape.name = "Shape"
		add_child(_shape)
	_rebuild()
	reset_trap()


func _rebuild() -> void:
	if _shape != null:
		var box := RectangleShape2D.new()
		box.size = size
		_shape.shape = box
		_shape.position = size * 0.5
	queue_redraw()


func _physics_process(delta: float) -> void:
	match _state:
		State.IDLE:
			if _spent:
				return
			var player := get_tree().get_first_node_in_group("player") as Player
			if player == null or not player.alive:
				return
			var px := player.global_position.x
			var py := player.global_position.y
			if px >= global_position.x - approach_distance and px <= global_position.x + size.x + approach_distance and absf(py - global_position.y) < 150.0:
				_start_warn()
		State.WARN:
			_t += delta
			_timer -= delta
			queue_redraw()
			if _timer <= 0.0:
				_act()
		_:
			pass


func _start_warn() -> void:
	_state = State.WARN
	_t = 0.0
	_timer = warn_time
	AudioManager.play_sfx("trap_click", 0.04, 0.5)
	triggered.emit(global_position + size * 0.5, 0.8)
	queue_redraw()


func _act() -> void:
	_state = State.ACTED
	triggered.emit(global_position + size * 0.5, 1.8)
	AudioManager.play_sfx("trapdoor_open", 0.04, -3.0)
	if _tween and _tween.is_valid():
		_tween.kill()
	match mode:
		Mode.VANISH:
			Trap.set_shape_enabled(_shape, false)
			_tween = create_tween().set_parallel(true)
			_tween.tween_property(self, "modulate:a", 0.0, 0.16)
			_tween.chain().tween_callback(_on_gone)
		Mode.SLIDE:
			Trap.set_shape_enabled(_shape, false)
			_tween = create_tween()
			_tween.tween_property(self, "position", _home + slide_vector, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			_tween.tween_property(self, "modulate:a", 0.0, 0.12)
			_tween.tween_callback(_on_gone)
		Mode.DROP:
			Trap.set_shape_enabled(_shape, false)
			_tween = create_tween().set_parallel(true)
			_tween.tween_property(self, "position:y", _home.y + drop_distance, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			_tween.tween_property(self, "rotation", 0.18, 0.32)
			_tween.tween_property(self, "modulate:a", 0.0, 0.32)
			_tween.chain().tween_callback(_on_gone)


func _on_gone() -> void:
	if _state != State.ACTED:
		return
	_state = State.GONE
	_timer = restore_time
	visible = false


func _restore() -> void:
	_state = State.IDLE
	_spent = true
	position = _home
	rotation = 0.0
	modulate = Color(1, 1, 1, 1)
	visible = true
	_timer = 0.0
	_t = 0.0
	if _shape != null:
		Trap.set_shape_enabled(_shape, true)
	queue_redraw()


func reset_trap() -> void:
	_spent = false
	_state = State.IDLE
	_timer = 0.0
	_t = 0.0
	if _tween and _tween.is_valid():
		_tween.kill()
	_restore()
	_spent = false
	queue_redraw()


func get_state() -> State:
	return _state


func _process(delta: float) -> void:
	if _state == State.GONE:
		_timer -= delta
		if _timer <= 0.0:
			_restore()


func _draw() -> void:
	var offset := Vector2.ZERO
	if _state == State.WARN:
		var amp := 1.0 + (1.0 - clampf(_timer / maxf(warn_time, 0.001), 0.0, 1.0)) * 1.8
		offset = Vector2(roundf(sin(_t * 96.0) * amp), 0.0)
	TilePainter.draw_cream_block(self, Rect2(offset, size))
	if _state == State.WARN:
		var k := 1.0 - clampf(_timer / maxf(warn_time, 0.001), 0.0, 1.0)
		var seam := TilePainter.RED_HOT
		for i in 3:
			var cx := size.x * float(i + 1) / 4.0
			draw_line(Vector2(cx + offset.x, 0.0), Vector2(cx + offset.x + 4.0 * (1.0 if i % 2 == 0 else -1.0), size.y * k), seam, 2.0)
