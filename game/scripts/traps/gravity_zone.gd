class_name GravityZone
extends Area2D
## A marked section where gravity points the other way while the player is inside.
## Put it under a ceiling: the hero floats up, walks the underside, and drops back
## down when leaving the zone. Respawn always restores normal gravity.

signal triggered(world_pos: Vector2, shake: float)

@export var zone_size := Vector2(210, 300):
	set(value):
		zone_size = value
		if is_node_ready():
			_rebuild()

var _shape: CollisionShape2D
var _inside := false
var _t := 0.0


func _ready() -> void:
	add_to_group("traps")
	add_to_group("gravity_zones")
	collision_layer = 8
	collision_mask = 2
	monitoring = true
	monitorable = false
	_shape = CollisionShape2D.new()
	_shape.name = "Shape"
	add_child(_shape)
	_rebuild()
	reset_trap()


func _rebuild() -> void:
	if _shape != null:
		var box := RectangleShape2D.new()
		box.size = zone_size
		_shape.shape = box
		_shape.position = zone_size * 0.5
	queue_redraw()


func _player_inside() -> Player:
	for area in get_overlapping_areas():
		if Trap.is_player_area(area):
			return area.get_parent() as Player
	return null


func _physics_process(delta: float) -> void:
	_t += delta
	var p := _player_inside()
	var now_inside := p != null
	if now_inside and not _inside:
		p.set_gravity_dir(-1.0)
		_announce()
	elif not now_inside and _inside:
		var other := get_tree().get_first_node_in_group("player") as Player
		if other != null and other.alive:
			other.set_gravity_dir(1.0)
	_inside = now_inside
	queue_redraw()


func _announce() -> void:
	AudioManager.play_sfx("trap_click", 0.04, 0.5)
	triggered.emit(global_position + zone_size * 0.5, 0.7)
	var level := get_tree().get_first_node_in_group("levels") as Level
	if level != null and level.hud != null:
		level.hud.show_toast(Locale.t("GRAVITY FLIPPED"), TilePainter.ORANGE_HOT)


func reset_trap() -> void:
	_inside = false
	_t = 0.0
	var p := get_tree().get_first_node_in_group("player") as Player
	if p != null:
		p.set_gravity_dir(1.0)
	queue_redraw()


func is_player_inside() -> bool:
	return _inside


func _draw() -> void:
	var pulse := 0.5 + 0.5 * sin(_t * 5.0)
	var border := Color(TilePainter.ORANGE_HOT, 0.45 + 0.35 * pulse)
	draw_rect(Rect2(0.0, 0.0, zone_size.x, zone_size.y), Color(TilePainter.ORANGE_HOT, 0.05), true)
	draw_line(Vector2(0.0, 0.0), Vector2(0.0, zone_size.y), border, 2.0)
	draw_line(Vector2(zone_size.x, 0.0), Vector2(zone_size.x, zone_size.y), border, 2.0)
	var bw := minf(zone_size.x - 8.0, 148.0)
	var bx := (zone_size.x - bw) * 0.5
	var by := 10.0
	draw_rect(Rect2(bx, by, bw, 20.0), TilePainter.RED_DEEP, true)
	draw_rect(Rect2(bx + 2.0, by + 2.0, bw - 4.0, 16.0), TilePainter.RED, true)
	_draw_banner_text(Locale.t("GRAVITY FLIPPED"), bx, by, bw)
	# rising arrows
	var scroll := fmod(_t * 30.0, 16.0)
	var x := 12.0
	while x < zone_size.x - 8.0:
		var y := zone_size.y - 12.0 - scroll
		while y > by + 26.0:
			var tip := Vector2(x, y - 6.0)
			draw_line(Vector2(x - 4.0, y), tip, TilePainter.CREAM, 2.0)
			draw_line(Vector2(x + 4.0, y), tip, TilePainter.CREAM, 2.0)
			y -= 32.0
		x += 28.0

func _draw_banner_text(text: String, bx: float, by: float, bw: float) -> void:
	# Fit the label inside narrow zones: prefer a compact two-line split over
	# clipping or shrinking text below legibility.
	var font := UiStyle.bold()
	var base_size := Locale.label_size(8)
	var inner := maxf(8.0, bw - 8.0)
	var fs := base_size
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	if width <= inner:
		draw_string(font, Vector2(bx, by + 13.0), text, HORIZONTAL_ALIGNMENT_CENTER, bw, fs, TilePainter.CREAM)
		return
	var parts := text.split(" ", false)
	if parts.size() >= 2:
		var lines: Array[String] = [parts[0]]
		if parts.size() > 2:
			lines.append(" ".join(parts.slice(1)))
		else:
			lines.append(parts[1])
		var maxw := 0.0
		for line in lines:
			maxw = maxf(maxw, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
		if maxw <= inner:
			var line_h := minf(9.0, 18.0 / float(lines.size()))
			var total_h := line_h * float(lines.size())
			var ty := by + (20.0 - total_h) * 0.5 + font.get_ascent(fs) * (line_h / maxf(1.0, float(fs)))
			for i in lines.size():
				draw_string(font, Vector2(bx, ty + float(i) * line_h), lines[i], HORIZONTAL_ALIGNMENT_CENTER, bw, fs, TilePainter.CREAM)
			return
	while fs > 5 and width > inner:
		fs -= 1
		width = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(font, Vector2(bx, by + 13.0), text, HORIZONTAL_ALIGNMENT_CENTER, bw, fs, TilePainter.CREAM)
