class_name CameraRig
extends Camera2D
## Camera that follows the player with smoothing, horizontal look-ahead,
## and a short pixel-style shake. Attached to scenes/fx/pixel_burst.gd? No: child of the player.

@export var look_ahead_distance := 24.0
@export var look_ahead_speed := 3.5
@export var smoothing_speed := 7.0

var _look := 0.0
var _look_target := 0.0
var _shake_time := 0.0
var _shake_duration := 0.0
var _shake_strength := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	position_smoothing_enabled = true
	position_smoothing_speed = smoothing_speed
	ignore_rotation = true
	_rng.randomize()


## Request a camera shake. strength is in viewport pixels, duration in seconds.
func shake(strength: float, duration: float) -> void:
	if not GameManager.screen_shake or strength <= 0.0:
		return
	var remaining := 0.0
	if _shake_time > 0.0:
		remaining = _shake_strength * (_shake_time / maxf(_shake_duration, 0.001))
	_shake_strength = maxf(remaining, strength)
	_shake_duration = maxf(duration, 0.01)
	_shake_time = _shake_duration


func set_facing(dir: int) -> void:
	_look_target = signf(float(dir)) * look_ahead_distance


func _process(delta: float) -> void:
	_look = lerpf(_look, _look_target, 1.0 - exp(-look_ahead_speed * delta))
	if _shake_time > 0.0:
		_shake_time -= delta
		var k := clampf(_shake_time / maxf(_shake_duration, 0.001), 0.0, 1.0)
		var amp := _shake_strength * k
		# integer pixel jitter keeps the pixel grid clean
		offset = Vector2(roundf(_rng.randf_range(-amp, amp)) + _look, roundf(_rng.randf_range(-amp, amp)))
		if _shake_time <= 0.0:
			_shake_strength = 0.0
			offset = Vector2(roundf(_look), 0.0)
	else:
		offset = Vector2(_look, 0.0)


## Instantly re-center after a respawn / scene start.
func snap_to_target() -> void:
	_look = 0.0
	_look_target = 0.0
	_shake_time = 0.0
	_shake_strength = 0.0
	offset = Vector2.ZERO
	force_update_scroll()
	reset_smoothing()
