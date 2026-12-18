extends Node
## Input-driven bot for rooms 03-05. Each scene supplies its level scene and a list
## of jump windows; the shared logic also handles patrolling saws (wait for the
## turn, then hop over) and the exit chase. Used as a smoke test that every room is
## beatable at full running speed without teleporting.
##
## Run with:
##   godot --headless --path game res://tests/bot_playthrough_l3.tscn

@export var level_scene: PackedScene
@export var route_name := ""
## X windows where the bot jumps (when grounded). Tuned for a player holding right.
@export var jump_zones: Array[Vector2] = []

var level: Level
var p: Player
var saws: Array[SawPatrol] = []
var prev_saw_x: Array[float] = []
var saw_dir: Array[int] = []  # 1 = last seen moving right, -1 = left, 0 = not moved yet
var saw_start_x: Array[float] = []
var pendulums: Array[PendulumBlade] = []
var blinks: Array[BlinkPlatform] = []
var committed_pendulum: PendulumBlade = null
var used := {}
var jump_hold := 0
var deaths_reported := 0
var frames := 0
var _was_dead := false


func _ready() -> void:
	level = level_scene.instantiate() as Level
	add_child(level)
	for i in 10:
		await get_tree().physics_frame
	p = level.player
	for node in get_tree().get_nodes_in_group("traps"):
		if node is SawPatrol:
			saws.append(node as SawPatrol)
		elif node is PendulumBlade:
			pendulums.append(node as PendulumBlade)
		elif node is BlinkPlatform:
			blinks.append(node as BlinkPlatform)
	for s in saws:
		prev_saw_x.append(s.position.x)
		saw_dir.append(0)
		saw_start_x.append(s.position.x)
	p.died.connect(_on_bot_death)
	_set_move_right(true)

	var max_frames := 120 * 60
	while frames < max_frames and level.state != Level.STATE_COMPLETE:
		await get_tree().physics_frame
		frames += 1
		_tick()

	var total := float(frames) / 60.0
	print("== BOT RESULT (%s) ==" % route_name)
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
	if level.state != Level.STATE_PLAYING:
		_update_saws()
		return

	# Nearest patrol saw ahead of us (if any).
	var nearest: SawPatrol = null
	var nearest_dx := 1e9
	var nearest_vx := 0.0
	for i in saws.size():
		var s: SawPatrol = saws[i]
		var dx := s.position.x - x
		var vx := (s.position.x - prev_saw_x[i]) * 60.0
		if dx > -30.0 and dx < 300.0 and dx < nearest_dx:
			nearest = s
			nearest_dx = dx
			nearest_vx = vx

	if not p.is_on_floor():
		_set_move_right(true)
		_update_saws()
		return

	# Pendulum gate: stop before the swing arc until the bob passes the centre
	# heading RIGHT (so it leads us through the arc), then commit.
	var wait_for_pendulum := false
	if committed_pendulum != null:
		var cpx := committed_pendulum.global_position.x
		if x > cpx + committed_pendulum.arc_half_width() + 45.0:
			committed_pendulum = null
	if committed_pendulum == null:
		for pen in pendulums:
			var px := pen.global_position.x
			var arc := pen.arc_half_width()
			if x > px - arc - 45.0 and x < px - 10.0:
				var bob_dx := pen.bob_world().x - px
				var bob_vx := pen.bob_velocity_x()
				# Start while the bob is parked near the LEFT extreme: it is above
				# head height there, and it clears the centre before we reach it.
				var clean_start := bob_dx >= -115.0 and bob_dx <= -55.0
				if clean_start:
					committed_pendulum = pen
					print("  [bot] commit pendulum at x=%.0f (bob_dx=%.0f vx=%.0f)" % [x, bob_dx, bob_vx])
				else:
					wait_for_pendulum = true
				break

	# Blink cards: don't step onto a card bridge unless the whole set stays solid
	# long enough to cross; wait on the ground before the first card.
	var wait_for_blink := false
	if not wait_for_pendulum:
		var on_blink := false
		for bp in blinks:
			if x >= bp.global_position.x - 8.0 and x <= bp.global_position.x + bp.size.x + 8.0:
				if bp.is_solid():
					on_blink = true
		if not on_blink:
			var nearest_bp: BlinkPlatform = null
			var bp_dx := 1e9
			for bp in blinks:
				var left := bp.global_position.x
				if left > x - 4.0 and left - x < 120.0 and left < bp_dx:
					nearest_bp = bp
					bp_dx = left
			if nearest_bp != null:
				if not nearest_bp.is_solid() or nearest_bp.time_until_off() < 1.9:
					wait_for_blink = true

	# Keep pace with a saw moving away instead of running into its back; wait out
	# of reach while one is returning to (or sitting at) its start point.
	var wait_for_saw := false
	if nearest != null and not wait_for_pendulum and not wait_for_blink:
		var si := _saw_index(nearest)
		var sdir := saw_dir[si]
		var saw_idle_or_left := nearest_vx < -20.0 or (absf(nearest_vx) <= 20.0 and sdir <= 0)
		var outside_patrol := x <= saw_start_x[si] - 45.0
		wait_for_saw = (
			(nearest_dx > -10.0 and nearest_dx < 180.0 and nearest_vx > 20.0)
			or (outside_patrol and saw_idle_or_left)
		)
	if wait_for_pendulum or wait_for_blink or wait_for_saw:
		_set_move_right(false)
	else:
		_set_move_right(true)

	if wait_for_pendulum or wait_for_blink:
		_update_saws()
		return

	if jump_hold > 0:
		_update_saws()
		return

	# Scripted jumps.
	for i in jump_zones.size():
		if used.has(i):
			continue
		var zone := jump_zones[i]
		if x >= zone.x and x <= zone.y:
			used[i] = true
			_do_jump("zone %d (x=%.0f)" % [i, x])
			_update_saws()
			return

	# Saw: hop it when it is coming back at us, or when it pauses at its far end
	# (a pause at the start point means it is about to move away, so wait).
	if not wait_for_saw and nearest != null and nearest_dx > 35.0 and nearest_dx < 150.0:
		var dir := saw_dir[_saw_index(nearest)]
		var coming_back := nearest_vx < -20.0
		# At the far-end pause jump only once the gap is short enough that we meet
		# the blade near the apex; a long run-up lands us under it as it returns.
		var far_pause := absf(nearest_vx) <= 20.0 and dir == 1 and nearest_dx <= 100.0
		if coming_back or far_pause:
			_do_jump("saw (dx=%.0f vx=%.0f dir=%d)" % [nearest_dx, nearest_vx, dir])
	_update_saws()


func _saw_index(saw: SawPatrol) -> int:
	return saws.find(saw)


func _update_saws() -> void:
	for i in saws.size():
		var x := saws[i].position.x
		var vx := (x - prev_saw_x[i]) * 60.0
		if vx > 20.0:
			saw_dir[i] = 1
		elif vx < -20.0:
			saw_dir[i] = -1
		prev_saw_x[i] = x



func _set_move_right(want_right: bool) -> void:
	var inverted := p != null and p.invert_controls
	var right_action := "move_left" if inverted else "move_right"
	var left_action := "move_right" if inverted else "move_left"
	if want_right:
		Input.action_press(right_action)
	else:
		Input.action_release(right_action)
	Input.action_release(left_action)


func _do_jump(reason: String) -> void:
	Input.action_press("jump")
	jump_hold = 26
	print("  [bot] jump at x=%.0f  (%s)" % [p.global_position.x, reason])


func _on_bot_death(pos: Vector2) -> void:
	deaths_reported += 1
	print("  [bot] death #%d at x=%.0f y=%.0f" % [deaths_reported, pos.x, pos.y])
	for pen in pendulums:
		print("      pendulum pivot=%.0f bob=%s angle=%.1f deg vx=%.0f" % [pen.global_position.x, pen.bob_world(), rad_to_deg(pen._angle), pen.bob_velocity_x()])


func _after_respawn() -> void:
	used.clear()
	var respawn_x := level.respawn_point.x
	for i in jump_zones.size():
		var zone := jump_zones[i]
		if zone.y < respawn_x - 2.0:
			used[i] = true
	jump_hold = 0
	Input.action_release("jump")
	_set_move_right(true)
	committed_pendulum = null
	for i in saws.size():
		prev_saw_x[i] = saws[i].position.x
		saw_dir[i] = 0
