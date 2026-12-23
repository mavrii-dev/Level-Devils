extends Node

# Render selected frames from the same input routes used in the campaign test.
const SHOTS := {1:[2,42,100,153], 6:[110,174,206],9:[62,250,300,390,424],15:[176,298,440,522],
	16:[110,330,430],17:[235,575,740],18:[120,410,700],19:[220,590,820,1140],
	20:[335],21:[430],22:[420],23:[630],24:[480],25:[520],26:[465],27:[565],28:[664],29:[790],
	30:[45,190,320,510,720,900]}
var room: Level
var frame := 0


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(room):
		return
	frame += 1
	if frame in SHOTS[room.level_number]:
		var file := "/tmp/bait-%02d-%03d.png" % [room.level_number,frame]
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(file)


func _ready() -> void:
	GameManager.save_path = "user://visual.cfg"
	GameManager.records.clear()
	for i in SHOTS:
		room = load(GameManager.level_scene(i)).instantiate()
		add_child(room)
		frame = 0
		await get_tree().physics_frame
		await preload("res://tests/campaign.gd").play_route(room,i-1)
		print("Room ",i," ",room.state)
		room.queue_free()
		await get_tree().process_frame
	AudioManager.stop_music(0.05)
	await get_tree().create_timer(1.0).timeout
	get_tree().quit()
