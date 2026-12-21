extends Control
## Main menu controller. Keyboard + mouse friendly; opens the settings / credits overlays.

@onready var play_button: Button = $Menu/PlayTile
@onready var rooms_button: Button = $Menu/RoomsTile
@onready var settings_button: Button = $Menu/SettingsTile
@onready var credits_button: Button = $Menu/CreditsTile
@onready var quit_button: Button = $Menu/QuitTile
@onready var record_label: Label = $RecordLabel
@onready var settings_panel: SettingsPanel = $SettingsPanel
@onready var credits_panel: CreditsPanel = $CreditsPanel
@onready var rooms_panel: RoomsPanel = $RoomsPanel

var _quitting := false


func _ready() -> void:
	theme = UiStyle.theme()
	quit_button.visible = OS.has_feature("pc")
	if GameManager.rooms_cleared() > 0:
		play_button.set("tile_label", "CONTINUE")
	UiStyle.wire_buttons([play_button, rooms_button, settings_button, credits_button, quit_button])
	play_button.pressed.connect(_on_play_pressed)
	rooms_button.pressed.connect(_on_rooms_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	credits_button.pressed.connect(_on_credits_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	settings_panel.closed.connect(_on_panel_closed)
	Locale.changed.connect(_refresh_record)
	credits_panel.closed.connect(_on_panel_closed)
	rooms_panel.closed.connect(_on_rooms_closed)
	rooms_panel.room_chosen.connect(_on_room_chosen)
	_refresh_record()
	AudioManager.play_music("menu_theme")
	play_button.call_deferred("grab_focus")


func _refresh_record() -> void:
	play_button.set("tile_label", "CONTINUE" if GameManager.rooms_cleared()>0 else "PLAY")
	play_button.queue_redraw()
	if GameManager.rooms_cleared() > 0:
		record_label.text = Locale.fmt("ROOMS CLEARED  //  %d / %d", [GameManager.rooms_cleared(), GameManager.level_count()])
		record_label.add_theme_color_override("font_color", TilePainter.CREAM)
	else:
		record_label.text = Locale.fmt("%d ROOMS  //  ONE WAY OUT", [GameManager.level_count()])
		record_label.add_theme_color_override("font_color", TilePainter.CREAM)


func _any_panel_open() -> bool:
	return settings_panel.is_open() or credits_panel.is_open() or rooms_panel.is_open()


func _on_play_pressed() -> void:
	if _any_panel_open() or GameManager.is_transitioning():
		return
	AudioManager.play_sfx("ui_select", 0.0)
	GameManager.change_scene(GameManager.level_scene(GameManager.continue_room()))


func _on_rooms_pressed() -> void:
	if _any_panel_open():
		return
	AudioManager.play_sfx("ui_select", 0.0)
	rooms_panel.open()


func _on_room_chosen(level_number: int) -> void:
	if GameManager.is_transitioning():
		return
	GameManager.change_scene(GameManager.level_scene(level_number))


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


func _on_rooms_closed() -> void:
	_refresh_record()
	if not GameManager.is_transitioning():
		rooms_button.grab_focus()


## Android hardware Back button: first closes an open panel, then leaves the app.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		handle_back_request()


func handle_back_request() -> bool:
	if _quitting or GameManager.is_transitioning():
		return false
	if settings_panel.is_open():
		settings_panel.close()
		return true
	if credits_panel.is_open():
		credits_panel.close()
		return true
	if rooms_panel.is_open():
		rooms_panel.close()
		return true
	_quit_from_back()
	return true


func _quit_from_back() -> void:
	if _quitting:
		return
	_quitting = true
	AudioManager.play_sfx("ui_back", 0.0)
	await GameManager.fade_out(0.2)
	get_tree().quit()
