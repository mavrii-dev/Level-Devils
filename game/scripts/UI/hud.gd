class_name HUD
extends CanvasLayer
@onready var root: Control = $Root
@onready var deaths_label: Label = $Root/DeathsLabel
@onready var coins_label: Label = $Root/CoinsLabel
@onready var title_card: Control = $Root/TitleCard
@onready var title_line1: Label = $Root/TitleCard/Line1
@onready var title_line2: Label = $Root/TitleCard/Line2
@onready var title_line3: Label = $Root/TitleCard/Line3
@onready var toast: Label = $Root/Toast
var heading: Label
var room_number: int
var shown_tenths := -1
@onready var crumbs: Array[ColorRect] = [$Root/Crumb0, $Root/Crumb1, $Root/Crumb2]

var touch_controls: TouchControls
var deaths := 0
var elapsed := 0.0
var _title_tween: Tween
var _toast_tween: Tween


func _ready() -> void:
	root.theme = UiStyle.theme()
	title_card.modulate.a = 0.0
	toast.modulate.a = 0.0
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


## True when the on-screen gamepad should be shown: real touch hardware, any
## mobile build, or the `-- --touch` desktop test flag.
static func touch_enabled() -> bool:
	return DisplayServer.is_touchscreen_available() or OS.has_feature("mobile") or "--touch" in OS.get_cmdline_user_args()


func set_countdown(seconds: float) -> void:
	var tenths := ceili(maxf(0, seconds) * 10.0)
	if shown_tenths == tenths:
		return
	shown_tenths = tenths
	heading.text = "%02d    /    %02d.%d" % [room_number, tenths / 10, tenths % 10]
	heading.add_theme_color_override("font_color", TilePainter.RED_HOT if tenths <= 10 else TilePainter.RED)


func install_controls(level: Level) -> void:
	var touch := touch_enabled()
	room_number = level.level_number
	heading = UiStyle.make_label("", Locale.label_size(12), TilePainter.RED, true)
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
