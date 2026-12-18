extends Node
## Headless smoke/regression tests for BAITFALL's five rooms.
## Run with:
##   godot --headless --path game res://tests/test_runner.tscn
## Each group boots a fresh level so traps and deaths cannot leak between checks.

const LEVEL_SCENE := preload("res://scenes/level_01.tscn")
const LEVEL2_SCENE := preload("res://scenes/level_02.tscn")
const LEVEL3_SCENE := preload("res://scenes/level_03.tscn")
const LEVEL4_SCENE := preload("res://scenes/level_04.tscn")
const LEVEL5_SCENE := preload("res://scenes/level_05.tscn")
const MENU_SCENE := preload("res://scenes/main_menu.tscn")
const COMPLETE_SCENE := preload("res://scenes/UI/level_complete.tscn")

var level: Level
var checks := 0
var fails := 0


func _ready() -> void:
	print("== BAITFALL level tests ==")
	# Tests assert on English labels; a player who last chose 中文 in Options still
	# has that saved in user://, so pin English for the run and restore it after.
	# Best runs are snapshotted for the same reason: the tests must not overwrite them.
	var saved_locale := Locale.code()
	var saved_records: Dictionary = GameManager.records.duplicate(true)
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
	await _test_level_02_boot()
	await _test_fake_checkpoint()
	await _test_level_02_hazards()
	await _test_level_02_spring()
	await _test_new_rooms_boot()
	await _test_pendulum()
	await _test_conveyor()
	await _test_blink_platform()
	await _test_new_trap_mechanics()
	await _test_new_trap_placement()
	await _test_hud_death_counter()
	await _test_spike_wall()
	await _test_progression()
	await _test_rooms_panel()
	await _test_locale()
	print("== %d checks, %d failures ==" % [checks, fails])
	Locale.set_locale(saved_locale, false)
	GameManager.records = saved_records
	GameManager.save_settings()
	get_tree().quit(1 if fails > 0 else 0)


# ---------------------------------------------------------------- helpers ----
func _check(name: String, ok: bool, detail := "") -> void:
	checks += 1
	if ok:
		print("  PASS  ", name)
	else:
		fails += 1
		print("  FAIL  ", name, ("" if detail.is_empty() else "  -> " + detail))


func _fresh(scene: PackedScene = LEVEL_SCENE) -> void:
	Input.action_release("move_left")
	Input.action_release("move_right")
	Input.action_release("jump")
	if level != null and is_instance_valid(level):
		level.queue_free()
		await get_tree().process_frame
		await get_tree().physics_frame
	level = scene.instantiate() as Level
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


func _test_level_02_boot() -> void:
	await _fresh(LEVEL2_SCENE)
	var p := level.player
	_check("L2: boots as room 02", level.level_number == 2 and level.level_title == "Second Thoughts", "%d %s" % [level.level_number, level.level_title])
	_check("L2: room rectangle is the wider second room", level.bounds.size == Vector2(4640, 360), str(level.bounds.size))
	_check("L2: three crumbs are tracked", level.total_coins == 3, str(level.total_coins))
	var cps := get_tree().get_nodes_in_group("checkpoints").size()
	_check("L2: six real checkpoints", cps == 6, str(cps))
	var fake: FakeCheckpoint = level.get_node("Traps/FakeCheckpoint1")
	_check("L2: fake lantern is a trap, not a checkpoint", fake.is_in_group("traps") and not fake.is_in_group("checkpoints"))
	await _frames(10)
	_check("L2: player lands at the start", p.is_on_floor() and p.alive, str(p.global_position))


func _test_fake_checkpoint() -> void:
	await _fresh(LEVEL2_SCENE)
	var fake: FakeCheckpoint = level.get_node("Traps/FakeCheckpoint1")
	var fangs: PopSpikes = fake.get_node("Fangs")
	var p := level.player
	_check("fake lantern starts disguised", not fake.is_revealed() and fangs._state == "hidden", fangs._state)
	_check("fake lantern fangs share the pop-spike telegraph", fangs.spike_count == 2 and is_equal_approx(fangs.arming_delay, FakeCheckpoint.WARN_TIME))
	p.global_position = Vector2(600, 288)
	await _frames(4)
	_check("fake lantern arms when approached", fangs._state == "arming" and not fake.is_revealed(), fangs._state)
	var waited := 0.0
	while not fake.is_revealed() and waited < 0.8:
		await get_tree().physics_frame
		waited += 1.0 / 60.0
	_check("fake lantern reveals its fangs", fake.is_revealed(), "%s %.2fs" % [fangs._state, waited])
	waited = 0.0
	while level.deaths < 1 and waited < 0.9:
		await get_tree().physics_frame
		waited += 1.0 / 60.0
	_check("fake lantern kills instead of saving", level.deaths == 1, "deaths=%d" % level.deaths)
	waited = 0.0
	while (not p.alive or level.state != Level.STATE_PLAYING) and waited < 1.2:
		await get_tree().physics_frame
		waited += 1.0 / 60.0
	_check("fake lantern never becomes the respawn point", level.respawn_point.distance_to(level.spawn_point.position) < 1.0 and p.global_position.distance_to(level.spawn_point.position) < 4.0, str(level.respawn_point))
	_check("fake lantern resets with its fangs", not fake.is_revealed() and fangs._state == "hidden", fangs._state)


func _test_level_02_hazards() -> void:
	await _fresh(LEVEL2_SCENE)
	var p := level.player
	var trapdoor: Trapdoor = level.get_node("Traps/Trapdoor")
	p.global_position = Vector2(1668, 288)
	await _frames(6)
	_check("L2: trapdoor arms in the floor", trapdoor._state != Trapdoor.State.CLOSED, str(trapdoor._state))
	var waited := 0.0
	while level.deaths < 1 and waited < 1.8:
		await get_tree().physics_frame
		waited += 1.0 / 60.0
	_check("L2: trapdoor drops the player into the pit", level.deaths >= 1, "deaths=%d" % level.deaths)


func _test_level_02_spring() -> void:
	await _fresh(LEVEL2_SCENE)
	var p := level.player
	Input.action_press("move_right")
	p.global_position = Vector2(1990, 288)
	var launched := false
	var landed_high := false
	for i in 120:
		await get_tree().physics_frame
		if not launched and p.velocity.y < -300.0:
			launched = true
		if launched and p.is_on_floor() and p.global_position.y < 235.0 and p.global_position.x > 2110.0:
			landed_high = true
			break
	Input.action_release("move_right")
	_check("L2: spring launches a running player", launched, "vy=%.1f" % p.velocity.y)
	_check("L2: spring carries the player onto upper slab 1", landed_high, "pos=%s" % str(p.global_position))


func _count_kind(root: Node, cls: Variant) -> int:
	var n := 0
	for node in root.get_children():
		if is_instance_of(node, cls):
			n += 1
	return n


func _test_new_rooms_boot() -> void:
	await _fresh(LEVEL3_SCENE)
	_check("L3: boots as room 03", level.level_number == 3 and level.level_title == "Bad Habits", "%d %s" % [level.level_number, level.level_title])
	_check("L3: bounds are wider than room 02", level.bounds.size == Vector2(5840, 360), str(level.bounds.size))
	_check("L3: three crumbs are tracked", level.total_coins == 3, str(level.total_coins))
	_check("L3: six real checkpoints", get_tree().get_nodes_in_group("checkpoints").size() == 6, str(get_tree().get_nodes_in_group("checkpoints").size()))
	_check("L3: pendulum and conveyor are present", level.get_node_or_null("Traps/Pendulum1") is PendulumBlade and level.get_node_or_null("Traps/Conveyor1") is ConveyorBelt)
	_check("L3: backdrop carries the clock motif", (level.get_node("Background/Backdrop") as Backdrop).motif == "clock", (level.get_node("Background/Backdrop") as Backdrop).motif)
	_check("L3: exit door exists", level.get_node_or_null("Traps/ExitDoor") is ExitDoor)

	await _fresh(LEVEL4_SCENE)
	_check("L4: boots as room 04", level.level_number == 4 and level.level_title == "The House Always Wins", "%d %s" % [level.level_number, level.level_title])
	_check("L4: bounds are wider than room 03", level.bounds.size == Vector2(7040, 360), str(level.bounds.size))
	_check("L4: four crumbs are tracked", level.total_coins == 4, str(level.total_coins))
	_check("L4: eight real checkpoints", get_tree().get_nodes_in_group("checkpoints").size() == 8, str(get_tree().get_nodes_in_group("checkpoints").size()))
	_check("L4: three blink cards build the bridge", get_tree().get_nodes_in_group("blink_platforms").size() == 3, str(get_tree().get_nodes_in_group("blink_platforms").size()))
	_check("L4: pendulum, conveyor and four mimics are present", level.get_node_or_null("Traps/Pendulum1") is PendulumBlade and level.get_node_or_null("Traps/Conveyor1") is ConveyorBelt and _count_kind(level.get_node("Traps"), FakeCheckpoint) == 4, str(_count_kind(level.get_node("Traps"), FakeCheckpoint)))
	_check("L4: backdrop carries the cards motif", (level.get_node("Background/Backdrop") as Backdrop).motif == "cards", (level.get_node("Background/Backdrop") as Backdrop).motif)
	_check("L4: exit door exists", level.get_node_or_null("Traps/ExitDoor") is ExitDoor)

	await _fresh(LEVEL5_SCENE)
	_check("L5: boots as room 05", level.level_number == 5 and level.level_title == "No Way Out", "%d %s" % [level.level_number, level.level_title])
	_check("L5: bounds are wider than room 04", level.bounds.size == Vector2(8240, 360), str(level.bounds.size))
	_check("L5: five crumbs are tracked", level.total_coins == 5, str(level.total_coins))
	_check("L5: ten real checkpoints", get_tree().get_nodes_in_group("checkpoints").size() == 10, str(get_tree().get_nodes_in_group("checkpoints").size()))
	_check("L5: spike wall and five trapdoors are present", level.get_node_or_null("Traps/SpikeWall1") is SpikeWall and _count_kind(level.get_node("Traps"), Trapdoor) == 5, str(_count_kind(level.get_node("Traps"), Trapdoor)))
	_check("L5: pendulum guards the final stretch", level.get_node_or_null("Traps/Pendulum1") is PendulumBlade)
	_check("L5: backdrop carries the bars motif", (level.get_node("Background/Backdrop") as Backdrop).motif == "bars", (level.get_node("Background/Backdrop") as Backdrop).motif)
	_check("L5: exit door exists", level.get_node_or_null("Traps/ExitDoor") is ExitDoor)


func _test_pendulum() -> void:
	await _fresh(LEVEL3_SCENE)
	var pen: PendulumBlade = level.get_node("Traps/Pendulum1")
	var hazard: Area2D = pen.get_node("Arm/Hazard")
	_check("pendulum bob is a real hazard area", hazard.is_in_group("hazard") and hazard.collision_layer == 4 and hazard.monitorable and hazard.get_node("Shape").shape is CircleShape2D)
	var x0 := pen.bob_world().x
	var waited := 0.0
	while waited < 1.0 and absf(pen.bob_world().x - x0) < 30.0:
		await get_tree().physics_frame
		waited += 1.0 / 60.0
	_check("pendulum swings its saw bob", absf(pen.bob_world().x - x0) >= 30.0, "dx=%.1f" % (pen.bob_world().x - x0))
	level.player.global_position = Vector2(pen.global_position.x, 288)
	waited = 0.0
	while level.deaths < 1 and waited < 2.6:
		await get_tree().physics_frame
		waited += 1.0 / 60.0
	_check("pendulum blade kills an idle player under the pivot", level.deaths == 1, "deaths=%d" % level.deaths)
	waited = 0.0
	while level.state != Level.STATE_PLAYING and waited < 1.6:
		await get_tree().physics_frame
		waited += 1.0 / 60.0
	_check("pendulum resets its swing on respawn", pen._t < 0.35 and level.state == Level.STATE_PLAYING, "t=%.2f" % pen._t)


func _test_conveyor() -> void:
	await _fresh(LEVEL3_SCENE)
	var belt: ConveyorBelt = level.get_node("Traps/Conveyor1")
	var p := level.player
	_check("conveyor exposes a player sensor", belt.get_node_or_null("Sensor") is Area2D and belt.get_node("Sensor").collision_layer == 8)
	p.global_position = Vector2(2724, 288)
	await _frames(2)
	var x0 := p.global_position.x
	await _frames(60)
	_check("conveyor drags a standing player backwards", p.is_on_floor() and p.global_position.x < x0 - 40.0, "x0=%.0f x=%.0f" % [x0, p.global_position.x])


func _test_blink_platform() -> void:
	await _fresh(LEVEL4_SCENE)
	var blink: BlinkPlatform = level.get_node("Traps/BlinkD")
	_check("blink card starts solid with time to cross", blink.is_solid() and blink.time_until_off() > 2.0, "t=%.2f" % blink.time_until_off())
	_check("blink card is a real static body on the world layer", blink is StaticBody2D and blink.collision_layer == 1 and blink.get_node("Shape").shape is RectangleShape2D)
	await _wait(2.72)
	_check("blink card flips out after its on-time", not blink.is_solid() and blink.modulate.a < 0.05, "solid=%s" % str(blink.is_solid()))
	await _wait(0.95)
	_check("blink card pops back in after its off-time", blink.is_solid() and blink.time_until_off() > 2.0, "t=%.2f" % blink.time_until_off())
	# standing on a card when it flips drops the player to their death
	await _fresh(LEVEL4_SCENE)
	blink = level.get_node("Traps/BlinkD")
	level.player.global_position = Vector2(blink.global_position.x + 64.0, 288)
	await _wait(2.78)
	var waited := 0.0
	while level.deaths < 1 and waited < 1.4:
		await get_tree().physics_frame
		waited += 1.0 / 60.0
	_check("card flipping under the player drops them into the pit", level.deaths >= 1, "deaths=%d" % level.deaths)
	waited = 0.0
	while level.state != Level.STATE_PLAYING and waited < 1.8:
		await get_tree().physics_frame
		waited += 1.0 / 60.0
	_check("blink card resets to solid after a death", blink.is_solid() and level.state == Level.STATE_PLAYING, "solid=%s" % str(blink.is_solid()))


func _test_new_trap_mechanics() -> void:
	# Delayed landing spikes: walking through must not arm them, landing must.
	await _fresh()
	var land_spikes: PopSpikes = level.get_node("Traps/TrapLand1")
	var p := level.player
	land_spikes.auto_trigger = true
	p.global_position = Vector2(1160, 288)
	await _frames(30)
	_check("delayed spikes ignore a player walking through the zone", land_spikes._state == "hidden", land_spikes._state)
	Input.action_press("jump")
	await _frames(4)
	Input.action_release("jump")
	await _frames(8)
	p.velocity = Vector2.ZERO
	p.global_position = Vector2(1220, 140)
	Input.action_press("move_right")
	var waited := 0.0
	while waited < 0.9 and land_spikes._state == "hidden":
		await get_tree().physics_frame
		waited += 1.0 / 60.0
	Input.action_release("move_right")
	_check("delayed spikes arm after the player lands in their zone", land_spikes._state != "hidden", land_spikes._state)

	# Reactive platform warns, vanishes, then restores itself.
	await _fresh()
	var reactive: ReactivePlatform = level.get_node("Traps/Reactive1")
	p = level.player
	_check("reactive platform starts solid on the world-adjacent layer", reactive.get_node("Shape").shape is RectangleShape2D and reactive.collision_layer == 16)
	p.global_position = Vector2(2195, 288)
	await _frames(4)
	_check("reactive platform warns when the player gets close", reactive.get_state() == ReactivePlatform.State.WARN, str(reactive.get_state()))
	await _wait(0.45)
	_check("reactive platform vanishes after its warning", reactive.get_state() == ReactivePlatform.State.GONE and not reactive.visible, str(reactive.get_state()))
	await _wait(1.9)
	_check("reactive platform restores and stays put", reactive.get_state() == ReactivePlatform.State.IDLE and reactive.visible and not reactive.get_node("Shape").disabled, str(reactive.get_state()))

	# Mirage platform is only art: no collision body at all.
	await _fresh()
	var mirage: MiragePlatform = level.get_node("Traps/Mirage1")
	_check("mirage platform has no collision body", mirage is Node2D and mirage.get_node_or_null("Shape") == null and mirage.is_in_group("traps"))
	_check("mirage platform keeps its fake slab art", mirage.size == Vector2(64, 24))

	# Teleport trap relocates the player without killing them.
	p = level.player
	var tel: TeleportTrap = level.get_node("Traps/Teleport1")
	p.global_position = Vector2(tel.global_position.x + 12.0, 288)
	await _frames(10)
	_check("teleport trap lands the player on the target slab alive", p.alive and absf(p.global_position.x - 2440.0) < 10.0 and p.global_position.y < 240.0, "pos=%s" % str(p.global_position))

	# Invisible wall blocks and briefly reveals itself on contact.
	await _fresh()
	var wall: InvisibleWall = level.get_node("Traps/Invisible1")
	p = level.player
	_check("invisible wall is a solid world-layer blocker", wall.is_in_group("traps") and wall.collision_layer == 1 and wall._reveal <= 0.0)
	Input.action_press("move_right")
	p.global_position = Vector2(1400, 288)
	await _frames(40)
	Input.action_release("move_right")
	_check("invisible wall stops a running player and flashes its silhouette", p.global_position.x < wall.global_position.x + 4.0 and wall._reveal > 0.0, "x=%.1f reveal=%.2f" % [p.global_position.x, wall._reveal])

	# Control zone reverses horizontal input while inside, then restores it.
	await _fresh(LEVEL3_SCENE)
	var control: ControlZone = level.get_node("Traps/Control1")
	p = level.player
	p.global_position = Vector2(3235, 288)
	await _frames(4)
	_check("control zone inverts horizontal input inside it", control.is_player_inside() and p.invert_controls)
	p.global_position = Vector2(3140, 288)
	await _frames(4)
	_check("leaving the control zone restores controls", not control.is_player_inside() and not p.invert_controls)

	# Gravity zone flips gravity while inside and restores it on exit.
	await _fresh(LEVEL2_SCENE)
	var grav: GravityZone = level.get_node("Traps/GravityZone1")
	p = level.player
	p.global_position = Vector2(2900, 288)
	await _frames(6)
	_check("gravity zone flips the player upward", grav.is_player_inside() and is_equal_approx(p.gravity_dir, -1.0) and p.up_direction == Vector2(0, 1), "dir=%.0f" % p.gravity_dir)
	await _frames(35)
	_check("flipped gravity lifts the player toward the ceiling", p.global_position.y < 280.0, "y=%.1f" % p.global_position.y)
	p.global_position = Vector2(2790, 288)
	await _frames(4)
	_check("leaving the gravity zone restores normal gravity", not grav.is_player_inside() and is_equal_approx(p.gravity_dir, 1.0) and p.up_direction == Vector2.UP, "dir=%.0f" % p.gravity_dir)

	# Action checkpoint needs a jump to light, then acts like a real checkpoint.
	await _fresh(LEVEL2_SCENE)
	var extra: ActionCheckpoint = level.get_node("Traps/ActionCP1")
	p = level.player
	_check("action checkpoint is a bonus checkpoint, not a basic checkpoint", extra.is_in_group("bonus_checkpoints") and not extra.is_in_group("checkpoints") and not extra.is_activated())
	p.global_position = Vector2(2580, 224)
	await _frames(8)
	_check("action checkpoint shows its JUMP prompt while the player stands in it", extra.is_waiting() and not extra.is_activated())
	Input.action_press("jump")
	await _frames(8)
	Input.action_release("jump")
	_check("jumping inside the action checkpoint lights it and saves there", extra.is_activated() and absf(level.respawn_point.x - 2580.0) < 2.0, "respawn=%s" % str(level.respawn_point))

	# Fake exit sinks like the fake door, then its fangs shoot out.
	await _fresh(LEVEL5_SCENE)
	var fake_exit: FakeExitTrap = level.get_node("Traps/FakeExit1")
	var fangs: PopSpikes = fake_exit.get_node("Fangs")
	p = level.player
	_check("fake exit hides its fang row and stays auto-trigger free", fangs._state == "hidden" and fangs.auto_trigger == false)
	p.global_position = Vector2(200, 288)
	await _frames(6)
	_check("approaching the fake exit starts its sinking taunt", fake_exit._state == FakeDoor.State.TAUNT or fake_exit._state == FakeDoor.State.SINK or fake_exit._state == FakeDoor.State.DONE, str(fake_exit._state))
	await _wait(0.85)
	_check("fake exit fires its fangs after sinking", fangs._state != "hidden", fangs._state)
	p.global_position = Vector2(300, 420)
	await _frames(3)
	var waited2 := 0.0
	while level.state != Level.STATE_PLAYING and waited2 < 1.6:
		await get_tree().physics_frame
		waited2 += 1.0 / 60.0
	await _frames(3)
	_check("fake exit resets with its fangs after a death", not fake_exit.is_done() and fangs._state == "hidden", "%s %s" % [str(fake_exit._state), fangs._state])

	# Moving platform travels, resets, and carries a standing player.
	await _fresh()
	var mover: MovingPlatform = level.get_node("Traps/MovePit1")
	p = level.player
	var start_x := mover.position.x
	await _wait(0.9)
	_check("moving platform travels along its track", mover.position.x > start_x + 10.0, "x=%.1f" % mover.position.x)
	p.global_position = Vector2(mover.position.x + 50.0, 352)
	await _frames(6)
	var rider_x := p.global_position.x
	await _frames(25)
	_check("moving platform carries a standing passenger", p.alive and p.global_position.x > rider_x + 3.0, "x0=%.1f x=%.1f" % [rider_x, p.global_position.x])
	p.global_position = Vector2(100, 420)
	await _frames(3)
	waited = 0.0
	while level.state != Level.STATE_PLAYING and waited < 1.6:
		await get_tree().physics_frame
		waited += 1.0 / 60.0
	await _frames(2)
	_check("moving platform resets to its start after a death", absf(mover.position.x - start_x) < 1.0 and mover.progress() == 0.0, "x=%.1f" % mover.position.x)


func _test_new_trap_placement() -> void:
	# Every room now carries a distinct mix of the new systems, ramping up in density.
	await _fresh()
	_check("L1: introduced mirage, reactive, teleport, invisible and delayed spikes",
		level.get_node_or_null("Traps/Mirage1") is MiragePlatform and
		level.get_node_or_null("Traps/Reactive1") is ReactivePlatform and
		level.get_node_or_null("Traps/Teleport1") is TeleportTrap and
		level.get_node_or_null("Traps/Invisible1") is InvisibleWall and
		level.get_node_or_null("Traps/TrapLand1") is PopSpikes and
		(level.get_node("Traps/TrapLand1") as PopSpikes).trigger_mode == PopSpikes.TriggerMode.LAND)
	await _fresh(LEVEL2_SCENE)
	_check("L2: adds gravity flip, fake exit and action checkpoint",
		level.get_node_or_null("Traps/GravityZone1") is GravityZone and
		level.get_node_or_null("Traps/FakeExit1") is FakeExitTrap and
		level.get_node_or_null("Traps/ActionCP1") is ActionCheckpoint and
		level.get_node_or_null("Traps/MovePit1") is MovingPlatform)
	await _fresh(LEVEL3_SCENE)
	_check("L3: adds reversed controls, moving rescue and teleport",
		level.get_node_or_null("Traps/Control1") is ControlZone and
		level.get_node_or_null("Traps/MoveRescue1") is MovingPlatform and
		level.get_node_or_null("Traps/Teleport1") is TeleportTrap and
		level.get_node_or_null("Traps/FakeExit1") is FakeExitTrap)
	await _fresh(LEVEL4_SCENE)
	_check("L4: layers reactive bridge, control zone and gravity under the ceiling",
		level.get_node_or_null("Traps/Reactive1") is ReactivePlatform and
		level.get_node_or_null("Traps/Control1") is ControlZone and
		level.get_node_or_null("Traps/GravityZone1") is GravityZone and
		level.get_node_or_null("Traps/MoveRescue1") is MovingPlatform and
		(level.get_node("Ground/G7") as GroundBlock).size == Vector2(604, 72))
	await _fresh(LEVEL5_SCENE)
	var l5_traps := level.get_node("Traps")
	_check("L5: stacks every new system for the finale",
		l5_traps.get_node_or_null("FakeExit1") is FakeExitTrap and
		l5_traps.get_node_or_null("GravityZone1") is GravityZone and
		l5_traps.get_node_or_null("Control1") is ControlZone and
		l5_traps.get_node_or_null("Teleport1") is TeleportTrap and
		l5_traps.get_node_or_null("MoveBridge1") is MovingPlatform and
		l5_traps.get_node_or_null("Reactive1") is ReactivePlatform and
		l5_traps.get_node_or_null("Reactive2") is ReactivePlatform and
		l5_traps.get_node_or_null("Invisible1") is InvisibleWall and
		l5_traps.get_node_or_null("ActionCP1") is ActionCheckpoint and
		l5_traps.get_node_or_null("Mirage1") is MiragePlatform)


func _test_hud_death_counter() -> void:
	await _fresh()
	var hud: HUD = level.hud
	_check("HUD shows the visible death counter from the start", hud.deaths_label.visible and hud.deaths_label.text.contains("0"), hud.deaths_label.text)
	level.player.global_position = Vector2(120, 420)
	var waited := 0.0
	while level.state != Level.STATE_PLAYING and waited < 1.6:
		await get_tree().physics_frame
		waited += 1.0 / 60.0
	await _frames(2)
	_check("HUD death counter ticks up after a death", hud.deaths_label.text.contains("1"), hud.deaths_label.text)


func _test_spike_wall() -> void:
	await _fresh(LEVEL5_SCENE)
	var wall: SpikeWall = level.get_node("Traps/SpikeWall1")
	var hazard: Area2D = wall.get_node("Hazard")
	await _frames(2)
	_check("spike wall waits dormant and hidden", wall.is_dormant() and not wall.visible and wall.get_node("Hazard/Shape").disabled)
	_check("spike wall hazard is a real layer-4 area", hazard.is_in_group("hazard") and hazard.collision_layer == 4)
	level.player.global_position = Vector2(4840, 288)
	await _frames(4)
	_check("crossing the trigger wakes the spike wall", wall.is_chasing() and wall.visible and not wall.get_node("Hazard/Shape").disabled, "chasing=%s vis=%s" % [str(wall.is_chasing()), str(wall.visible)])
	var x0 := wall.position.x
	await _wait(0.4)
	_check("spike wall sweeps along the floor", wall.position.x > x0 + 35.0, "dx=%.1f" % (wall.position.x - x0))
	level.player.global_position = Vector2(wall.position.x + 70.0, 288)
	var waited := 0.0
	while level.deaths < 1 and waited < 1.4:
		await get_tree().physics_frame
		waited += 1.0 / 60.0
	_check("spike wall catches a stationary player", level.deaths >= 1, "deaths=%d" % level.deaths)
	waited = 0.0
	while level.state != Level.STATE_PLAYING and waited < 1.8:
		await get_tree().physics_frame
		waited += 1.0 / 60.0
	_check("spike wall retreats to dormant on respawn", wall.is_dormant() and not wall.visible and absf(wall.position.x - 4720.0) < 1.0 and level.state == Level.STATE_PLAYING, "x=%.0f" % wall.position.x)


func _test_progression() -> void:
	_check("five rooms are registered", GameManager.level_count() == 5, str(GameManager.level_count()))
	var mapped := true
	for n in range(1, 6):
		mapped = mapped and GameManager.level_scene(n).ends_with("level_%02d.tscn" % n)
	_check("rooms map to their scenes", mapped)
	var next_ok := true
	for n in range(1, 5):
		next_ok = next_ok and GameManager.has_next_level(n)
	next_ok = next_ok and not GameManager.has_next_level(5) and not GameManager.has_next_level(6)
	_check("rooms 01-04 have a next room, room 05 is the last", next_ok)
	_check("room titles are set", GameManager.level_title(1) == "House Rules" and GameManager.level_title(2) == "Second Thoughts" and GameManager.level_title(3) == "Bad Habits" and GameManager.level_title(4) == "The House Always Wins" and GameManager.level_title(5) == "No Way Out")

	# Widths come from the actual room scenes and must grow with every clear.
	var scenes: Array[PackedScene] = [LEVEL_SCENE, LEVEL2_SCENE, LEVEL3_SCENE, LEVEL4_SCENE, LEVEL5_SCENE]
	var widths: Array[float] = []
	var numbers: Array[int] = []
	for scn in scenes:
		var probe := scn.instantiate() as Level
		widths.append(probe.bounds.size.x)
		numbers.append(probe.level_number)
		probe.free()
	var ramp_ok := numbers == [1, 2, 3, 4, 5]
	for i in range(1, widths.size()):
		ramp_ok = ramp_ok and widths[i] > widths[i - 1]
	_check("each room is longer than the last", ramp_ok, str(widths))

	# Per-room records, exercised in memory so the real saved bests stay untouched.
	var saved: Dictionary = GameManager.records.duplicate(true)
	GameManager.records = {}
	_check("room 01 first clear is a new best", GameManager.submit_result(1, 5, 30.0))
	_check("room 02 first clear is a new best", GameManager.submit_result(2, 9, 40.0))
	_check("room 03 first clear is a new best", GameManager.submit_result(3, 12, 60.0))
	_check("room 04 first clear is a new best", GameManager.submit_result(4, 15, 80.0))
	_check("room 05 first clear is a new best", GameManager.submit_result(5, 20, 100.0))
	_check("a slower run does not beat the room record", not GameManager.submit_result(2, 9, 45.0))
	_check("fewer deaths beats the room record", GameManager.submit_result(2, 4, 50.0))
	_check("records are stored per room", GameManager.best_deaths_for(1) == 5 and GameManager.best_deaths_for(2) == 4 and GameManager.best_deaths_for(5) == 20, "%d %d %d" % [GameManager.best_deaths_for(1), GameManager.best_deaths_for(2), GameManager.best_deaths_for(5)])
	_check("rooms cleared counts all five rooms", GameManager.rooms_cleared() == 5 and is_equal_approx(GameManager.best_time_for(2), 50.0))

	# Config records: current per-room keys and migration of the old single-room save.
	var legacy := ConfigFile.new()
	legacy.set_value("records", "best_deaths", 7)
	legacy.set_value("records", "best_time", 42.5)
	var migrated := GameManager._read_records(legacy)
	_check("old single-room records migrate to room 01", int(migrated.get(1, {}).get("deaths", -1)) == 7 and is_equal_approx(float(migrated.get(1, {}).get("time", 0.0)), 42.5) and not migrated.has(2))
	var current := ConfigFile.new()
	current.set_value("records", "level_1_deaths", 3)
	current.set_value("records", "level_1_time", 20.0)
	current.set_value("records", "level_2_deaths", 4)
	current.set_value("records", "level_2_time", 30.0)
	current.set_value("records", "level_5_deaths", 8)
	current.set_value("records", "level_5_time", 75.0)
	var loaded := GameManager._read_records(current)
	_check("per-room records load from config", int(loaded.get(1, {}).get("deaths", -1)) == 3 and int(loaded.get(2, {}).get("deaths", -1)) == 4 and int(loaded.get(5, {}).get("deaths", -1)) == 8 and is_equal_approx(float(loaded.get(2, {}).get("time", 0.0)), 30.0))

	# Level 01 results offer NEXT ROOM; the final room keeps the closing line.
	var complete: LevelComplete = COMPLETE_SCENE.instantiate()
	add_child(complete)
	await _frames(2)
	complete.present({"deaths": 0, "time": 12.0, "coins": 3, "total_coins": 3, "new_best": true, "has_next": true})
	await _frames(4)
	_check("non-final room results offer NEXT ROOM", complete.next_button.visible and complete.sub_label.text == "ANOTHER ROOM IS WAITING. IT HEARD YOU.", complete.sub_label.text)
	complete.queue_free()
	await _frames(2)
	complete = COMPLETE_SCENE.instantiate()
	add_child(complete)
	await _frames(2)
	complete.present({"deaths": 2, "time": 20.0, "coins": 3, "total_coins": 3, "new_best": false, "has_next": false})
	await _frames(4)
	_check("final room results hide NEXT ROOM", not complete.next_button.visible and complete.sub_label.text == "THE HOUSE LETS YOU GO. FOR NOW.", complete.sub_label.text)
	complete.queue_free()
	await _frames(2)
	GameManager.records = saved


func _test_rooms_panel() -> void:
	var saved: Dictionary = GameManager.records.duplicate(true)
	GameManager.records = {
		1: {"deaths": 5, "time": 30.0},
		2: {"deaths": 4, "time": 50.0},
		3: {"deaths": 9, "time": 70.0},
		5: {"deaths": 13, "time": 95.0},
	}
	var menu: Control = MENU_SCENE.instantiate()
	add_child(menu)
	await _frames(3)
	_check("main menu has a rooms tile", menu.get_node_or_null("Menu/RoomsTile") != null)
	_check("main menu record line summarises cleared rooms", (menu.get_node("RecordLabel") as Label).text == "ROOMS CLEARED  //  4 / 5", (menu.get_node("RecordLabel") as Label).text)
	var rooms_panel: RoomsPanel = menu.get_node("RoomsPanel")
	(menu.get_node("Menu/RoomsTile") as Button).pressed.emit()
	await _frames(4)
	_check("rooms tile opens the rooms panel", rooms_panel.is_open() and rooms_panel.room_count() == 5, str(rooms_panel.room_count()))
	_check("rooms panel lists all five room titles", _tree_has_label(rooms_panel, "ROOM 01  //  House Rules") and _tree_has_label(rooms_panel, "ROOM 02  //  Second Thoughts") and _tree_has_label(rooms_panel, "ROOM 03  //  Bad Habits") and _tree_has_label(rooms_panel, "ROOM 04  //  The House Always Wins") and _tree_has_label(rooms_panel, "ROOM 05  //  No Way Out"))
	_check("rooms panel shows each room's best run", _tree_has_label(rooms_panel, "BEST  //  5 DEATHS") and _tree_has_label(rooms_panel, "BEST  //  4 DEATHS") and _tree_has_label(rooms_panel, "BEST  //  9 DEATHS") and _tree_has_label(rooms_panel, "BEST  //  13 DEATHS"))
	Locale.set_locale("zh")
	await _frames(3)
	_check("rooms panel follows the language switch", _tree_has_label(rooms_panel, "房间 02") and _tree_has_label(rooms_panel, "最佳") and _tree_has_label(menu, "已通过房间"))
	Locale.set_locale("en")
	await _frames(3)
	# Choosing a room emits its number; detach the menu's scene change for the test.
	rooms_panel.room_chosen.disconnect(menu._on_room_chosen)
	var chosen: Array = []
	rooms_panel.room_chosen.connect(func(n: int) -> void: chosen.append(n))
	rooms_panel._enter_buttons[1].pressed.emit()
	await _frames(2)
	_check("entering room 02 emits room 2", chosen == [2], str(chosen))
	_check("rooms panel closes after leaving", not rooms_panel.is_open())
	(menu.get_node("Menu/RoomsTile") as Button).pressed.emit()
	await _frames(4)
	rooms_panel._enter_buttons[4].pressed.emit()
	await _frames(2)
	_check("entering room 05 emits room 5", chosen == [2, 5], str(chosen))
	menu.queue_free()
	await _frames(2)
	GameManager.records = saved


func _tree_has_label(root: Node, needle: String) -> bool:
	for node in root.find_children("*", "Label", true, false):
		if (node as Label).text.contains(needle):
			return true
	return false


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
