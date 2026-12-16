class_name PopSpikes
extends Trap
## Hidden spikes. Invisible below the floor until the player steps into the trigger zone;
## after a short telegraph (click + rattle) they shoot up, then stay up until the level resets.
## Works on floors (rising) and ceilings (dropping) via `from_ceiling`.
## Origin: bottom-centre of the spike base (floor) or top-centre (ceiling).

@export var spike_count := 3
@export var from_ceiling := false
## Player-sensing rectangle, relative to the trap origin (local coordinates, y grows downward).
@export var trigger_zone := Rect2(-100, -100, 200, 100)
## Delay between trigger and spikes shooting out (telegraph).
@export var arming_delay := 0.16
@export var rise_time := 0.08
## When false the trap ignores its trigger zone and waits for trigger_now().
@export var auto_trigger := true

const SPIKE_W := 30.0
const SPIKE_H := 64.0
const HIDE_FLOOR := 58.0
const HIDE_CEILING := 86.0

var _state := "hidden"  # hidden -> arming -> rising -> up
var _seq := 0
var _hidden_pos := Vector2.ZERO
var _tween: Tween
var _mover: Node2D

@onready var sprite: Sprite2D = $Moving/Sprite
@onready var hazard: Area2D = $Moving/Hazard
@onready var hazard_shape: CollisionShape2D = $Moving/Hazard/Shape
@onready var trigger: Area2D = $Trigger
@onready var trigger_shape: CollisionShape2D = $Trigger/Shape


func _ready() -> void:
	super._ready()
	_mover = $Moving
	hazard.add_to_group("hazard")
	hazard.collision_layer = 4
	hazard.collision_mask = 0
	hazard.monitoring = false
	hazard.monitorable = true
	trigger.collision_layer = 8
	trigger.collision_mask = 2
	trigger.monitoring = true
	trigger.monitorable = false
	_configure()
	trigger.area_entered.connect(_on_trigger_area_entered)
	reset_trap()


func _configure() -> void:
	var w := SPIKE_W * float(spike_count)
	sprite.region_enabled = true
	sprite.region_rect = Rect2(0, 0, w, SPIKE_H)
	sprite.centered = false
	var box := RectangleShape2D.new()
	# Deadly strip covers the upper half of the teeth plus a little slack so a player
	# standing on the floor inside the spike row is hit as well.
	box.size = Vector2(w - 12.0, 26.0)
	hazard_shape.shape = box
	if from_ceiling:
		sprite.flip_v = true
		sprite.position = Vector2(-w * 0.5, 0.0)
		hazard_shape.position = Vector2(0.0, 29.0)
		_hidden_pos = Vector2(0.0, -HIDE_CEILING)
	else:
		sprite.flip_v = false
		sprite.position = Vector2(-w * 0.5, -SPIKE_H)
		hazard_shape.position = Vector2(0.0, -29.0)
		_hidden_pos = Vector2(0.0, HIDE_FLOOR)
	_mover.position = _hidden_pos
	var tbox := RectangleShape2D.new()
	tbox.size = trigger_zone.size
	trigger_shape.shape = tbox
	trigger.position = trigger_zone.position + trigger_zone.size * 0.5


func _on_trigger_area_entered(area: Area2D) -> void:
	if not auto_trigger or _state != "hidden":
		return
	if not is_player_area(area):
		return
	_arm()


## Public trigger (also used by tests).
func trigger_now() -> void:
	if _state == "hidden":
		_arm()


func _arm() -> void:
	_state = "arming"
	_seq += 1
	var my_seq := _seq
	trigger.set_deferred("monitoring", false)
	AudioManager.play_sfx("trap_click", 0.04, -1.0)
	triggered.emit(global_position, 0.6)
	await get_tree().create_timer(arming_delay, false).timeout
	if not is_inside_tree() or my_seq != _seq or _state != "arming":
		return
	_rise()


func _rise() -> void:
	_state = "rising"
	set_shape_enabled(hazard_shape, true)
	AudioManager.play_sfx("pop_spikes", 0.04)
	triggered.emit(global_position + Vector2(0, -30), 2.0)
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_mover, "position", Vector2.ZERO, rise_time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(_on_risen)


func _on_risen() -> void:
	if _state == "rising":
		_state = "up"


func is_up() -> bool:
	return _state == "up"


func reset_trap() -> void:
	_seq += 1
	_state = "hidden"
	if not is_node_ready():
		return
	if _tween and _tween.is_valid():
		_tween.kill()
	_mover.position = _hidden_pos
	set_shape_enabled(hazard_shape, false)
	trigger.set_deferred("monitoring", auto_trigger)
