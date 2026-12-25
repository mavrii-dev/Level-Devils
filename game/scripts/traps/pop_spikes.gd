class_name PopSpikes
extends Trap
## Hidden spikes. Invisible below the floor until the player steps into the trigger zone;
## after a short telegraph (click + rattle) they shoot up, then stay up until the level resets.
## Works on floors (rising) and ceilings (dropping) via `from_ceiling`.
## Origin: bottom-centre of the spike base (floor) or top-centre (ceiling).

enum TriggerMode { PROXIMITY, LAND, JUMP, MOVEMENT, RETREAT }

@export var spike_count := 3
@export var from_ceiling := false
## Player-sensing rectangle, relative to the trap origin (local coordinates, y grows downward).
@export var trigger_zone := Rect2(-100, -100, 200, 100)
## Delay between trigger and spikes shooting out (telegraph).
@export var arming_delay := 0.16
@export var rise_time := 0.08
## When false the trap ignores its trigger zone and waits for trigger_now().
@export var auto_trigger := true
## How the player wakes the trap: walking into range, landing in range, jumping in
## range, or moving horizontally through range. Existing hallway spikes use PROXIMITY.
@export var trigger_mode: TriggerMode = TriggerMode.PROXIMITY
## Extra beat before the telegraph starts (e.g. spikes that wait for a landing).
@export var trigger_delay := 0.0
## When > 0, the spikes retract after being up this long and rearm after `rearm_delay`.
@export var retract_after := 0.0
@export var rearm_delay := 0.7

const SPIKE_W := 30.0
const SPIKE_H := 28.0
const HIDE_FLOOR := 24.0
const HIDE_CEILING := 32.0

var _state := "hidden"  # hidden -> arming -> rising -> up -> retracting -> cooldown
var _seq := 0
var _hidden_pos := Vector2.ZERO
var _tween: Tween
var _mover: Node2D
var _pending := false
var _pending_timer := 0.0
var _up_timer := 0.0
var _cooldown_timer := 0.0
var _seen_player := false
var _player_was_on_floor := true
var _landed_now := false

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
	box.size = Vector2(w - 12.0, 24.0)
	hazard_shape.shape = box
	if from_ceiling:
		sprite.flip_v = true
		sprite.position = Vector2(-w * 0.5, 0.0)
		hazard_shape.position = Vector2(0.0, 13.0)
		_hidden_pos = Vector2(0.0, -HIDE_CEILING)
	else:
		sprite.flip_v = false
		sprite.position = Vector2(-w * 0.5, -SPIKE_H)
		hazard_shape.position = Vector2(0.0, -13.0)
		_hidden_pos = Vector2(0.0, HIDE_FLOOR)
	_mover.position = _hidden_pos
	var tbox := RectangleShape2D.new()
	tbox.size = trigger_zone.size
	trigger_shape.shape = tbox
	trigger.position = trigger_zone.position + trigger_zone.size * 0.5


func _on_trigger_area_entered(area: Area2D) -> void:
	if not auto_trigger or _state != "hidden" or _pending:
		return
	if trigger_mode != TriggerMode.PROXIMITY:
		return
	if not is_player_area(area):
		return
	_consider_trigger(area.get_parent() as Player)


func _physics_process(delta: float) -> void:
	# Track real air->floor transitions for LAND traps. Walking through the zone
	# while already grounded must not count as a landing.
	var any_player := get_tree().get_first_node_in_group("player") as Player
	if any_player != null and any_player.alive:
		var on_floor := any_player.is_on_floor()
		if not _seen_player:
			_seen_player = true
			_player_was_on_floor = on_floor
			_landed_now = false
		else:
			_landed_now = on_floor and not _player_was_on_floor
			_player_was_on_floor = on_floor
	else:
		_landed_now = false
	if _pending:
		_pending_timer -= delta
		if _pending_timer <= 0.0:
			_pending = false
			if _state == "hidden":
				_arm()
		return
	if _state == "hidden" and auto_trigger:
		if trigger_mode != TriggerMode.PROXIMITY or trigger_delay > 0.0:
			var p := _find_player_in_zone()
			if p != null:
				_consider_trigger(p)
	elif _state == "up" and retract_after > 0.0:
		_up_timer -= delta
		if _up_timer <= 0.0:
			_begin_retract()
	elif _state == "cooldown":
		_cooldown_timer -= delta
		if _cooldown_timer <= 0.0:
			_state = "hidden"
			_mover.position = _hidden_pos
			Trap.set_shape_enabled(hazard_shape, false)
			trigger.set_deferred("monitoring", auto_trigger)


func _find_player_in_zone() -> Player:
	for area in trigger.get_overlapping_areas():
		if Trap.is_player_area(area):
			return area.get_parent() as Player
	return null


func _consider_trigger(p: Player) -> void:
	if not auto_trigger or _state != "hidden" or _pending or p == null or not p.alive:
		return
	var ready_to_fire := false
	match trigger_mode:
		TriggerMode.PROXIMITY:
			ready_to_fire = true
		TriggerMode.LAND:
			ready_to_fire = _landed_now
		TriggerMode.JUMP:
			ready_to_fire = p.velocity.y * p.gravity_dir < -80.0
		TriggerMode.RETREAT:
			ready_to_fire = p.velocity.x < -28.0
		TriggerMode.MOVEMENT:
			ready_to_fire = absf(p.velocity.x) > 28.0
	if not ready_to_fire:
		return
	if trigger_delay > 0.0:
		_pending = true
		_pending_timer = trigger_delay
		trigger.set_deferred("monitoring", false)
	else:
		_arm()


## Public trigger (also used by tests).
func trigger_now() -> void:
	if _state == "hidden" and not _pending:
		_arm()


func _arm() -> void:
	_state = "arming"
	queue_redraw()
	_pending = false
	_seq += 1
	var my_seq := _seq
	trigger.set_deferred("monitoring", false)
	AudioManager.play_sfx("trap_click", 0.04, -1.0)
	triggered.emit(global_position, 0.6)
	await get_tree().create_timer(arming_delay, false, true).timeout
	if not is_inside_tree() or my_seq != _seq or _state != "arming":
		return
	_rise()


func _rise() -> void:
	sprite.visible = true
	_state = "rising"
	queue_redraw()
	set_shape_enabled(hazard_shape, true)
	AudioManager.play_sfx("pop_spikes", 0.04)
	triggered.emit(global_position + Vector2(0, -14), 2.0)
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.tween_property(_mover, "position", Vector2.ZERO, rise_time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(_on_risen)


func _on_risen() -> void:
	if _state == "rising":
		_state = "up"
		_up_timer = retract_after


func _begin_retract() -> void:
	if _state != "up":
		return
	_state = "retracting"
	set_shape_enabled(hazard_shape, false)
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.tween_property(_mover, "position", _hidden_pos, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_callback(_on_retracted)


func _on_retracted() -> void:
	sprite.visible = false
	if _state != "retracting":
		return
	_state = "cooldown"
	_cooldown_timer = rearm_delay


func is_up() -> bool:
	return _state == "up"


func reset_trap() -> void:
	queue_redraw()
	sprite.visible = false
	_seq += 1
	_state = "hidden"
	_seen_player = false
	_player_was_on_floor = true
	_landed_now = false
	_pending = false
	_pending_timer = 0.0
	_up_timer = 0.0
	_cooldown_timer = 0.0
	if not is_node_ready():
		return
	if _tween and _tween.is_valid():
		_tween.kill()
	_mover.position = _hidden_pos
	set_shape_enabled(hazard_shape, false)
	trigger.set_deferred("monitoring", auto_trigger)


func _draw() -> void:
	if _state != "arming":
		return
	# A hairline and three bright teeth mark the exact edge during the click.
	var width := SPIKE_W * spike_count
	var y := 0.0 if from_ceiling else -3.0
	draw_rect(Rect2(-width / 2, y, width, 3), TilePainter.RED)
	for i in spike_count:
		draw_rect(Rect2((i + 0.5) * SPIKE_W - width / 2 - 2, y, 4, 3), TilePainter.CREAM)
