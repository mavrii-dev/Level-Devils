extends Control
## Main menu controller. Keyboard + mouse friendly; opens the settings / credits overlays.

@onready var play_button: Button = $Menu/PlayTile
@onready var settings_button: Button = $Menu/SettingsTile
@onready var credits_button: Button = $Menu/CreditsTile
@onready var quit_button: Button = $Menu/QuitTile
@onready var record_label: Label = $RecordLabel
@onready var settings_panel: SettingsPanel = $SettingsPanel
@onready var credits_panel: CreditsPanel = $CreditsPanel

var _quitting := false


func _ready() -> void:
	theme = UiStyle.theme()
	UiStyle.wire_buttons([play_button, settings_button, credits_button, quit_button])
	play_button.pressed.connect(_on_play_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	credits_button.pressed.connect(_on_credits_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	settings_panel.closed.connect(_on_panel_closed)
	Locale.changed.connect(_refresh_record)
	credits_panel.closed.connect(_on_panel_closed)
	_refresh_record()
	AudioManager.play_music("menu_theme")
	play_button.call_deferred("grab_focus")


func _refresh_record() -> void:
	if GameManager.best_deaths >= 0:
		record_label.text = Locale.fmt("BEST RUN  //  %d DEATHS  //  %s", [GameManager.best_deaths, HUD.format_time(GameManager.best_time)])
		record_label.add_theme_color_override("font_color", TilePainter.RED_HOT)
	else:
		record_label.text = Locale.t("NO RECORD YET  //  THE FLOOR IS WAITING")
		record_label.add_theme_color_override("font_color", Color(TilePainter.RED, 0.75))


func _any_panel_open() -> bool:
	return settings_panel.is_open() or credits_panel.is_open()


func _on_play_pressed() -> void:
	if _any_panel_open() or GameManager.is_transitioning():
		return
	AudioManager.play_sfx("ui_select", 0.0)
	GameManager.change_scene(GameManager.SCENE_LEVEL)


func _on_settings_pressed() -> void:
	if _any_panel_open():
		return
	AudioManager.play_sfx("ui_select", 0.0)
	settings_panel.open()


func _on_credits_pressed() -> void:
	if _any_panel_open():
		return
	AudioManager.play_sfx("ui_select", 0.0)
	credits_panel.open()


func _on_quit_pressed() -> void:
	if _any_panel_open() or _quitting:
		return
	_quitting = true
	AudioManager.play_sfx("ui_back", 0.0)
	await GameManager.fade_out(0.25)
	get_tree().quit()


func _on_panel_closed() -> void:
	_refresh_record()
	if not GameManager.is_transitioning():
		play_button.grab_focus()
