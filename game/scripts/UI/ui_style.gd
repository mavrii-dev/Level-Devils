class_name UiStyle
extends RefCounted
## Single source of truth for BAITFALL's UI look: fonts, button states, panels.
## The whole UI is paper-cut: gold panels, deep-red ink, no chrome.
## Pixel font: Silkscreen (SIL OFL 1.1). Sizes stay on the font's 8 px grid.

const FONT_REGULAR_PATH := "res://assets/fonts/Silkscreen-Regular.ttf"
const FONT_BOLD_PATH := "res://assets/fonts/Silkscreen-Bold.ttf"

static var _regular: Font
static var _bold: Font
static var _theme: Theme


static func regular() -> Font:
	if _regular == null:
		_regular = load(FONT_REGULAR_PATH)
	return _regular


static func bold() -> Font:
	if _bold == null:
		_bold = load(FONT_BOLD_PATH)
	return _bold


static func _flat(bg: Color, border: Color, border_w: int, side := "") -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	if border_w > 0:
		sb.border_color = border
		sb.border_width_left = border_w if side == "left" or side == "" else 0
		sb.border_width_right = border_w if side == "right" or side == "" else 0
		sb.border_width_top = border_w if side == "top" or side == "" else 0
		sb.border_width_bottom = border_w if side == "bottom" or side == "" else 0
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 5.0
	sb.content_margin_bottom = 5.0
	return sb


## Shared theme: apply to the root Control of every menu / panel.
static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	t.default_font = regular()
	t.default_font_size = 8
	t.set_color("font_color", "Label", TilePainter.RED)

	# ---- Button -------------------------------------------------------------
	t.set_stylebox("normal", "Button", _flat(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0))
	t.set_stylebox("hover", "Button", _flat(Color(TilePainter.RED.r, TilePainter.RED.g, TilePainter.RED.b, 0.10), TilePainter.RED, 2))
	t.set_stylebox("pressed", "Button", _flat(TilePainter.RED, TilePainter.RED, 0))
	t.set_stylebox("focus", "Button", _flat(Color(0, 0, 0, 0), TilePainter.RED, 2))
	t.set_stylebox("disabled", "Button", _flat(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0))
	t.set_color("font_color", "Button", TilePainter.RED)
	t.set_color("font_hover_color", "Button", TilePainter.RED_HOT)
	t.set_color("font_focus_color", "Button", TilePainter.RED)
	t.set_color("font_pressed_color", "Button", TilePainter.CREAM)
	t.set_color("font_hover_pressed_color", "Button", TilePainter.CREAM)
	t.set_color("font_disabled_color", "Button", Color(TilePainter.RED, 0.4))
	t.set_font("font", "Button", bold())
	t.set_font_size("font_size", "Button", 12)

	# ---- PanelContainer -------------------------------------------------------
	t.set_stylebox("panel", "PanelContainer", TilePainter.make_panel_style())
	_theme = t
	return _theme


## Wire up a list of menu buttons: hover only highlights, focus/click play UI
## sounds. Hover deliberately does NOT grab focus -- otherwise a mouse left
## resting over a tile would hijack the keyboard selection (and a stray Enter
## could quit the game).
static func wire_buttons(buttons: Array, hover_sound := true) -> void:
	for b in buttons:
		if not (b is BaseButton):
			continue
		var btn := b as BaseButton
		btn.focus_mode = Control.FOCUS_ALL
		btn.mouse_entered.connect(func() -> void:
			if not btn.disabled and hover_sound:
				AudioManager.play_sfx("ui_move", 0.0, -4.0)
		)
		btn.focus_entered.connect(func() -> void:
			if hover_sound:
				AudioManager.play_sfx("ui_move", 0.0, -6.0)
		)


## Create a styled label from code.
static func make_label(text: String, size: int, color: Color, use_bold := false, outline := 0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", bold() if use_bold else regular())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if outline > 0:
		l.add_theme_color_override("font_outline_color", TilePainter.RED_DEEP)
		l.add_theme_constant_override("outline_size", outline)
	return l
