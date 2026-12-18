class_name CreditsPanel
extends Control
## Credits overlay (opened from the main menu). The text is built in code so the
## section list stays easy to edit.

signal closed

@onready var box: PanelContainer = $Box
@onready var scroll: ScrollContainer = $Box/Margin/Layout/Scroll
@onready var content: VBoxContainer = $Box/Margin/Layout/Scroll/Content
@onready var back_button: Button = $Box/Margin/Layout/BackButton

var _open := false


func _ready() -> void:
	theme = UiStyle.theme()
	visible = false
	_build_credits()
	Locale.changed.connect(_rebuild_credits)
	UiStyle.wire_buttons([back_button])
	back_button.pressed.connect(close)


func _rebuild_credits() -> void:
	for child in content.get_children():
		content.remove_child(child)
		child.queue_free()
	_build_credits()


func _build_credits() -> void:
	_section("GAME")
	_body("BAITFALL - an original five-room trap platformer. Design, code, art direction and sound by the BAITFALL project. Built with Godot Engine 4.7.2 (MIT licence).")
	_section("SPRITE PACK")
	_body("\"Levil Devil Assets\" by Eyoel Issayas. Free download from the author's official itch.io page: joel-tilet.itch.io/levil-devil-assets. That page does not publish explicit licence terms, so the pack is used with credit and gratitude. BAITFALL's logo, backgrounds, level layout and title are original and do not reuse the pack's scenes.")
	_section("FONT")
	_body("Silkscreen by Jason Kottke and Fusion Pixel by TakWolf - both SIL Open Font License 1.1. Full licence texts ship in game/assets/fonts/.")
	_section("AUDIO")
	_body("All music and sound effects were synthesised for this project with Python and ffmpeg (see game/tools/audio).")
	_section("THANKS")
	_body("Everyone who kept walking into the obvious trap.")


func _section(text: String) -> void:
	var label := UiStyle.make_label(Locale.t(text), Locale.label_size(8), TilePainter.RED, true)
	label.add_theme_constant_override("line_spacing", 2)
	content.add_child(label)


func _body(text: String) -> void:
	var label := UiStyle.make_label(Locale.t(text), Locale.label_size(8), TilePainter.INK)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(350.0, 0.0)
	label.add_theme_constant_override("line_spacing", 3)
	content.add_child(label)


func is_open() -> bool:
	return _open


func open() -> void:
	if _open:
		return
	_open = true
	visible = true
	modulate.a = 0.0
	box.pivot_offset = box.size * 0.5
	box.scale = Vector2(0.94, 0.94)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "modulate:a", 1.0, 0.16)
	tw.tween_property(box, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await get_tree().process_frame
	scroll.scroll_vertical = 0
	back_button.grab_focus()


func close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	AudioManager.play_sfx("ui_back", 0.0)
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if _open and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		close()
