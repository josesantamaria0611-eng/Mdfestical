extends SceneTree

const Main := preload("res://core/main.tscn")

func _initialize() -> void:
	run.call_deferred()

func wait_frames(count: int) -> void:
	for index in count:
		await physics_frame

func run() -> void:
	var game := Main.instantiate()
	root.add_child(game)
	game.port_input.value = 24631
	game.join_host()
	var deadline := Time.get_ticks_msec() + 10000
	while Time.get_ticks_msec() < deadline:
		if is_instance_valid(game.stage) and game.avatars.has(game.multiplayer.get_unique_id()):
			break
		await physics_frame
	if not is_instance_valid(game.stage) or not game.avatars.has(game.multiplayer.get_unique_id()):
		printerr("No authoritative spawn received")
		quit(1)
		return
	var id: int = game.multiplayer.get_unique_id()
	var starting_position: Vector3 = game.avatars[id].position
	Input.action_press("forward")
	await wait_frames(22)
	Input.action_release("forward")
	await wait_frames(10)
	var player: CharacterBody3D = game.avatars[id]
	if player.position.distance_to(starting_position) < .9:
		printerr("Authoritative movement was not replicated")
		quit(1)
		return
	game.action("use")
	await wait_frames(16)
	if player.inventory.wood != 6 or not game.island.taken.has("wood_beach"):
		printerr("Authoritative resource and inventory were not replicated ", player.inventory)
		quit(1)
		return
	Input.action_press("forward")
	await wait_frames(86)
	Input.action_release("forward")
	await wait_frames(8)
	game.select_fitting(0, 1)
	await wait_frames(18)
	if game.raft.equipped.x != 1 or player.inventory.wood != 4:
		printerr("Authoritative fitting or its inventory cost was not replicated")
		quit(1)
		return
	game.action("exit")
	await process_frame
	print("PASS ENet join, authoritative movement, collection, fittings and world replication")
	quit()
