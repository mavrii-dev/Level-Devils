extends Node
## Headless smoke/regression tests for BAITFALL's first room.
## Run with:
##   godot --headless --path game res://tests/test_runner.tscn
## Each group boots a fresh level so traps and deaths cannot leak between checks.

const LEVEL_SCENE := preload("res://scenes/level_01.tscn")

var level: Level
var checks := 0
var fails := 0


func _ready() -> void:
	print("== BAITFALL level 01 tests ==")
	# Tests assert on English labels; a player who last chose 中文 in Options still
	# has that saved in user://, so pin English for the run and restore it after.
	var saved_locale := Locale.code()
	Locale.set_locale("en", false)
	await _test_boot_and_movement()
	await _test_checkpoints_and_coins()
	await _test_pit_death_respawn()
	await _test_pop_spikes()
	await _test_crumble_platform()
	await _test_saw_patrol()
	await _test_trapdoor()
	await _test_drop_block()
	await _test_fake_door()
	await _test_spring_pad()
	await _test_exit_sequence()
	await _test_locale()
	print("== %d checks, %d failures ==" % [checks, fails])
	Locale.set_locale(saved_locale, false)
	get_tree().quit(1 if fails > 0 else 0)


# ---------------------------------------------------------------- helpers ----
func _check(name: String, ok: bool, detail := "") -> void:
	checks += 1
	if ok:
		print("  PASS  ", name)
	else:
		fails += 1
		print("  FAIL  ", name, ("" if detail.is_empty() else "  -> " + detail))


func _fresh() -> void:
	Input.action_release("move_left")
	Input.action_release("move_right")
	Input.action_release("jump")
	if level != null and is_instance_valid(level):
		level.queue_free()
		await get_tree().process_frame
		await get_tree().physics_frame
	level = LEVEL_SCENE.instantiate() as Level
	add_child(level)
	for i in 4:
		await get_tree().physics_frame


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout


# ------------------------------------------------------------------ tests ----
func _test_boot_and_movement() -> void:
	await _fresh()
	var p := level.player
	_check("level booted with player", p != null)
	await _frames(10)
	_check("player lands on the starting platform", p.is_on_floor(), str(p.global_position))
	_check("player starts alive", p.alive)

	var start_x := p.global_position.x
	Input.action_press("move_right")
	await _frames(30)
	Input.action_release("move_right")
	_check("right input moves the player", p.global_position.x > start_x + 60.0, "x=%.1f" % p.global_position.x)
	await _frames(20)

	var ground_y := p.global_position.y
	Input.action_press("jump")
	await _frames(2)
	Input.action_release("jump")
	_check("jump lifts the player", p.global_position.y < ground_y - 6.0 and p.velocity.y < 0.0, "y=%.1f vy=%.1f" % [p.global_position.y, p.velocity.y])
	await _frames(70)
	_check("player comes back down", p.is_on_floor(), "y=%.1f" % p.global_position.y)


func _test_checkpoints_and_coins() -> void:
	await _fresh()
	var p := level.player
	# CP2 stands at x=1216 on the main floor
	p.global_position = Vector2(1216, 288)
	await _frames(5)
	_check("checkpoint 2 becomes the respawn point", absf(level.respawn_point.x - 1216.0) < 1.0, str(level.respawn_point))

	level.coins_collected = 0
	p.global_position = Vector2(500, 225)
	await _frames(6)
	_check("crumb 1 can be collected", level.coins_collected == 1, "coins=%d" % level.coins_collected)
	_check("HUD counts crumbs", level.hud.coins_label.text.contains("1/3"), level.hud.coins_label.text)


func _test_pit_death_respawn() -> void:
	await _fresh()
	var p := level.player
	var deaths_before := level.deaths
	p.global_position = Vector2(900, 400)
	await _wait(1.2)
	_check("pit kills the player", level.deaths == deaths_before + 1, "deaths=%d" % level.deaths)
	_check("player revives", p.alive and level.state == Level.STATE_PLAYING)
	_check("respawn at the starting point", p.global_position.distance_to(level.spawn_point.position) < 4.0, str(p.global_position))


func _test_pop_spikes() -> void:
	await _fresh()
	var trap: PopSpikes = level.get_node("Traps/Trap1")
	var p := level.player
	p.global_position = Vector2(360, 288)
	await _frames(8)
	_check("hidden spikes arm when approached", trap._state == "arming", trap._state)
	await _wait(0.1)
	_check("spikes rise after telegraph", trap.is_up() or trap._state == "rising", trap._state)
	await _wait(0.6)
	_check("spikes kill a player standing on them", level.deaths >= 1, "deaths=%d" % level.deaths)
	await _wait(0.6)
	_check("spikes reset after death", trap._state == "hidden", trap._state)


func _test_crumble_platform() -> void:
	await _fresh()
	var platform: CrumblePlatform = level.get_node("Traps/CrumbleA")
	var p := level.player
	p.global_position = Vector2(830, 250)
	# The hero is 38 px above the slab and falls under 1500 px/s² gravity, so wait for
	# the sensor to fire instead of assuming a fixed wall-clock delay (slow machines
	# made the old 0.25 s wait flaky).
	var waited := 0.0
	while platform.get_state() == CrumblePlatform.State.SOLID and waited < 0.9:
		await get_tree().physics_frame
		waited += 1.0 / 60.0
	_check("crumble platform notices the player", platform.get_state() == CrumblePlatform.State.SHAKING, str(platform.get_state()))
	await _wait(0.8)
	_check("crumble platform falls away", platform.get_state() >= CrumblePlatform.State.FALLING, str(platform.get_state()))
	await _wait(0.9)
	_check("player drops through the crumbled bridge", level.deaths >= 1, "deaths=%d" % level.deaths)


func _test_saw_patrol() -> void:
	await _fresh()
	var saw: SawPatrol = level.get_node("Traps/Saw")
	var x0 := saw.position.x
	await _wait(0.6)
	_check("saw patrols along its track", absf(saw.position.x - x0) > 40.0, "x0=%.1f x=%.1f" % [x0, saw.position.x])
	_check("saw has a live hazard shape", saw.monitorable and saw.get_node("Shape").shape != null)


func _test_trapdoor() -> void:
	await _fresh()
	var door: Trapdoor = level.get_node("Traps/Trapdoor")
	var p := level.player
	p.global_position = Vector2(2560, 224)
	await _frames(6)
	_check("trapdoor arms when stepped on", door._state != Trapdoor.State.CLOSED, str(door._state))
	await _wait(0.5)
	_check("trapdoor opens", door.is_open(), str(door._state))
	await _wait(1.2)
	_check("trapdoor drops the player into the pit", level.deaths >= 1, "deaths=%d" % level.deaths)


func _test_drop_block() -> void:
	await _fresh()
	var block: DropBlock = level.get_node("Traps/DropBlock")
	var p := level.player
	p.global_position = Vector2(2970, 288)
	await _frames(6)
	_check("crusher starts shaking", block.get_state() == DropBlock.State.SHAKE, str(block.get_state()))
	await _wait(0.85)
	_check("crusher slams down", block.position.y > 200.0 and block.get_state() >= DropBlock.State.FALL, "y=%.1f" % block.position.y)
	await _wait(0.5)
	_check("crusher can kill the player", level.deaths >= 1, "deaths=%d" % level.deaths)


func _test_fake_door() -> void:
	await _fresh()
	var fake: FakeDoor = level.get_node("Traps/FakeDoor")
	var p := level.player
	p.global_position = Vector2(1300, 288)
	await _frames(6)
	_check("fake door reacts to the player", fake._state != FakeDoor.State.IDLE, str(fake._state))
	await _wait(0.8)
	_check("fake door sinks and taunts", fake.is_done(), str(fake._state))
	_check("fake door leaves the player alive", level.deaths == 0, "deaths=%d" % level.deaths)


func _test_spring_pad() -> void:
	await _fresh()
	var p := level.player
	Input.action_press("move_right")
	p.global_position = Vector2(2210, 288)
	var launched := false
	var landed_high := false
	for i in 100:
		await get_tree().physics_frame
		if not launched and p.velocity.y < -300.0:
			launched = true
		if launched and p.is_on_floor() and p.global_position.y < 260.0 and p.global_position.x > 2380.0:
			landed_high = true
			break
	Input.action_release("move_right")
	_check("spring pad launches a running player", launched, "vy=%.1f" % p.velocity.y)
	_check("spring carries the player onto the upper slab", landed_high, "pos=%s" % str(p.global_position))


func _test_exit_sequence() -> void:
	await _fresh()
	var door: ExitDoor = level.get_node("Traps/ExitDoor")
	var spikes: PopSpikes = level.get_node("Traps/TrapFinal")
	var p := level.player
	# Keep the final spike row quiet so the test can walk the door sequence in isolation.
	spikes.auto_trigger = false
	spikes.trigger.set_deferred("monitoring", false)
	# First approach must make the door flee once.
	p.global_position = Vector2(door.position.x - 150.0, 288)
	await _wait(0.8)
	_check("exit door flees on first approach", door.flee_remaining() == 0, "remaining=%d" % door.flee_remaining())
	_check("exit door moved to the right", door.position.x > 3440.0, "x=%.1f" % door.position.x)

	# Second approach completes the room.
	p.global_position = Vector2(door.position.x, 288)
	await _frames(4)
	_check("real exit triggers the completion state", level.state == Level.STATE_EXITING or level.state == Level.STATE_COMPLETE, level.state)
	await _wait(2.4)
	_check("room clear overlay appears", level.state == Level.STATE_COMPLETE and level.level_complete.visible, level.state)
	_check("completion overlay shows a rank", level.level_complete.rank_label.text.begins_with("RANK"), level.level_complete.rank_label.text)


func _test_locale() -> void:
	var before := Locale.code()
	Locale.set_locale("zh")
	_check("zh: PLAY translates", Locale.t("PLAY") == "开始", Locale.t("PLAY"))
	_check("zh: missing key falls back to source", Locale.t("__NOPE__") == "__NOPE__")
	_check("zh: native name is 中文", Locale.native_name() == "中文", Locale.native_name())
	_check("zh: format template fills args", Locale.fmt("ROOM %02d", [1]) == "房间 01", Locale.fmt("ROOM %02d", [1]))
	_check("zh: time string keeps its digits", Locale.fmt("TIME      %s", ["00:12.3"]).contains("00:12.3"))
	_check("zh: CJK detection", Locale.has_cjk("开始") and not Locale.has_cjk("PLAY"))

	# every Chinese value in the table must be real Chinese ...
	var bad: Array[String] = []
	for key in Locale.ZH.keys():
		if not Locale.has_cjk(String(Locale.ZH[key])):
			bad.append(key)
	_check("zh: every table value contains Chinese", bad.is_empty(), str(bad))

	# ... and every glyph it needs must ship in the subset font
	var cjk := load(Locale.CJK_FONT_PATH) as FontFile
	_check("zh: subset font loads", cjk != null)
	var missing := ""
	if cjk != null:
		for key in Locale.ZH.keys():
			for ch in String(Locale.ZH[key]):
				var c := ch.unicode_at(0)
				if c > 127 and not cjk.has_char(c) and not missing.contains(ch):
					missing += ch
	_check("zh: subset font covers every table glyph", missing.is_empty(), "missing: " + missing)
	_check("zh: Silkscreen falls back to the CJK face",
		cjk != null and (load(UiStyle.FONT_REGULAR_PATH) as FontFile).fallbacks.has(cjk)
		and (load(UiStyle.FONT_BOLD_PATH) as FontFile).fallbacks.has(cjk))

	# 8 px Chinese is unreadable, so the live UI bumps any Chinese control to 12 px
	var lbl := Label.new()
	lbl.text = "PLAY"
	lbl.add_theme_font_size_override("font_size", 8)
	add_child(lbl)
	await get_tree().process_frame
	await get_tree().process_frame
	_check("zh: 8px label showing Chinese bumped to 12px",
		lbl.get_theme_font_size("font_size") == Locale.CJK_MIN_SIZE, str(lbl.get_theme_font_size("font_size")))
	Locale.set_locale("en")
	await get_tree().process_frame
	await get_tree().process_frame
	_check("en: label returns to 8px", lbl.get_theme_font_size("font_size") == 8, str(lbl.get_theme_font_size("font_size")))
	_check("en: PLAY stays English", Locale.t("PLAY") == "PLAY", Locale.t("PLAY"))
	lbl.queue_free()
	Locale.set_locale(before)
