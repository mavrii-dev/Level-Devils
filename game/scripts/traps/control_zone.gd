class_name ControlZone
extends Area2D
## A marked section that reverses horizontal input while the player is inside it.
## The banner and chevrons warn the player before they step in; respawning resets
## the effect, and leaving the rectangle restores normal controls.

signal triggered(world_pos: Vector2, shake: float)

@export var zone_size := Vector2(180, 300):
	set(value):
		zone_size = value
		if is_node_ready():
			_rebuild()
@export var invert := true

var _shape: CollisionShape2D
var _inside := false
var _t := 0.0


func _ready() -> void:
	add_to_group("traps")
	add_to_group("control_zones")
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
		p.invert_controls = invert
		_announce()
	elif not now_inside and _inside:
		var other := get_tree().get_first_node_in_group("player") as Player
		if other != null:
			other.invert_controls = false
	_inside = now_inside
	queue_redraw()


func _announce() -> void:
	AudioManager.play_sfx("trap_click", 0.04, 0.5)
	triggered.emit(global_position + zone_size * 0.5, 0.7)
	var level := get_tree().get_first_node_in_group("levels") as Level
	if level != null and level.hud != null:
		level.hud.show_toast(Locale.t("CONTROLS REVERSED"), TilePainter.RED_HOT)


func reset_trap() -> void:
	_inside = false
	_t = 0.0
	var p := get_tree().get_first_node_in_group("player") as Player
	if p != null:
		p.invert_controls = false
	queue_redraw()


func is_player_inside() -> bool:
	return _inside


func _draw() -> void:
	# Side rails + a warning banner; arrows point the way the keys will actually do.
	var pulse := 0.5 + 0.5 * sin(_t * 5.0)
	var border := Color(TilePainter.RED_HOT, 0.45 + 0.35 * pulse)
	draw_rect(Rect2(0.0, 0.0, zone_size.x, zone_size.y), Color(TilePainter.RED_DEEP, 0.06), true)
	draw_line(Vector2(0.0, 0.0), Vector2(0.0, zone_size.y), border, 2.0)
	draw_line(Vector2(zone_size.x, 0.0), Vector2(zone_size.x, zone_size.y), border, 2.0)
	# banner near the top of the zone
	var bw := minf(zone_size.x - 8.0, 148.0)
	var bx := (zone_size.x - bw) * 0.5
	var by := 10.0
	draw_rect(Rect2(bx, by, bw, 20.0), TilePainter.RED_DEEP, true)
	draw_rect(Rect2(bx + 2.0, by + 2.0, bw - 4.0, 16.0), TilePainter.RED, true)
	_draw_banner_text(Locale.t("CONTROLS REVERSED"), bx, by, bw)
	# moving left/right chevrons along the bottom of the banner
	var y := by + 28.0
	var scroll := fmod(_t * 26.0, 18.0)
	var x := -18.0 + scroll
	while x < zone_size.x:
		var dir := -1.0 if x < zone_size.x * 0.5 else 1.0
		var tip := Vector2(x + 4.0 * dir, y + 4.0)
		draw_line(Vector2(x - 4.0 * dir, y), tip, TilePainter.CREAM, 2.0)
		draw_line(Vector2(x - 4.0 * dir, y + 8.0), tip, TilePainter.CREAM, 2.0)
		x += 18.0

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
