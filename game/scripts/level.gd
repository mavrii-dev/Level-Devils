class_name Level
extends Node2D
## Shared room controller for the campaign.
## Owns the game flow: HUD, pause, death/respawn, trap resets, checkpoints, coins
## and the exit-door celebration. Each room scene sets the exported metadata below.
##
## Coordinates: the level root sits at (0,0) and the camera never scrolls vertically,
## so world positions == screen positions + camera offset. FX nodes live under $FX at
## the origin, meaning their local coordinates are world coordinates too.

# A short, room-specific clue on repeated deaths, away from the jump arc.
const CLUES := [
	"Jump before the seam", "Jump again after landing", "Wait for the hammer",
	"Keep ahead of the wall", "Leave the little tile quickly", "Follow the runaway door",
	"Pale bases are safe", "Leave before the light runs out", "Take the stairs back",
	"Wait for both strikes", "Break the rhythm", "Stay ahead of the collapse",
	"Jump as the step sinks", "Watch the door rise", "The finish is a trick",
	"Watch the two beat lights", "Let your echo catch up", "Let the weights settle",
	"Ride the lift, then turn", "Jump only over dark bases", "Wait for the roof to rise",
	"Keep pace with the fuse", "Return to the gold switch", "Jump from the moving edge",
	"Two stripes mean two slams", "Jump toward the rolling wheel", "Keep climbing",
	"Ride up and double back", "Chase the door both ways", "Bait the fist, then dodge",
	"Wait out the press", "Stay low after landing"
]

const STATE_PLAYING := "playing"
const STATE_DEAD := "dead"
const STATE_EXITING := "exiting"
const STATE_COMPLETE := "complete"

@export var level_number := 1
@export var level_title := "House Rules"
@export var respawn_delay := 0.19
@export var kill_y := 380.0
## Camera limits / level rectangle in world pixels (x, y, width, height).
@export var bounds := Rect2(0, 0, 3856, 360)

@onready var player: Player = $Player
@onready var door: ExitDoor = $Traps/ExitDoor
@onready var fx: Node2D = $FX
@onready var spawn_point: Marker2D = $SpawnPoint
@onready var hud: HUD = $UI/HUD
@onready var pause_menu: PauseMenu = $UI/PauseMenu
@onready var level_complete: LevelComplete = $UI/LevelComplete

var state := STATE_PLAYING
var deaths := 0
var elapsed := 0.0
var respawn_point := Vector2.ZERO
# Two airborne pickups follow the jump arcs in each room. The first is on foot.
const PICKUPS := [
	[450,935],[350,865],[380,840],[420,1040],[450,990],[460,800],
	[805,1010],[335,1085],[700,1000],[465,850],[295,1085],[365,1090],
	[335,985],[410,940],[635,895],[375,2495],[375,3135],[390,3475],
	[375,2215],[390,3650],[460,3780],[380,4160],[360,3720],[325,4210],
	[400,3790],[450,3950],[340,3730],[500,920],[380,3440],[326,952],
	[415,885],[380,1000]
]
var coins_collected := 0
var total_coins := 0
var _seq := 0


func _ready() -> void:
	add_to_group("levels")
	respawn_point = spawn_point.position
	player.global_position = respawn_point

	var cam := player.camera
	cam.look_ahead_distance = 0
	cam.limit_left = int(bounds.position.x)
	cam.limit_top = int(bounds.position.y)
	cam.limit_right = int(bounds.end.x)
	cam.limit_bottom = int(bounds.end.y)
	cam.snap_to_target()

	player.died.connect(_on_player_died)
	player.landed.connect(_on_player_landed)
	door.reached.connect(_on_door_reached)

	var traps := get_tree().get_nodes_in_group("traps")
	for trap in traps:
		if trap.has_signal("triggered"):
			trap.triggered.connect(_on_trap_triggered)
	for cp in get_tree().get_nodes_in_group("checkpoints"):
		cp.activated.connect(_on_checkpoint_activated)
	for cp in get_tree().get_nodes_in_group("bonus_checkpoints"):
		cp.activated.connect(_on_checkpoint_activated)
	player.sprite.material = GameManager.dress(GameManager.skin)
	var points: Array = PICKUPS[level_number-1]
	var mask := int(GameManager.coins.get(level_number,0))
	total_coins = 3
	for slot in total_coins:
		if mask & (1 << slot):
			coins_collected += 1
			continue
		var coin := preload("res://scenes/traps/coin.tscn").instantiate()
		coin.position = Vector2(150,535) if slot == 0 else Vector2(points[slot-1],pickup_height(slot))
		coin.collected.connect(_on_coin_collected.bind(slot))
		add_child(coin)

	pause_menu.restart_requested.connect(_on_restart_requested)
	pause_menu.menu_requested.connect(_on_menu_requested)
	level_complete.restart_requested.connect(_on_restart_requested)
	level_complete.next_requested.connect(_on_next_requested)
	level_complete.menu_requested.connect(_on_menu_requested)

	hud.setup(level_number, level_title, total_coins)
	hud.set_coins(coins_collected,total_coins,mask)
	hud.install_controls(self)
	pause_menu.visibility_changed.connect(_on_pause_visibility_changed)
	AudioManager.play_music("level_theme")


func _on_pause_visibility_changed() -> void:
	hud.set_touch_active(not pause_menu.visible and state == STATE_PLAYING)


## Android hardware Back button: opens the pause menu in play, closes it while
## paused, and is ignored during transitions and end-of-room overlays.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		handle_back_request()


func handle_back_request() -> bool:
	if GameManager.is_transitioning():
		return false
	if pause_menu.visible:
		pause_menu.close()
		return true
	if state == STATE_PLAYING and not level_complete.visible and not get_tree().paused:
		pause_menu.open()
		return true
	return false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R:
		_restart()
	if event.is_action_pressed("pause") and state == STATE_PLAYING and not get_tree().paused and not pause_menu.visible:
		get_viewport().set_input_as_handled()
		pause_menu.open()


func _physics_process(delta: float) -> void:
	if state == STATE_PLAYING:
		player.position.x = clampf(player.position.x, 8.0, bounds.end.x - 8.0)
		if player.is_on_floor() and absf(player.velocity.x) > 180 and Engine.get_physics_frames() % 9 == 0:
			PixelBurst.spawn(fx, player.position, TilePainter.CREAM_SHADE, 2, 32.0, 2, 0.16, 120.0, Vector2.UP, 90.0)
		elapsed += delta
		hud.set_time(elapsed)
		if player.alive and player.global_position.y > kill_y:
			player.die()


# ------------------------------------------------------------------ death ----
func _on_player_died(pos: Vector2) -> void:
	if state != STATE_PLAYING:
		return
	state = STATE_DEAD
	_seq += 1
	deaths += 1
	GameManager.lifetime_deaths += 1
	GameManager.save_settings()
	hud.set_deaths(deaths, true)
	if deaths%3==0 and level_number!=30:
		hud.show_quip(CLUES[level_number-1])
	AudioManager.play_sfx("death", 0.03)
	player.camera.shake(3.0, 0.15)
	var mid := pos + Vector2(0.0, -24.0)
	_death_animation(mid)
	PixelBurst.spawn(fx, mid, TilePainter.ORANGE_HOT, 7, 170.0, 3, 0.55, 900.0, Vector2.UP, 360.0)
	PixelBurst.spawn(fx, mid, TilePainter.CREAM, 4, 140.0, 2, 0.5, 800.0, Vector2.UP, 360.0)
	PixelBurst.spawn(fx, mid, TilePainter.TEAL, 3, 110.0, 2, 0.45, 700.0, Vector2.UP, 360.0)
	# little ink puff where the body used to be
	PixelBurst.spawn(fx, mid, TilePainter.SLATE_EDGE, 8, 90.0, 2, 0.4, 300.0, Vector2.UP, 360.0)
	await get_tree().create_timer(respawn_delay, false, true).timeout
	if not is_inside_tree() or state != STATE_DEAD:
		return
	for trap in get_tree().get_nodes_in_group("traps"):
		trap.reset_trap()
	reset_room()
	player.revive_at(respawn_point)
	PixelBurst.spawn(fx, respawn_point + Vector2(0.0, -24.0), TilePainter.CREAM, 10, 90.0, 2, 0.35, -120.0, Vector2.UP, 180.0)
	state = STATE_PLAYING


func _on_player_landed(impact: float) -> void:
	var vol := clampf(-5.0 + impact / 900.0 * 6.0, -7.0, 2.0)
	AudioManager.play_sfx("land", 0.08, vol)
	PixelBurst.spawn(fx, player.global_position, TilePainter.CREAM_SHADE, 6, 70.0, 2, 0.3, 260.0, Vector2.UP, 150.0)


func _on_trap_triggered(pos: Vector2, shake: float) -> void:
	if state != STATE_PLAYING:
		return
	if door.flee_step < 0 and door.get_state() == ExitDoor.State.FLEEING:
		hud.show_toast("<<  BACK TO THE START", TilePainter.CREAM)
	player.camera.shake(shake, 0.16 + shake * 0.035)
	PixelBurst.spawn(fx, pos, TilePainter.CREAM_SHADE, 6, 85.0, 2, 0.4, 320.0, Vector2.UP, 150.0)


# ------------------------------------------------------------ collectibles ----
func _on_checkpoint_activated(cp: Node) -> void:
	var target: Vector2 = cp.respawn_position()
	if target.x > respawn_point.x + 0.5:
		respawn_point = target
		hud.show_toast(Locale.t("CHECKPOINT"), TilePainter.TEAL_BRIGHT)


func _on_coin_collected(coin: Coin, slot: int) -> void:
	if not GameManager.collect(level_number,slot): return
	if level_number in [1,20] and GameManager.coins[level_number] == 7:
		hud.show_toast("SECRET OPEN",TilePainter.RED)
	coins_collected += 1
	hud.set_coins(coins_collected, total_coins, GameManager.coins[level_number], slot)
	AudioManager.play_sfx("coin", 0.02)
	PixelBurst.spawn(fx, coin.global_position, TilePainter.ORANGE_PALE, 12, 110.0, 2, 0.45, 500.0, Vector2.UP, 360.0)


# ------------------------------------------------------------------- exit ----
func _on_door_reached() -> void:
	if state != STATE_PLAYING:
		return
	state = STATE_EXITING
	_seq += 1
	hud.set_touch_active(false)
	var seq := _seq
	player.control_enabled = false
	player.forced_walk = player.position.x < door.position.x - 4
	door.open()
	AudioManager.play_sfx("door_open", 0.0)
	AudioManager.play_sfx("complete", 0.0, -2.0)
	player.camera.shake(2.5, 0.25)
	if not GameManager.has_next_level(level_number):
		hud.show_toast(Locale.t("ROOM CLEAR"), TilePainter.RED)
	PixelBurst.spawn(fx, door.global_position + Vector2(0.0, -40.0), TilePainter.TEAL_BRIGHT, 18, 150.0, 3, 0.6, 220.0, Vector2.UP, 360.0)
	PixelBurst.spawn(fx, door.global_position + Vector2(0.0, -40.0), TilePainter.CREAM, 12, 120.0, 2, 0.55, 260.0, Vector2.UP, 360.0)
	# walk into the door (max ~0.75 s)
	var t := 0.0
	while t < 0.75 and player.alive and player.global_position.x < door.global_position.x - 4.0:
		await get_tree().physics_frame
		if seq != _seq or state != STATE_EXITING:
			return
		t += 1.0 / float(Engine.physics_ticks_per_second)
	if seq != _seq or state != STATE_EXITING:
		return
	player.vanish_for_exit()
	PixelBurst.spawn(fx, door.global_position + Vector2(0.0, -36.0), TilePainter.TEAL_BRIGHT, 14, 100.0, 3, 0.5, 120.0, Vector2.UP, 360.0)
	PixelBurst.spawn(fx, door.global_position + Vector2(0.0, -36.0), TilePainter.PAPER, 8, 80.0, 2, 0.45, 100.0, Vector2.UP, 360.0)
	await get_tree().create_timer(0.23, false).timeout
	if seq != _seq or state != STATE_EXITING:
		return
	state = STATE_COMPLETE
	if level_number > GameManager.level_count():
		if not GameManager.secrets.has(level_number):
			GameManager.wallet += 5
			GameManager.secrets[level_number] = true
			GameManager.save_settings()
			hud.show_toast("SECRET CLEAR  +5",TilePainter.RED)
		else:
			hud.show_toast("SECRET CLEAR",TilePainter.RED)
		await get_tree().create_timer(0.75).timeout
		if get_tree().current_scene == self:
			GameManager.change_scene(GameManager.SCENE_MENU)
		return
	var new_best := GameManager.submit_result(level_number, deaths, elapsed)
	if GameManager.has_next_level(level_number):
		if get_tree().current_scene == self:
			GameManager.change_scene(GameManager.level_scene(level_number+1),0.09,level_number)
		return
	AudioManager.stop_music(1.2)
	level_complete.present({
		"deaths": deaths,
		"time": elapsed,
		"coins": coins_collected,
		"total_coins": total_coins,
		"new_best": new_best,
		"has_next": GameManager.has_next_level(level_number),
	})


# -------------------------------------------------------------------- menu ----
func _on_restart_requested() -> void:
	pause_menu.close()
	if state == STATE_PLAYING:
		_restart()
	else:
		GameManager.change_scene(GameManager.level_scene(level_number))


func _on_next_requested() -> void:
	if GameManager.has_next_level(level_number):
		GameManager.change_scene(GameManager.level_scene(level_number + 1))


func _on_menu_requested() -> void:
	GameManager.change_scene(GameManager.SCENE_MENU)


func reset_room() -> void:
	pass

func _restart() -> void:
	if state == STATE_PLAYING and not get_tree().paused:
		reset_room()
		player.revive_at(respawn_point)


func _death_animation(mid: Vector2) -> void:
	var ghost := Sprite2D.new()
	ghost.texture = player.sprite.texture
	ghost.hframes = 5
	ghost.frame = player.sprite.frame
	ghost.flip_h = player.sprite.flip_h
	ghost.material = player.sprite.material
	ghost.position = mid
	ghost.scale = Vector2.ONE * 0.75
	fx.add_child(ghost)
	var tw := ghost.create_tween().set_parallel()
	match deaths % 3:
		1:
			tw.tween_property(ghost,"rotation",TAU,0.34)
			tw.tween_property(ghost,"position",mid+Vector2(34,-85),0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		2:
			tw.tween_property(ghost,"scale",Vector2(1.9,0.05),0.15)
			tw.tween_property(ghost,"position",mid+Vector2(0,22),0.15)
		0:
			tw.tween_property(ghost,"scale",Vector2(0.02,1.6),0.26)
			tw.tween_property(ghost,"position",mid+Vector2(0,-95),0.3)
	tw.tween_property(ghost,"modulate:a",0.0,0.22).set_delay(0.12)
	tw.chain().tween_callback(ghost.queue_free)

func pickup_height(slot: int) -> int:
	if level_number == 30: return 535
	if slot==2 and level_number==27: return 335
	if slot==2 and level_number==28: return 210
	if level_number == 10 or (level_number == 9 and slot == 1):
		return 535
	if level_number == 13 and slot == 2:
		return 395
	return 450
