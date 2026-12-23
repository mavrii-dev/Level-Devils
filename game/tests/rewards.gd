extends Node

func _ready() -> void:
	GameManager.save_path = "user://reward_test.cfg"
	GameManager.records.clear()
	GameManager.reset_rewards()
	var menu := preload("res://scenes/main_menu.tscn").instantiate()
	add_child(menu)
	await get_tree().process_frame
	assert(menu.portals[0].disabled and menu.portals[1].disabled)
	assert(not menu.portals[0].visible and not menu.portals[1].visible)
	assert(not GameManager.equip(1))
	for n in [1,20]:
		for i in 3:
			assert(GameManager.collect(n,i))
			assert(not GameManager.collect(n,i))
	menu.shop.pressed.emit()
	await get_tree().process_frame
	assert(menu.wardrobe.visible)
	menu.wardrobe.cards[12].pressed.emit()
	assert(menu.wardrobe.selected == 12 and menu.wardrobe.confirm.disabled)
	assert(GameManager.skin == 0 and GameManager.wallet == 6)
	menu.wardrobe.cards[1].pressed.emit()
	assert(GameManager.skin == 0 and GameManager.wallet == 6)
	menu.wardrobe.confirm.pressed.emit()
	assert(GameManager.wallet == 4 and GameManager.skin == 1)
	assert(GameManager.equip(1) and GameManager.wallet == 4)
	menu.wardrobe.cards[0].pressed.emit()
	menu.wardrobe.confirm.pressed.emit()
	assert(GameManager.skin == 0 and GameManager.wallet == 4)
	menu.wardrobe.cards[1].pressed.emit()
	menu.wardrobe.confirm.pressed.emit()
	assert(GameManager.skin == 1 and GameManager.wallet == 4)
	menu.wardrobe.cards[3].pressed.emit()
	assert(menu.handle_back_request())
	assert(GameManager.skin == 1 and GameManager.wallet == 4)
	assert(not menu.wardrobe.visible and menu.get_node("RoomMap").runner.material != null)
	assert(not menu.portals[0].disabled and not menu.portals[1].disabled)
	assert(menu.portals[0].visible and menu.portals[1].visible)
	menu.queue_free()
	await get_tree().process_frame
	GameManager.reset_rewards()
	GameManager.load_settings()
	assert(GameManager.skin == 1 and GameManager.wallet == 4 and GameManager.owned.has(1))
	assert(GameManager.coins[20] == 7)
	for n in [31,32,31]:
		var room: Level = load(GameManager.level_scene(n)).instantiate()
		add_child(room)
		await get_tree().physics_frame
		assert(room.player.sprite.material != null)
		var steps := [310,-520,64,1,780] if n == 31 else [275,585,895]
		await preload("res://tests/campaign.gd").play_route(room,0,steps)
		print("Secret ",n," ",room.state," ",room.player.position)
		assert(room.state == Level.STATE_EXITING)
		for i in 60: await get_tree().physics_frame
		assert(GameManager.secrets.has(n))
		assert(GameManager.rooms_cleared() == 0)
		room.queue_free()
		await get_tree().process_frame
	assert(GameManager.wallet == 20)
	for n in range(2,20):
		for i in 3: GameManager.collect(n,i)
	for id in GameManager.SKINS.size(): assert(GameManager.equip(id))
	GameManager.reset_rewards()
	GameManager.load_settings()
	assert(GameManager.skin == 12 and GameManager.owned.size() == 13)
	print("REWARDS PASS")
	get_tree().quit()
