class_name PauseMenu
extends CanvasLayer
## In-level pause overlay. Pauses the scene tree while open.

signal restart_requested
signal menu_requested

@onready var root: Control = $Root
@onready var resume_button: Button = $Root/Menu/Layout/ResumeButton
@onready var restart_button: Button = $Root/Menu/Layout/RestartButton
@onready var menu_button: Button = $Root/Menu/Layout/MenuButton
@onready var hint_label: Label = $Root/Menu/Layout/Hint


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	root.theme = UiStyle.theme()
	UiStyle.wire_buttons([resume_button, restart_button, menu_button])
	resume_button.pressed.connect(_on_resume_pressed)
	restart_button.pressed.connect(_on_restart_pressed)
	menu_button.pressed.connect(_on_menu_pressed)


func open() -> void:
	if visible:
		return
	visible = true
	get_tree().paused = true
	hint_label.text = Locale.t("TAP  RESUME" if HUD.touch_enabled() else "ESC  RESUME")
	root.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(root, "modulate:a", 1.0, 0.12)
	resume_button.grab_focus()


func close() -> void:
	if not visible:
		return
	visible = false
	get_tree().paused = false


func _on_resume_pressed() -> void:
	AudioManager.play_sfx("ui_select", 0.0)
	close()


func _on_restart_pressed() -> void:
	AudioManager.play_sfx("ui_select", 0.0)
	restart_requested.emit()


func _on_menu_pressed() -> void:
	AudioManager.play_sfx("ui_back", 0.0)
	menu_requested.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_on_resume_pressed()
