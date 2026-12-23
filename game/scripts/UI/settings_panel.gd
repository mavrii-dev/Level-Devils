class_name SettingsPanel
extends Control
## Settings overlay (opened from the main menu): music / SFX volume steppers,
## screen-shake toggle and fullscreen toggle. Changes apply immediately and are saved on close.

signal closed

const STEP := 0.1

@onready var dim: ColorRect = $Dim
@onready var box: PanelContainer = $Box
@onready var lang_toggle: Button = $Box/Margin/Layout/LangRow/Toggle
@onready var music_value: Label = $Box/Margin/Layout/MusicRow/Value
@onready var sfx_value: Label = $Box/Margin/Layout/SfxRow/Value
@onready var shake_toggle: Button = $Box/Margin/Layout/ShakeRow/Toggle
@onready var fullscreen_toggle: Button = $Box/Margin/Layout/FullRow/Toggle
@onready var music_minus: Button = $Box/Margin/Layout/MusicRow/Minus
@onready var music_plus: Button = $Box/Margin/Layout/MusicRow/Plus
@onready var sfx_minus: Button = $Box/Margin/Layout/SfxRow/Minus
@onready var sfx_plus: Button = $Box/Margin/Layout/SfxRow/Plus
@onready var back_button: Button = $Box/Margin/Layout/BackButton

var _open := false


func _ready() -> void:
	theme = UiStyle.theme()
	visible = false
	UiStyle.wire_buttons([lang_toggle, music_minus, music_plus, sfx_minus, sfx_plus, shake_toggle, fullscreen_toggle, back_button])
	lang_toggle.pressed.connect(_cycle_language)
	music_minus.pressed.connect(func() -> void: _change_music(-STEP))
	music_plus.pressed.connect(func() -> void: _change_music(STEP))
	sfx_minus.pressed.connect(func() -> void: _change_sfx(-STEP))
	sfx_plus.pressed.connect(func() -> void: _change_sfx(STEP))
	shake_toggle.pressed.connect(_toggle_shake)
	fullscreen_toggle.pressed.connect(_toggle_fullscreen)
	fullscreen_toggle.get_parent().visible = OS.has_feature("pc")
	back_button.pressed.connect(close)
	var reset := Button.new()
	reset.text = "RESET PROGRESS"
	reset.add_theme_font_size_override("font_size",8)
	$Box/Margin/Layout.add_child(reset)
	reset.pressed.connect(confirm_reset.bind(reset))
	closed.connect(func(): reset.text = "RESET PROGRESS")
	refresh()


func is_open() -> bool:
	return _open


func open() -> void:
	if _open:
		return
	_open = true
	refresh()
	visible = true
	modulate.a = 0.0
	box.pivot_offset = box.size * 0.5
	box.scale = Vector2(0.94, 0.94)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "modulate:a", 1.0, 0.16)
	tw.tween_property(box, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	music_minus.grab_focus()


func close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	GameManager.save_settings()
	AudioManager.play_sfx("ui_back", 0.0)
	closed.emit()


func refresh() -> void:
	lang_toggle.text = Locale.native_name()
	music_value.text = "%d%%" % int(roundf(GameManager.music_volume * 100.0))
	sfx_value.text = "%d%%" % int(roundf(GameManager.sfx_volume * 100.0))
	shake_toggle.text = "ON" if GameManager.screen_shake else "OFF"
	fullscreen_toggle.text = "ON" if GameManager.fullscreen else "OFF"


func _cycle_language() -> void:
	AudioManager.play_sfx("ui_select", 0.0)
	Locale.cycle_locale()
	# the row labels re-translate themselves; the toggle shows the new language name
	refresh()


func _change_music(delta: float) -> void:
	GameManager.set_music_volume(snappedf(GameManager.music_volume + delta, STEP))
	AudioManager.play_sfx("ui_move", 0.0)
	refresh()


func _change_sfx(delta: float) -> void:
	GameManager.set_sfx_volume(snappedf(GameManager.sfx_volume + delta, STEP))
	AudioManager.play_sfx("ui_select", 0.0)
	refresh()


func _toggle_shake() -> void:
	GameManager.set_screen_shake(not GameManager.screen_shake)
	AudioManager.play_sfx("ui_select", 0.0)
	refresh()


func _toggle_fullscreen() -> void:
	GameManager.set_fullscreen(not GameManager.fullscreen)
	AudioManager.play_sfx("ui_select", 0.0)
	refresh()


func _unhandled_input(event: InputEvent) -> void:
	if _open and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		close()

func confirm_reset(button:Button) -> void:
	if button.text == "RESET PROGRESS":
		button.text = "ERASE RECORDS, COINS AND SKINS? PRESS AGAIN"
		return
	GameManager.records.clear()
	GameManager.reset_rewards()
	GameManager.lifetime_deaths = 0
	GameManager.save_settings()
	button.text = "RESET PROGRESS"
	close()
