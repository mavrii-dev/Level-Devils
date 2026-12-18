extends Node
## Input-driven bot that plays Level 01 from spawn to the exit using only the real
## input actions (no teleporting). Used as a smoke test that the room is actually
## beatable at full running speed.
##
## Run with:
##   godot --headless --path game res://tests/bot_playthrough.tscn

const LEVEL_SCENE := preload("res://scenes/level_01.tscn")

## X windows where the bot jumps. Tuned for a player holding right at full speed.
const JUMP_ZONES := [
	Vector2(305, 345),   # first hidden spikes
	Vector2(700, 745),   # gap onto crumble platform A
	Vector2(858, 910),   # A -> B
	Vector2(1012, 1062), # B -> solid ground
	Vector2(1228, 1262), # hop the delayed landing spikes at 1290
	Vector2(1410, 1470), # hop the invisible wall at 1480
	Vector2(1565, 1592), # second hidden spikes
	Vector2(2450, 2500), # upper slab -> far ledge bridge
	Vector2(3158, 3190), # final spikes
]

var level: Level
var p: Player
var saw: SawPatrol
var used := {}
var jump_hold := 0
var prev_saw_x := 0.0
var last_state := ""
var deaths_reported := 0
var frames := 0


func _ready() -> void:
	level = LEVEL_SCENE.instantiate() as Level
	add_child(level)
	for i in 10:
		await get_tree().physics_frame
	p = level.player
	saw = level.get_node("Traps/Saw") as SawPatrol
	prev_saw_x = saw.position.x
	p.died.connect(_on_bot_death)
	Input.action_press("move_right")

	var max_frames := 70 * 60
	while frames < max_frames and level.state != Level.STATE_COMPLETE:
		await get_tree().physics_frame
		frames += 1
		_tick()

	var total := float(frames) / 60.0
	print("== BOT RESULT ==")
	print("  state:   ", level.state)
	print("  time:    %.1f s (bot clock)" % total)
	print("  deaths:  ", level.deaths)
	print("  crumbs:  %d / %d" % [level.coins_collected, level.total_coins])
	print("  x:       %.1f" % p.global_position.x)
	var ok := level.state == Level.STATE_COMPLETE
	print("  VERDICT: ", "COMPLETED" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)


func _tick() -> void:
	var x := p.global_position.x
	if jump_hold > 0:
		jump_hold -= 1
		if jump_hold == 0:
			Input.action_release("jump")

	if level.state == Level.STATE_DEAD:
		_was_dead = true
	elif level.state == Level.STATE_PLAYING and _was_dead:
		_was_dead = false
		_after_respawn()
	last_state = level.state
	if level.state != Level.STATE_PLAYING:
		return

	# Keep pace with the saw instead of running into its back.
	var saw_gap := saw.position.x - x
	var saw_speed := (saw.position.x - prev_saw_x) * 60.0
	if saw_gap > -10.0 and saw_gap < 230.0 and saw_speed > 20.0:
		Input.action_release("move_right")
	else:
		Input.action_press("move_right")

	if not p.is_on_floor():
		prev_saw_x = saw.position.x
		return

	if jump_hold > 0:
		prev_saw_x = saw.position.x
		return

	# Scripted jumps.
	for i in JUMP_ZONES.size():
		if used.has(i):
			continue
		var zone: Vector2 = JUMP_ZONES[i]
		if x >= zone.x and x <= zone.y:
			used[i] = true
			_do_jump("zone %d (x=%.0f)" % [i, x])
			return

	# Saw: it patrols a 290 px track. Wait for it to turn, then hop over it.
	var saw_vx := (saw.position.x - prev_saw_x) * 60.0
	var dx := saw.position.x - x
	if dx > 35.0 and dx < 105.0 and saw_vx <= 20.0:
		_do_jump("saw (dx=%.0f vx=%.0f)" % [dx, saw_vx])
	prev_saw_x = saw.position.x


func _do_jump(reason: String) -> void:
	Input.action_press("jump")
	jump_hold = 26
	print("  [bot] jump at x=%.0f  (%s)" % [p.global_position.x, reason])


func _on_bot_death(pos: Vector2) -> void:
	deaths_reported += 1
	print("  [bot] death #%d at x=%.0f y=%.0f" % [deaths_reported, pos.x, pos.y])


var _was_dead := false


func _after_respawn() -> void:
	# Re-plan every jump: zones behind the new respawn point are already done.
	used.clear()
	var respawn_x := level.respawn_point.x
	for i in JUMP_ZONES.size():
		var zone: Vector2 = JUMP_ZONES[i]
		if zone.y < respawn_x - 2.0:
			used[i] = true
	jump_hold = 0
	Input.action_release("jump")
	Input.action_press("move_right")
	prev_saw_x = saw.position.x
