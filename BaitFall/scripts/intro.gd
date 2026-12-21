extends Control
## Opening cinematic: the hero stands on a cream bridge, the tile under their feet
## cracks, the whole bridge collapses into a spike pit, and the BAITFALL logo drops in.
## Skips to the main menu on any key / click, or automatically after a few seconds.

const T_HERO_CRACK := 0.75
const T_HERO_FALL := 1.1
const NEIGHBOR_STEP := 0.24
const T_LOGO := 1.95
const LOGO_FALL_TIME := 0.6
const T_TAGLINE := 2.55
const T_AUTO_END := 5.2
const SKIP_ARM_TIME := 0.25

const BRIDGE_X0 := 96.0
const TILE_W := 32.0
const TILE_H := 72.0
const TILE_COUNT := 11
const FLOOR_TOP := 288.0
const HERO_TILE := 5
const HERO_CENTER_X := 272.0  # BRIDGE_X0 + HERO_TILE * TILE_W + TILE_W * 0.5
const LOGO_HOME := Vector2(65.0, 124.0)
const FALL_GRAVITY := 1400.0
const HERO_GRAVITY := 1500.0

@onready var stage: Control = $Stage
@onready var logo: TextureRect = $Logo
@onready var tagline: Label = $Tagline
@onready var skip_label: Label = $SkipLabel
@onready var fade_rect: ColorRect = $FadeRect

var _player_tex: Texture2D = preload("res://assets/sprites/levil_devil/player.png")
var _spikes_tex: Texture2D = preload("res://assets/sprites/original/spikes.png")

var _tiles: Array[Dictionary] = []
var _t := 0.0
var _finished := false
var _hero_fall_sfx := false
var _logo_dropped := false
var _tagline_started := false
var _music_started := false
var _logo_landed := false
var _logo_shake := 0.0


func _ready() -> void:
	stage.draw.connect(_draw_stage)
	fade_rect.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(0.05)
	tw.tween_property(fade_rect, "modulate:a", 0.0, 0.45)
	tw.tween_callback(func() -> void: fade_rect.visible = false)

	logo.visible = false
	logo.position = Vector2(LOGO_HOME.x, -110.0)
	tagline.visible_ratio = 0.0
	skip_label.modulate.a = 0.0
	AudioManager.stop_music(0.2)

	for i in TILE_COUNT:
		var dist := absi(i - HERO_TILE)
		var fall_time := T_HERO_FALL + (0.0 if i == HERO_TILE else float(dist) * NEIGHBOR_STEP + 0.1)
		_tiles.append({
			"i": i,
			"x": BRIDGE_X0 + float(i) * TILE_W,
			"fall_time": fall_time,
			"crack_time": fall_time - 0.34,
			"fall_t": -1.0,
		})


func _process(delta: float) -> void:
	if _finished:
		return
	_t += delta

	for tile in _tiles:
		if tile["fall_t"] >= 0.0:
			tile["fall_t"] += delta
		elif _t >= tile["fall_time"]:
			tile["fall_t"] = 0.0

	if not _hero_fall_sfx and _t >= T_HERO_FALL:
		_hero_fall_sfx = true
		AudioManager.play_sfx("intro_fall", 0.02)

	if not _logo_dropped and _t >= T_LOGO:
		_logo_dropped = true
		logo.visible = true
		logo.position = Vector2(LOGO_HOME.x, -110.0)
		var tw := create_tween()
		tw.tween_property(logo, "position:y", LOGO_HOME.y, LOGO_FALL_TIME).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)

	if _logo_dropped and not _logo_landed and _t >= T_LOGO + LOGO_FALL_TIME - 0.06:
		_logo_landed = true
		_logo_shake = 0.3
		AudioManager.play_sfx("intro_title", 0.0)

	if not _music_started and _t >= T_LOGO + LOGO_FALL_TIME:
		_music_started = true
		AudioManager.play_music("menu_theme", 1.2)

	if _logo_shake > 0.0:
		_logo_shake -= delta
		var k := clampf(_logo_shake / 0.3, 0.0, 1.0)
		logo.position = LOGO_HOME + Vector2(roundf(randf_range(-2.5, 2.5) * k), roundf(randf_range(-2.5, 2.5) * k))
	elif _logo_landed:
		logo.position = LOGO_HOME

	if not _tagline_started and _t >= T_TAGLINE:
		_tagline_started = true
		var tw := create_tween()
		tw.tween_property(tagline, "visible_ratio", 1.0, 0.8).from(0.0)

	if _t > 1.1:
		skip_label.modulate.a = 0.5 + 0.4 * sin(_t * 5.0)
	else:
		skip_label.modulate.a = 0.0

	stage.queue_redraw()

	if _t >= T_AUTO_END:
		_finish()


## True when the intro owns the scene tree (as opposed to running inside a
## test harness that instanced it as a child).
func _is_standalone() -> bool:
	var current := get_tree().current_scene
	return current == null or current == self or is_ancestor_of(current)


func _unhandled_input(event: InputEvent) -> void:
	if _finished or _t < SKIP_ARM_TIME or not _is_standalone():
		return
	var skip := false
	if event is InputEventKey and event.pressed and not event.echo:
		skip = true
	elif event is InputEventMouseButton and event.pressed:
		skip = true
	elif event is InputEventJoypadButton and event.pressed:
		skip = true
	if skip:
		get_viewport().set_input_as_handled()
		_finish()


func _finish() -> void:
	if _finished:
		return
	_finished = true
	# When the intro is instanced by a test harness it is not the current scene;
	# never hijack the tree from under the harness.
	if not _is_standalone():
		return
	AudioManager.play_sfx("ui_select", 0.0)
	GameManager.change_scene(GameManager.SCENE_MENU, 0.3)


# ------------------------------------------------------------------- drawing ----
func _draw_stage() -> void:
	# dark pit under the bridge
	stage.draw_rect(Rect2(0.0, FLOOR_TOP, 640.0, 72.0), TilePainter.ROOM_DARK, true)
	# waiting spikes at the bottom of the pit
	for i in 8:
		var sx := -12.0 + float(i) * 90.0
		var sh := float(_spikes_tex.get_height())
		stage.draw_texture_rect(_spikes_tex, Rect2(sx, 360.0 - sh, 90.0, sh), false)

	# bridge tiles
	for tile in _tiles:
		var i: int = tile["i"]
		var x: float = tile["x"]
		var fall_t: float = tile["fall_t"]
		if fall_t >= 0.0:
			var yoff := 0.5 * FALL_GRAVITY * fall_t * fall_t
			if yoff > 190.0:
				continue
			var rot := sin(fall_t * 7.0 + float(i)) * 0.22 * minf(fall_t * 3.0, 1.0)
			var drift := (float(i) - float(HERO_TILE)) * 14.0 * fall_t
			stage.draw_set_transform(Vector2(x + TILE_W * 0.5 + drift, FLOOR_TOP + yoff), rot, Vector2.ONE)
			TilePainter.draw_cream_block(stage, Rect2(-TILE_W * 0.5, 0.0, TILE_W, TILE_H))
			stage.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			var off_x := 0.0
			var crack_k := 0.0
			if _t >= tile["crack_time"]:
				var span: float = maxf(float(tile["fall_time"]) - float(tile["crack_time"]), 0.01)
				crack_k = clampf((_t - float(tile["crack_time"])) / span, 0.0, 1.0)
				off_x = roundf(sin(_t * 92.0 + float(i) * 1.3) * (0.8 + crack_k * 2.0))
			TilePainter.draw_cream_block(stage, Rect2(x + off_x, FLOOR_TOP, TILE_W, TILE_H))
			if crack_k > 0.0:
				var cx := x + off_x + TILE_W * 0.5
				stage.draw_line(Vector2(cx - 5.0, FLOOR_TOP + 2.0), Vector2(cx + 2.0, FLOOR_TOP + 12.0 + crack_k * 8.0), TilePainter.INK, 1.0)
				stage.draw_line(Vector2(cx + 2.0, FLOOR_TOP + 12.0 + crack_k * 8.0), Vector2(cx - 4.0, FLOOR_TOP + 28.0 + crack_k * 18.0), TilePainter.INK, 1.0)
				if crack_k > 0.45:
					stage.draw_line(Vector2(cx + 2.0, FLOOR_TOP + 12.0 + crack_k * 8.0), Vector2(cx + 10.0, FLOOR_TOP + 30.0 + crack_k * 16.0), TilePainter.INK, 1.0)

	_draw_hero()


func _draw_hero() -> void:
	var hero_off := 0.0
	if _t >= T_HERO_CRACK and _t < T_HERO_FALL:
		hero_off = roundf(sin(_t * 92.0) * 1.5)
	var feet := Vector2(HERO_CENTER_X + hero_off, FLOOR_TOP)
	var src := Rect2(0.0, 0.0, 40.0, 64.0)
	if _t >= T_HERO_FALL:
		var tf := _t - T_HERO_FALL
		feet.x = HERO_CENTER_X + tf * 28.0
		feet.y = FLOOR_TOP + 0.5 * HERO_GRAVITY * tf * tf
		if tf > 0.12:
			src = Rect2(160.0, 0.0, 40.0, 64.0)  # falling frame
	if feet.y - 64.0 > 360.0:
		return
	# tiny drop shadow while still standing on the bridge
	if _t < T_HERO_FALL:
		stage.draw_rect(Rect2(feet.x - 9.0, FLOOR_TOP + 2.0, 18.0, 2.0), Color(0.0, 0.0, 0.0, 0.25), true)
	# the pack silhouette is drawn facing left; mirror it so the hero looks the way he falls
	stage.draw_set_transform(Vector2(feet.x, feet.y), 0.0, Vector2(-1.0, 1.0))
	stage.draw_texture_rect_region(_player_tex, Rect2(-10.0, -32.0, 20.0, 32.0), src)
	stage.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
