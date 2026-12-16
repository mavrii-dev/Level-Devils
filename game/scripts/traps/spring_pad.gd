class_name SpringPad
extends Trap
## Bounce pad. Landing on it launches the player upward with a fixed velocity
## (not affected by jump-cut). Origin = bottom-centre of the pad.

@export var launch_velocity := -720.0
@export var pad_width := 20.0
@export var pad_offset_x := 14.0
@export var cooldown_time := 0.22

var _cooldown := 0.0
var _anim_tween: Tween

@onready var sprite: Sprite2D = $Sprite
@onready var sensor: Area2D = $Sensor
@onready var sensor_shape: CollisionShape2D = $Sensor/Shape


func _ready() -> void:
	super._ready()
	sensor.collision_layer = 8
	sensor.collision_mask = 2
	sensor.monitoring = true
	sensor.monitorable = false
	var box := RectangleShape2D.new()
	# tall strip so a player running along the floor onto the pad is launched
	box.size = Vector2(pad_width, 68.0)
	sensor_shape.shape = box
	sensor.position = Vector2(pad_offset_x, -40.0)
	sensor.area_entered.connect(_on_sensor_area_entered)
	reset_trap()


func _physics_process(delta: float) -> void:
	if _cooldown > 0.0:
		_cooldown -= delta


func _on_sensor_area_entered(area: Area2D) -> void:
	if _cooldown > 0.0:
		return
	var player := area.get_parent()
	if not (player is Player):
		return
	var p := player as Player
	if not p.alive:
		return
	# only launch when falling onto the pad or resting on it
	if p.velocity.y < -40.0 or p.global_position.y < global_position.y - 70.0:
		return
	_launch(p)


func _launch(p: Player) -> void:
	_cooldown = cooldown_time
	p.bounce(launch_velocity)
	AudioManager.play_sfx("spring", 0.04)
	triggered.emit(global_position + Vector2(0, -20), 1.2)
	if _anim_tween and _anim_tween.is_valid():
		_anim_tween.kill()
	sprite.frame = 1  # squashed under the foot
	sprite.scale = Vector2(1.14, 1.0)
	_anim_tween = create_tween()
	_anim_tween.tween_property(sprite, "scale", Vector2(0.94, 1.06), 0.07)
	_anim_tween.tween_callback(func() -> void: sprite.frame = 0)
	_anim_tween.tween_property(sprite, "scale", Vector2.ONE, 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func reset_trap() -> void:
	if not is_node_ready():
		return
	_cooldown = 0.0
	if _anim_tween and _anim_tween.is_valid():
		_anim_tween.kill()
	sprite.frame = 0  # relaxed pad sits on the floor
	sprite.scale = Vector2.ONE
