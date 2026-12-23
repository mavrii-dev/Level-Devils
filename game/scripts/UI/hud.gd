class_name HUD
extends CanvasLayer
## In-level HUD kept as bare as Level Devil's: pause bars and a restart glyph in
## the top-left corner, a visible per-level death counter, a row of crumb pips
## next to restart, and a title card that fades out on its own. Time is
## tracked silently and only shown on the level-complete screen.

@onready var root: Control = $Root
@onready var deaths_label: Label = $Root/DeathsLabel
@onready var coins_label: Label = $Root/CoinsLabel
@onready var title_card: Control = $Root/TitleCard
@onready var title_line1: Label = $Root/TitleCard/Line1
@onready var title_line2: Label = $Root/TitleCard/Line2
@onready var title_line3: Label = $Root/TitleCard/Line3
@onready var toast: Label = $Root/Toast
@onready var quip: Label = $Root/Quip
@onready var crumbs: Array[ColorRect] = [$Root/Crumb0, $Root/Crumb1, $Root/Crumb2]

var touch_controls: TouchControls
var deaths := 0
var elapsed := 0.0
var _title_tween: Tween
var _toast_tween: Tween
var _quip_tween: Tween


func _ready() -> void:
	root.theme = UiStyle.theme()
	title_card.modulate.a = 0.0
	toast.modulate.a = 0.0
	quip.modulate.a = 0.0
	quip.position = Vector2(168,304)
	quip.size = Vector2(304,22)
	quip.add_theme_font_size_override("font_size",8)
	quip.add_theme_color_override("font_color",TilePainter.CREAM)
	var clue_box := StyleBoxFlat.new()
	clue_box.bg_color = TilePainter.RED
	quip.add_theme_stylebox_override("normal",clue_box)
	_set_crumb_dots(0, crumbs.size())
	_refresh_deaths_label()
	Locale.changed.connect(_refresh_deaths_label)


func setup(level_number: int, level_title: String, total_coins: int) -> void:
	deaths = 0
	elapsed = 0.0
	coins_label.text = Locale.fmt("CRUMBS  %d/%d", [0, total_coins])
	coins_label.visible = false
	_set_crumb_dots(0, total_coins)
	_refresh_deaths_label()


func _refresh_deaths_label() -> void:
	if deaths_label == null:
		return
	deaths_label.text = Locale.fmt("DEATHS    %d", [deaths])
	deaths_label.add_theme_font_size_override("font_size", Locale.label_size(8))


static func format_time(seconds: float) -> String:
	var total_tenths := int(roundf(maxf(seconds, 0.0) * 10.0))
	var minutes := total_tenths / 600
	var rem := total_tenths % 600
	return "%02d:%04.1f" % [minutes, float(rem) / 10.0]


func set_time(seconds: float) -> void:
	elapsed = seconds


func set_deaths(count: int, bump := false) -> void:
	deaths = count
	_refresh_deaths_label()
	if bump:
		_pulse_pips()
		if deaths_label != null:
			deaths_label.pivot_offset = deaths_label.size * 0.5
			var tw := create_tween()
			tw.tween_property(deaths_label, "scale", Vector2(1.18, 1.18), 0.05)
			tw.tween_property(deaths_label, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func set_coins(count: int, total: int, mask: int, slot := -1) -> void:
	# Kept as hidden text for tests / accessibility; the visible HUD uses dots.
	coins_label.text = Locale.fmt("CRUMBS  %d/%d", [count, total])
	_set_crumb_dots(mask, total)
	if slot >= 0 and slot < crumbs.size():
		var dot := crumbs[slot]
		dot.scale = Vector2(1.6, 1.6)
		var tw := create_tween()
		tw.tween_property(dot, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Level Devil style progress pips: one red square per crumb, dimmed until found.
func _set_crumb_dots(mask: int, total: int) -> void:
	for i in crumbs.size():
		var dot := crumbs[i]
		dot.visible = i < total
		if i < total:
			dot.color = Color(TilePainter.RED, 1.0 if mask & (1 << i) else 0.35)
			dot.pivot_offset = dot.size * 0.5


## A death nudges the pips along with the visible death counter.
func _pulse_pips() -> void:
	for i in crumbs.size():
		var dot := crumbs[i]
		if not dot.visible:
			continue
		dot.pivot_offset = dot.size * 0.5
		var tw := create_tween()
		tw.tween_property(dot, "scale", Vector2(1.25, 1.25), 0.05)
		tw.tween_property(dot, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func show_title_card(line1: String, line2: String) -> void:
	title_line1.text = line1
	title_line2.text = line2.to_upper()
	title_line3.text = ""
	if _title_tween and _title_tween.is_valid():
		_title_tween.kill()
	title_card.modulate.a = 0.0
	_title_tween = create_tween()
	_title_tween.tween_interval(0.3)
	_title_tween.tween_property(title_card, "modulate:a", 1.0, 0.25)
	_title_tween.tween_interval(1.7)
	_title_tween.tween_property(title_card, "modulate:a", 0.0, 0.5)


func show_toast(text: String, color := TilePainter.RED) -> void:
	toast.text = text
	toast.add_theme_color_override("font_color", color)
	toast.position.y = 52.0
	if _toast_tween and _toast_tween.is_valid():
		_toast_tween.kill()
	toast.modulate.a = 0.0
	_toast_tween = create_tween()
	_toast_tween.tween_property(toast, "modulate:a", 1.0, 0.1)
	_toast_tween.parallel().tween_property(toast, "position:y", 46.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_toast_tween.tween_interval(1.15)
	_toast_tween.tween_property(toast, "modulate:a", 0.0, 0.4)


func show_quip(text: String) -> void:
	quip.text = text
	quip.pivot_offset = quip.size * 0.5
	if _quip_tween and _quip_tween.is_valid():
		_quip_tween.kill()
	quip.modulate.a = 0.0
	quip.scale = Vector2(0.95, 0.95)
	_quip_tween = create_tween()
	_quip_tween.set_parallel(true)
	_quip_tween.tween_property(quip, "modulate:a", 1.0, 0.08)
	_quip_tween.tween_property(quip, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_quip_tween.set_parallel(false)
	_quip_tween.tween_interval(2.25)
	_quip_tween.tween_property(quip, "modulate:a", 0.0, 0.3)


## True when the on-screen gamepad should be shown: real touch hardware, any
## mobile build, or the `-- --touch` desktop test flag.
static func touch_enabled() -> bool:
	return DisplayServer.is_touchscreen_available() or OS.has_feature("mobile") or "--touch" in OS.get_cmdline_user_args()


func install_controls(level: Level) -> void:
	var touch := touch_enabled()
	if level.level_number == 1 and not GameManager.has_record(1):
		var hint_text := "TAP  <  >  TO MOVE      TAP  JUMP" if touch else "A D   MOVE      SPACE   JUMP      R   RETRY"
		var hint := UiStyle.make_label(hint_text, Locale.label_size(8), TilePainter.RED, true)
		hint.position = Vector2(24,56)
		root.add_child(hint)
		var fade := hint.create_tween()
		fade.tween_interval(3.0)
		fade.tween_property(hint, "modulate:a", 0.0, 0.4)
		fade.tween_callback(hint.queue_free)
	var heading := UiStyle.make_label("%02d   /   %s" % [level.level_number, Locale.t(level.level_title)], Locale.label_size(10), TilePainter.RED, true)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.name = "RoomHeading"
	heading.position = Vector2(144,8)
	heading.size = Vector2(352,18)
	root.add_child(heading)
	$Root/ResetIcon.position.x += 17
	for i in 2:
		var button := Button.new()
		button.flat = true
		button.focus_mode = Control.FOCUS_NONE
		button.position = Vector2(38*i,0)
		button.size = Vector2(38,36)
		button.pressed.connect(level._restart if i else func() -> void:
			if level.state == Level.STATE_PLAYING:
				level.pause_menu.open()
		)
		root.add_child(button)
	if touch:
		touch_controls = TouchControls.new()
		touch_controls.name = "TouchControls"
		root.add_child(touch_controls)
		get_viewport().size_changed.connect(_fit_safe_area)
		_fit_safe_area()


## Hide the touch pads (and release anything they are holding) while a menu or
## a room transition owns the screen.
func set_touch_active(active: bool) -> void:
	if touch_controls:
		touch_controls.set_active(active)


func _fit_safe_area() -> void:
	if not OS.has_feature("mobile"):
		return
	var safe := Rect2(DisplayServer.get_display_safe_area())
	if not safe.has_area():
		return
	var logical := get_viewport().get_screen_transform().affine_inverse() * safe
	var rect := logical.intersection(Rect2(0,0,640,360))
	if rect.has_area():
		root.position = rect.position
		root.scale = rect.size / Vector2(640,360)
