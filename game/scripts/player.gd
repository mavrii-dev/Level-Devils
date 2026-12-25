class_name Player
extends CharacterBody2D
## BAITFALL's playable silhouette. Tight, responsive platforming controller:
## acceleration-based running, variable-height jumps, coyote time and jump buffering.
## Origin (0,0) is at the player's feet.

signal died(at_position: Vector2)
signal landed(impact_speed: float)
signal jumped

@export_group("Running")
@export var move_speed := 260.0
@export var ground_accel := 4600.0
@export var ground_decel := 6500.0
@export var air_accel := 4600.0
@export var air_decel := 3100.0
@export_group("Jumping")
@export var gravity := 1500.0
@export var jump_velocity := -510.0
@export var max_fall_speed := 900.0
@export var coyote_time := 0.035
@export var jump_buffer_time := 0.052
## Fraction of jump velocity kept when the jump button is released early.
@export var jump_cut_factor := 0.45

var alive := true
var control_enabled := true
## When true the player auto-walks right (used by the exit-door sequence).
var forced_walk := false
var facing := 1
## 1 = normal gravity (down), -1 = flipped gravity (up).
var gravity_dir := 1.0
## Horizontal input reversed by a ControlZone trap.
var invert_controls := false

var _coyote := 0.0
var _jump_buffer := 0.0
var _jump_cuttable := false
var _fall_speed := 0.0
var _anim_time := 0.0
var _squash := Vector2.ONE
var _spawn_tween: Tween

@onready var sprite: Sprite2D = $Visual/Sprite
@onready var hurtbox: Area2D = $Hurtbox
@onready var camera: CameraRig = $Camera


func _ready() -> void:
	add_to_group("player")
	hurtbox.area_entered.connect(_on_hurtbox_area_entered)
	hurtbox.monitoring = true
	_animate_frames(0.0)


# ------------------------------------------------------------------ physics ----
func _physics_process(delta: float) -> void:
	if not alive:
		return

	if forced_walk:
		facing = 1
		velocity.x = move_toward(velocity.x, move_speed, ground_accel * delta)
		_tick_timers(delta)
		_apply_gravity(delta)
		_move_and_react(delta)
		_animate_frames(delta)
		return

	if not control_enabled:
		velocity.x = move_toward(velocity.x, 0.0, ground_decel * delta)
		_tick_timers(delta)
		_apply_gravity(delta)
		_move_and_react(delta)
		_animate_frames(delta)
		return

	var dir := Input.get_axis("move_left", "move_right")
	if absf(dir) < 0.05:
		dir = 0.0
	if invert_controls:
		dir = -dir
	if dir != 0.0:
		facing = 1 if dir > 0.0 else -1
		camera.set_facing(facing)

	# horizontal acceleration / deceleration
	var accel: float
	if dir != 0.0:
		accel = ground_accel if is_on_floor() else air_accel
	else:
		accel = ground_decel if is_on_floor() else air_decel
	# Brake faster when the player explicitly reverses direction.
	if dir * velocity.x < 0.0:
		accel *= 1.8
	velocity.x = move_toward(velocity.x, dir * move_speed, accel * delta)

	# coyote time + jump buffering
	if is_on_floor():
		_coyote = coyote_time
	else:
		_coyote = maxf(0.0, _coyote - delta)
	if Input.is_action_just_pressed("jump"):
		_jump_buffer = jump_buffer_time
	else:
		_jump_buffer = maxf(0.0, _jump_buffer - delta)

	if _jump_buffer > 0.0 and _coyote > 0.0:
		_do_jump()

	# variable jump height: releasing jump early cuts the ascent once
	# (up_speed is negative while moving against gravity in either normal or flipped mode)
	var jump_held := Input.is_action_pressed("jump")
	var up_speed := velocity.y * gravity_dir
	var cut_speed := jump_velocity * jump_cut_factor
	if _jump_cuttable and not jump_held and up_speed < cut_speed:
		velocity.y = cut_speed * gravity_dir
		_jump_cuttable = false
	if up_speed >= 0.0:
		_jump_cuttable = false

	_apply_gravity(delta)
	_move_and_react(delta)
	_animate_frames(delta)


func _tick_timers(delta: float) -> void:
	_coyote = coyote_time if is_on_floor() else maxf(0.0, _coyote - delta)
	_jump_buffer = maxf(0.0, _jump_buffer - delta)


func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y = clampf(
			velocity.y + gravity * gravity_dir * delta,
			-max_fall_speed,
			max_fall_speed
		)
	elif velocity.y * gravity_dir > 0.0:
		velocity.y = 0.0


func _move_and_react(delta: float) -> void:
	var was_on_floor := is_on_floor()
	if not was_on_floor:
		_fall_speed = maxf(_fall_speed, velocity.y * gravity_dir)
	move_and_slide()
	if is_on_floor():
		if not was_on_floor:
			var impact := _fall_speed
			_fall_speed = 0.0
			_jump_cuttable = false
			if impact > 140.0:
				_k_squash(impact)
				landed.emit(impact)
		_coyote = coyote_time
	else:
		_fall_speed = maxf(_fall_speed, velocity.y * gravity_dir)


func _do_jump() -> void:
	velocity.y = jump_velocity * gravity_dir
	_coyote = 0.0
	_jump_buffer = 0.0
	_jump_cuttable = true
	_squash = Vector2(0.88, 1.12)
	jumped.emit()
	AudioManager.play_sfx("jump", 0.05)


## Launch the player upward (used by spring pads). Not affected by jump-cut.
func bounce(force: float) -> void:
	if not alive:
		return
	velocity.y = force * gravity_dir
	_coyote = 0.0
	_jump_buffer = 0.0
	_jump_cuttable = false
	_fall_speed = 0.0
	_squash = Vector2(0.68, 1.32)


## Flip or restore gravity. Resets vertical motion so the flip reads cleanly.
func set_gravity_dir(dir: float) -> void:
	var next := -1.0 if dir < 0.0 else 1.0
	if is_equal_approx(next, gravity_dir):
		return
	gravity_dir = next
	up_direction = Vector2(0.0, -gravity_dir)
	velocity.y = 0.0
	_coyote = 0.0
	_jump_buffer = 0.0
	_jump_cuttable = false
	_fall_speed = 0.0
	sprite.flip_v = gravity_dir < 0.0
	_squash = Vector2(1.2, 0.82)


## Teleport without dying (TeleportTrap). Keeps the player alive and clears motion.
func warp_to(pos: Vector2) -> void:
	if not alive:
		return
	global_position = pos
	velocity = Vector2.ZERO
	_coyote = 0.0
	_jump_buffer = 0.0
	_jump_cuttable = false
	_fall_speed = 0.0
	_squash = Vector2(0.6, 1.4)
	camera.snap_to_target()


## Clear gravity/control modifiers (called on respawn).
func reset_modifiers() -> void:
	if not is_equal_approx(gravity_dir, 1.0):
		gravity_dir = 1.0
		up_direction = Vector2.UP
		sprite.flip_v = false
	invert_controls = false


## Cut horizontal control briefly (unused by traps; available for scripts).
func halt() -> void:
	velocity = Vector2.ZERO


# ------------------------------------------------------------------ visuals ----
func _k_squash(impact: float) -> void:
	var t := clampf(impact / 900.0, 0.0, 1.0)
	_squash = Vector2(1.0 + 0.26 * t, 1.0 - 0.28 * t)


func _process(delta: float) -> void:
	# elastic squash & stretch recovery
	_squash = _squash.lerp(Vector2.ONE, 1.0 - exp(-16.0 * delta))
	if _squash.distance_to(Vector2.ONE) < 0.002:
		_squash = Vector2.ONE
	if alive:
		sprite.scale = _squash
		sprite.position.y = -32 * _squash.y


## The pack's silhouette is drawn looking to the LEFT (straight back on the right,
## arm and leading foot on the left), so facing right means flipping it.
func _apply_facing() -> void:
	sprite.flip_h = facing > 0


func _animate_frames(delta: float) -> void:
	if not alive:
		return
	if not is_on_floor():
		sprite.frame = 2 if velocity.y * gravity_dir < -30.0 else 4
	else:
		if absf(velocity.x) > 25.0:
			_anim_time += delta * clampf(absf(velocity.x) / move_speed, 0.5, 1.4)
			sprite.frame = 1 if int(_anim_time / 0.11) % 2 == 0 else 3
		else:
			sprite.frame = 0
			_anim_time = 0.0
	_apply_facing()


# ------------------------------------------------------------ life & death ----
func _on_hurtbox_area_entered(area: Area2D) -> void:
	if alive and area != null and area.is_in_group("hazard"):
		die()


## Kill the player. The level listens to `died`, plays effects and respawns us.
func die() -> void:
	if not alive:
		return
	alive = false
	control_enabled = false
	velocity = Vector2.ZERO
	_jump_cuttable = false
	sprite.visible = false
	hurtbox.set_deferred("monitorable", false)
	died.emit(global_position)


## Disappear into the exit door (end-of-level sequence). The level finishes shortly after.
func vanish_for_exit() -> void:
	forced_walk = false
	control_enabled = false
	alive = false
	velocity = Vector2.ZERO
	hurtbox.set_deferred("monitorable", false)
	if _spawn_tween and _spawn_tween.is_valid():
		_spawn_tween.kill()
	_spawn_tween = create_tween().set_parallel(true)
	_spawn_tween.tween_property(sprite, "scale", Vector2(0.25, 1.15), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_spawn_tween.tween_property(sprite, "modulate", Color(1.6, 1.9, 1.9, 0.0), 0.22)
	_spawn_tween.chain().tween_callback(func() -> void:
		sprite.visible = false
	)


## Teleport back to a respawn point and become alive again.
func revive_at(pos: Vector2) -> void:
	reset_modifiers()
	global_position = pos
	velocity = Vector2.ZERO
	alive = true
	control_enabled = true
	forced_walk = false
	facing = 1
	_coyote = 0.0
	_jump_buffer = 0.0
	_jump_cuttable = false
	_fall_speed = 0.0
	_squash = Vector2(0.45, 0.45)
	_anim_time = 0.0
	if _spawn_tween and _spawn_tween.is_valid():
		_spawn_tween.kill()
	sprite.visible = true
	sprite.frame = 0
	sprite.flip_v = false
	_apply_facing()
	sprite.modulate = Color(1.5, 1.5, 1.5, 0.8)
	_spawn_tween = create_tween()
	_spawn_tween.tween_property(sprite, "modulate", Color(1, 1, 1, 1), 0.10)
	hurtbox.set_deferred("monitorable", true)
	camera.set_facing(1)
	camera.snap_to_target()
	AudioManager.play_sfx("respawn", 0.03, -3.0)
