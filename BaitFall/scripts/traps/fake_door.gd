class_name FakeDoor
extends Trap
## A decoy exit door. When the player approaches, it rattles, says "nope" and sinks
## into the ground, popping up a smug "NOT TODAY >>" taunt.
## Origin = bottom-centre of the door (standing on the floor).

@export var trigger_zone := Rect2(-230, -84, 220, 84)
@export var taunt_time := 0.65
@export var reverse_hint := false

enum State { IDLE, TAUNT, SINK, DONE }

var _state: State = State.IDLE
var _t := 0.0
var _tween: Tween
var _taunt_label: Label
var _taunt_tween: Tween

@onready var door: Sprite2D = $Door
@onready var trigger: Area2D = $Trigger
@onready var trigger_shape: CollisionShape2D = $Trigger/Shape


func _ready() -> void:
	super._ready()
	trigger.collision_layer = 8
	trigger.collision_mask = 2
	trigger.monitoring = true
	trigger.monitorable = false
	var box := RectangleShape2D.new()
	box.size = trigger_zone.size
	trigger_shape.shape = box
	trigger.position = trigger_zone.position + trigger_zone.size * 0.5
	trigger.area_entered.connect(_on_trigger_area_entered)
	_build_taunt_label()
	Locale.changed.connect(_on_locale_changed)
	reset_trap()


func _on_locale_changed() -> void:
	_taunt_label.text = ("<<  WRONG WAY" if reverse_hint else Locale.t("NOT TODAY >>"))
	_taunt_label.add_theme_font_size_override("font_size", Locale.label_size(10))


func _build_taunt_label() -> void:
	_taunt_label = Label.new()
	_taunt_label.name = "Taunt"
	_taunt_label.text = ("<<  WRONG WAY" if reverse_hint else Locale.t("NOT TODAY >>"))
	_taunt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_taunt_label.position = Vector2(-110, -91)
	_taunt_label.size = Vector2(220, 20)
	_taunt_label.add_theme_font_override("font", UiStyle.bold())
	_taunt_label.add_theme_font_size_override("font_size", Locale.label_size(10))
	_taunt_label.add_theme_color_override("font_color", TilePainter.ORANGE_HOT)
	_taunt_label.add_theme_color_override("font_outline_color", TilePainter.INK)
	_taunt_label.add_theme_constant_override("outline_size", 2)
	_taunt_label.pivot_offset = Vector2(110, 10)
	_taunt_label.visible = false
	add_child(_taunt_label)


func _on_trigger_area_entered(area: Area2D) -> void:
	if _state != State.IDLE:
		return
	if not is_player_area(area):
		return
	_state = State.TAUNT
	_t = 0.0
	AudioManager.play_sfx("door_taunt", 0.02)
	triggered.emit(global_position + Vector2(0, -32), 1.2)


func _physics_process(delta: float) -> void:
	if _state == State.TAUNT:
		_t += delta
		door.position.x = roundf(sin(_t * 78.0) * 2.5)
		if _t >= 0.24:
			_start_sink()


func _start_sink() -> void:
	_state = State.SINK
	door.position = Vector2(0, -32)
	AudioManager.play_sfx("door_dash", 0.03, -2.0)
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(door, "position:y", 38.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_property(door, "modulate:a", 0.0, 0.2)
	_tween.chain().tween_callback(_on_sunk)


func _on_sunk() -> void:
	if _state != State.SINK:
		return
	_state = State.DONE
	door.visible = false
	triggered.emit(global_position + Vector2(0, -8), 0.7)
	_show_taunt()


func _show_taunt() -> void:
	if _taunt_label == null:
		return
	_taunt_label.visible = true
	_taunt_label.modulate = Color(1, 1, 1, 0)
	_taunt_label.scale = Vector2(1.12, 1.12)
	if _taunt_tween and _taunt_tween.is_valid():
		_taunt_tween.kill()
	_taunt_tween = create_tween()
	_taunt_tween.set_parallel(true)
	_taunt_tween.tween_property(_taunt_label, "modulate", Color(1, 1, 1, 1), 0.1)
	_taunt_tween.tween_property(_taunt_label, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_taunt_tween.set_parallel(false)
	_taunt_tween.tween_interval(taunt_time)
	_taunt_tween.tween_property(_taunt_label, "modulate", Color(1, 1, 1, 0), 0.35)
	_taunt_tween.tween_callback(_taunt_label.hide)


func is_done() -> bool:
	return _state == State.DONE


func reset_trap() -> void:
	if not is_node_ready():
		return
	_state = State.IDLE
	_t = 0.0
	if _tween and _tween.is_valid():
		_tween.kill()
	if _taunt_tween and _taunt_tween.is_valid():
		_taunt_tween.kill()
	door.visible = true
	door.position = Vector2(0, -32)
	door.modulate = Color(1, 1, 1, 1)
	if _taunt_label != null:
		_taunt_label.visible = false
	trigger.set_deferred("monitoring", true)
