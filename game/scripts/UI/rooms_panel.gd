class_name RoomsPanel
extends Control
## Room select overlay (opened from the main menu): one card per room with its
## title and best run, plus a button to enter it. Rebuilt in code so live language
## switching and newly recorded bests are always reflected.

signal closed
signal room_chosen(level_number: int)

@onready var box: PanelContainer = $Box
@onready var list: VBoxContainer = $Box/Margin/Layout/Scroll/List
@onready var back_button: Button = $Box/Margin/Layout/BackButton

var _open := false
var _leaving := false
var _enter_buttons: Array[Button] = []


func _ready() -> void:
	theme = UiStyle.theme()
	visible = false
	UiStyle.wire_buttons([back_button])
	back_button.pressed.connect(close)
	Locale.changed.connect(_rebuild)
	_rebuild()


func is_open() -> bool:
	return _open


func open() -> void:
	if _open:
		return
	_open = true
	_leaving = false
	_rebuild()
	visible = true
	modulate.a = 0.0
	box.pivot_offset = box.size * 0.5
	box.scale = Vector2(0.94, 0.94)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "modulate:a", 1.0, 0.16)
	tw.tween_property(box, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await get_tree().process_frame
	if _open and not _enter_buttons.is_empty():
		_enter_buttons[GameManager.continue_room()-1].grab_focus()
		$Box/Margin/Layout/Scroll.ensure_control_visible(_enter_buttons[GameManager.continue_room()-1])


func close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	AudioManager.play_sfx("ui_back", 0.0)
	closed.emit()


## Number of enter buttons in the list (one per room), used by tests.
func room_count() -> int:
	return maxi(_enter_buttons.size() - 1, 0)


func _rebuild() -> void:
	_enter_buttons.clear()
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()
	for level_number in range(1, GameManager.level_count() + 1):
		var card := PanelContainer.new()
		card.name = "Room%d" % level_number
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", _card_style())
		var margin := MarginContainer.new()
		margin.add_theme_constant_override("margin_left", 8)
		margin.add_theme_constant_override("margin_right", 6)
		margin.add_theme_constant_override("margin_top", 3)
		margin.add_theme_constant_override("margin_bottom", 3)
		card.add_child(margin)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		margin.add_child(row)
		var text_box := VBoxContainer.new()
		text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_box.add_theme_constant_override("separation", 0)
		row.add_child(text_box)
		var title_text := Locale.fmt("ROOM %02d  //  %s", [level_number, Locale.t(GameManager.level_title(level_number))])
		text_box.add_child(UiStyle.make_label(title_text, Locale.label_size(12), TilePainter.RED, true))
		var record_text := ""
		if GameManager.has_record(level_number):
			record_text = Locale.fmt("BEST  //  %d DEATHS  //  %s", [
				GameManager.best_deaths_for(level_number),
				HUD.format_time(GameManager.best_time_for(level_number)),
			])
		else:
			record_text = Locale.t("NO RECORD YET")
		text_box.add_child(UiStyle.make_label(record_text, Locale.label_size(8), Color(TilePainter.RED, 0.8)))
		if level_number in [1,20] and GameManager.coins.get(level_number,0) != 7:
			text_box.add_child(UiStyle.make_label("ALL 3 COINS OPEN A SECRET ROOM",8,TilePainter.RED_HOT,true))
		var enter := Button.new()
		enter.name = "Enter"
		enter.text = Locale.t("ENTER")
		enter.disabled = level_number > GameManager.continue_room() and not GameManager.has_record(level_number)
		if enter.disabled:
			enter.text = Locale.t("LOCKED")
		enter.custom_minimum_size = Vector2(70, 24)
		enter.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		UiStyle.wire_buttons([enter])
		enter.pressed.connect(_on_room_pressed.bind(level_number))
		row.add_child(enter)
		list.add_child(card)
		_enter_buttons.append(enter)
	_enter_buttons.append(back_button)


func _card_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = TilePainter.CREAM
	sb.border_color = TilePainter.RED
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.border_width_top = 2
	sb.border_width_bottom = 2
	sb.content_margin_left = 0.0
	sb.content_margin_right = 0.0
	sb.content_margin_top = 0.0
	sb.content_margin_bottom = 0.0
	return sb


func _on_room_pressed(level_number: int) -> void:
	if _leaving or not _open:
		return
	_leaving = true
	AudioManager.play_sfx("ui_select", 0.0)
	room_chosen.emit(level_number)
	# The menu fades to the chosen room right away; hide the overlay without a
	# back sound so the fade reveals no panel sitting on top of the old menu.
	if _open:
		_open = false
		visible = false
		closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if _open and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		close()
