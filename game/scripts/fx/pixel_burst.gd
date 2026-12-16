class_name PixelBurst
extends Node2D
## Lightweight one-shot square-pixel particle burst (drawn manually, no GPU particles).
## Usage: PixelBurst.spawn(parent, world_pos, color, amount, speed, size, lifetime, gravity, direction, spread)

var _parts: Array[Dictionary] = []
var _max_life := 0.5
var _active := false


## Spawn a burst as a child of `parent` at local position `pos`.
static func spawn(parent: Node, pos: Vector2, color: Color, amount := 12, speed := 120.0,
		size := 3, lifetime := 0.5, gravity := 600.0, direction := Vector2.UP,
		spread := 180.0, speed_variance := 0.55) -> PixelBurst:
	var burst := PixelBurst.new()
	burst.position = pos
	burst.z_index = 60
	burst._init_particles(color, amount, speed, size, lifetime, gravity, direction, spread, speed_variance)
	parent.add_child(burst)
	return burst


func _init_particles(color: Color, amount: int, speed: float, size: int, lifetime: float,
		gravity: float, direction: Vector2, spread: float, speed_variance: float) -> void:
	_max_life = lifetime
	var base_angle := direction.angle() if direction.length() > 0.01 else -PI * 0.5
	var spread_rad := deg_to_rad(spread)
	for i in amount:
		var angle := base_angle + randf_range(-spread_rad * 0.5, spread_rad * 0.5)
		var spd := speed * randf_range(1.0 - speed_variance, 1.0 + speed_variance)
		var life := lifetime * randf_range(0.55, 1.0)
		var shade := randf_range(0.82, 1.15)
		var c := Color(color.r * shade, color.g * shade, color.b * shade, 1.0)
		_parts.append({
			"pos": Vector2.ZERO,
			"vel": Vector2(cos(angle), sin(angle)) * spd,
			"color": c,
			"size": float(maxi(1, size - (1 if randf() < 0.35 else 0))),
			"life": life,
			"max_life": life,
			"gravity": gravity,
		})


func _ready() -> void:
	_active = true


func _process(delta: float) -> void:
	if not _active:
		return
	var any_alive := false
	for p in _parts:
		p["life"] -= delta
		if p["life"] > 0.0:
			any_alive = true
			p["vel"].y += p["gravity"] * delta
			p["pos"] += p["vel"] * delta
	if not any_alive:
		_active = false
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	for p in _parts:
		var life: float = p["life"]
		if life <= 0.0:
			continue
		var max_life: float = p["max_life"]
		var k := clampf(life / max_life, 0.0, 1.0)
		var c: Color = p["color"]
		c.a = clampf(k * 2.2, 0.0, 1.0)
		var s: float = p["size"]
		# shrink the square as it dies (snaps to whole pixels)
		var cur := maxf(1.0, roundf(s * (0.45 + 0.55 * k)))
		var pos: Vector2 = p["pos"]
		draw_rect(Rect2(roundf(pos.x - cur * 0.5), roundf(pos.y - cur * 0.5), cur, cur), c, true)
