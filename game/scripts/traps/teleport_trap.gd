class_name TeleportTrap
extends Trap
## A floor/air portal that relocates the player to `target_offset` (relative to the
## trap origin) after a very short flicker. It can throw them forward over a hazard,
## sideways onto a bonus ledge, or backwards as a mean shortcut. Resets on death.
## Origin = top-left of the trigger rectangle.

@export var zone_size := Vector2(64, 64)
@export var target_offset := Vector2(200, 0)
@export var delay := 0.06
@export var cooldown_time := 0.5

var _sensor: Area2D
var _shape: CollisionShape2D
var _armed_player: Player = null
var _timer := -1.0
var _cooldown := 0.0
var _t := 0.0


func _ready() -> void:
	super._ready()
	add_to_group("teleports")
	_sensor = Area2D.new()
	_sensor.name = "Sensor"
	_sensor.collision_layer = 8
	_sensor.collision_mask = 2
	_sensor.monitoring = true
	_sensor.monitorable = false
	_sensor.position = zone_size * 0.5
	add_child(_sensor)
	_shape = CollisionShape2D.new()
	_shape.name = "Shape"
	var box := RectangleShape2D.new()
	box.size = zone_size
	_shape.shape = box
	_sensor.add_child(_shape)
	_sensor.area_entered.connect(_on_area_entered)
	reset_trap()


func _on_area_entered(area: Area2D) -> void:
	if not Trap.is_player_area(area):
		return
	if _armed_player != null or _cooldown > 0.0:
		return
	var p := area.get_parent() as Player
	if p == null:
		return
	_armed_player = p
	_timer = delay
	AudioManager.play_sfx("trap_click", 0.04, 0.0)
	triggered.emit(global_position + zone_size * 0.5, 0.6)


func _physics_process(delta: float) -> void:
	_t += delta
	if _cooldown > 0.0:
		_cooldown -= delta
	if _armed_player != null:
		_timer -= delta
		if _timer <= 0.0:
			var p := _armed_player
			_armed_player = null
			if is_instance_valid(p) and p.alive:
				_do_teleport(p)
	queue_redraw()


func _do_teleport(p: Player) -> void:
	var from := p.global_position
	var target := global_position + target_offset
	p.warp_to(target)
	_cooldown = cooldown_time
	AudioManager.play_sfx("door_dash", 0.03, -1.0)
	triggered.emit(target, 1.8)
	_spawn_burst(from, TilePainter.CREAM)
	_spawn_burst(target, TilePainter.ORANGE_HOT)


func _spawn_burst(pos: Vector2, color: Color) -> void:
	var level := get_tree().get_first_node_in_group("levels")
	if level == null:
		return
	var fx := level.get_node_or_null("FX")
	if fx != null:
		PixelBurst.spawn(fx, pos + Vector2(0.0, -24.0), color, 12, 140.0, 2, 0.4, 300.0, Vector2.UP, 360.0)


func reset_trap() -> void:
	_armed_player = null
	_timer = -1.0
	_cooldown = 0.0
	_t = 0.0
	if is_node_ready() and _sensor != null:
		_sensor.set_deferred("monitoring", true)
	queue_redraw()


func _draw() -> void:
	var pulse := 0.5 + 0.5 * sin(_t * 8.0)
	var center := zone_size * 0.5
	var half := zone_size * 0.5
	var col := Color(TilePainter.CREAM, 0.35 + 0.35 * pulse)
	# corner brackets
	var arm := minf(half.x, half.y) * 0.55
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var c := center + Vector2(half.x * sx, half.y * sy)
			draw_line(c, c + Vector2(-arm * sx, 0.0), col, 2.0)
			draw_line(c, c + Vector2(0.0, -arm * sy), col, 2.0)
	# spinning diamond in the middle
	var r := minf(half.x, half.y) * 0.42
	var a := _t * 4.0
	var pts := PackedVector2Array()
	for i in 4:
		var ang := a + float(i) * PI * 0.5
		pts.append(center + Vector2(cos(ang), sin(ang)) * r)
	draw_colored_polygon(pts, Color(TilePainter.RED, 0.55))
	draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), TilePainter.CREAM, 1.0)
