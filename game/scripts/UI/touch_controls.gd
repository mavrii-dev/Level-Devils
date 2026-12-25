class_name TouchControls
extends Control
## On-screen touch gamepad for phones and tablets (also shown on desktop when the
## game is started with `-- --touch`). Left / right sit together under the left
## thumb so a finger can slide between them without lifting; jump sits under the
## right thumb. Every pad drives the same Input action as the keyboard, so the
## player controller, tests and gameplay traps need only one input path.

const ACTIONS: Array[String] = ["move_left", "move_right", "jump"]
const PAD_NAMES: Array[String] = ["LeftButton", "RightButton", "JumpButton"]
## Pad centres in the 640x360 HUD space.
const PAD_CENTERS: Array[Vector2] = [
	Vector2(48.0, 318.0),
	Vector2(124.0, 318.0),
	Vector2(592.0, 318.0),
]
## Generous hit boxes around the visible 64x56 faces.
const HIT_SIZE := Vector2(72.0, 68.0)
const FACE_SIZE := Vector2(64.0, 56.0)
const FACE_RADIUS := 8
const IDLE_ALPHA := 0.72
const PRESSED_ALPHA := 0.96
const PRESS_DROP := 2.0

var pads: Array[TouchScreenButton] = []
var _faces: Array[Panel] = []
var _active := true


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_pads()


func _build_pads() -> void:
	for i in ACTIONS.size():
		var pad := TouchScreenButton.new()
		pad.name = PAD_NAMES[i]
		pad.action = ACTIONS[i]
		# Left and right accept a finger sliding in from the neighbouring pad,
		# so changing direction never needs a second finger or a lift.
		pad.passby_press = i != 2
		var hit := RectangleShape2D.new()
		hit.size = HIT_SIZE
		pad.shape = hit
		pad.position = PAD_CENTERS[i]
		pad.modulate = Color(1.0, 1.0, 1.0, IDLE_ALPHA)

		var face := Panel.new()
		face.name = "Face"
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		face.size = FACE_SIZE
		face.position = -FACE_SIZE * 0.5
		face.add_theme_stylebox_override("panel", _face_style())
		face.add_child(_make_face_content(i))
		pad.add_child(face)
		pad.pressed.connect(_on_pad_pressed.bind(i))
		pad.released.connect(_on_pad_released.bind(i))

		add_child(pad)
		pads.append(pad)
		_faces.append(face)


func _face_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = TilePainter.RED
	style.border_color = TilePainter.RED_DEEP
	style.set_border_width_all(2)
	style.set_corner_radius_all(FACE_RADIUS)
	return style


func _make_face_content(index: int) -> Control:
	var box := Control.new()
	box.name = "Content"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.size = FACE_SIZE
	if index < 2:
		var glyph := UiStyle.make_label("<" if index == 0 else ">", 24, TilePainter.CREAM, true)
		glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		glyph.size = FACE_SIZE
		glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(glyph)
	else:
		# Drawn arrow instead of a font glyph so the jump pad reads clearly at
		# any size; the caption is localised (EN "JUMP", ZH "跳").
		var arrow := Polygon2D.new()
		arrow.name = "Arrow"
		arrow.polygon = PackedVector2Array([
			Vector2(0.0, -7.0),
			Vector2(9.0, 7.0),
			Vector2(-9.0, 7.0),
		])
		arrow.color = TilePainter.CREAM
		arrow.position = Vector2(FACE_SIZE.x * 0.5, 18.0)
		box.add_child(arrow)
		var caption := UiStyle.make_label(
			Locale.t("JUMP"),
			Locale.label_size(8),
			TilePainter.CREAM,
			true
		)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		caption.position = Vector2(0.0, 28.0)
		caption.size = Vector2(FACE_SIZE.x, 20.0)
		caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(caption)
	return box


func _on_pad_pressed(index: int) -> void:
	if not _active:
		return
	pads[index].modulate = Color(1.12, 1.06, 1.0, PRESSED_ALPHA)
	_faces[index].position.y = -FACE_SIZE.y * 0.5 + PRESS_DROP


func _on_pad_released(index: int) -> void:
	_rest_pad(index)


func _rest_pad(index: int) -> void:
	pads[index].modulate = Color(1.0, 1.0, 1.0, IDLE_ALPHA)
	_faces[index].position.y = -FACE_SIZE.y * 0.5


## Hide the pads during pause / room transitions. Hiding a TouchScreenButton
## releases any action it was holding, so nothing stays stuck when play resumes.
func set_active(active: bool) -> void:
	_active = active
	visible = active
	for i in pads.size():
		_rest_pad(i)


func is_active() -> bool:
	return _active
