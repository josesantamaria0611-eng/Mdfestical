extends SceneTree

const Main := preload("res://core/main.tscn")
const Slot := preload("res://save_system/slot.gd")
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL ", description)
	else:
		print("PASS ", description)

func frames(count: int) -> void:
	for index in count:
		await physics_frame

func run() -> void:
	var game := Main.instantiate()
	root.add_child(game)
	check(game.menu.visible, "menu loads")
	game.start_world(41, {})
	await frames(24)
	var player: CharacterBody3D = game.avatars[1]
	check(player.is_on_floor(), "explorer lands on the generated island")
	var start: Vector3 = player.position
	Input.action_press("forward")
	await frames(24)
	Input.action_release("forward")
	check(player.position.x > start.x + 1.2, "input moves explorer across terrain")
	game.execute(1, "use", Vector2i.ZERO)
	check(player.inventory.wood == 6, "beach wood enters inventory")
	Input.action_press("forward")
	await frames(79)
	Input.action_release("forward")
	await frames(6)
	check(player.position.x > 25 and player.position.distance_to(game.raft.deck.position) < 4,
		"shore route reaches helm range")
	game.execute(1, "helm", Vector2i.ZERO)
	await frames(3)
	check(game.raft.pilot == 1, "explorer boards raft")
	game.execute(1, "add", Vector2i(0, -1))
	game.execute(1, "add", Vector2i(0, -2))
	check(game.raft.modules.size() == 4 and player.inventory.wood == 4, "connected modules spend wood")
	game.execute(1, "remove", Vector2i(0, -1))
	check(game.raft.modules.size() == 4, "cannot remove a module that detaches another")
	game.execute(1, "remove", Vector2i(0, -2))
	check(game.raft.modules.size() == 3 and player.inventory.wood == 5, "module removal refunds wood")
	var afloat: Vector3 = game.raft.deck.position
	game.execute(1, "anchor", Vector2i.ZERO)
	Input.action_press("forward")
	await frames(130)
	Input.action_release("forward")
	check(game.raft.deck.position.x > afloat.x + 5 and absf(game.raft.deck.position.y - afloat.y) > .03,
		"helm propels raft and wave height changes")
	game.execute(1, "helm", Vector2i.ZERO)
	check(game.raft.anchor and game.raft.pilot == 0, "leaving helm sets anchor")
	player.position = Vector3(37, -.75, 9)
	Input.action_press("down")
	await frames(105)
	Input.action_release("down")
	check(player.position.y < -6 and player.oxygen < 99, "diving changes depth and consumes oxygen")
	game.execute(1, "use", Vector2i.ZERO)
	check(player.inventory.pearl == 1, "reef pearl is collected underwater")
	game.yaw = 0
	player.position = Vector3(5, game.island.height(5, -3.65) + .18, -3.65)
	Input.action_press("forward")
	await frames(85)
	Input.action_release("forward")
	check(player.position.z < -8.5 and player.position.z > -9.75, "land temple entrance reaches the closed gate")
	game.execute(1, "use", Vector2i.ZERO)
	check(game.island.opened.has("land"), "land temple chamber opens")
	Input.action_press("forward")
	await frames(43)
	Input.action_release("forward")
	game.execute(1, "use", Vector2i.ZERO)
	check(player.inventory.relic == 1, "land temple route reaches its relic")
	player.position = Vector3(42, -7.7, 8.8)
	Input.action_press("forward")
	await frames(102)
	Input.action_release("forward")
	check(player.position.z < 3.05 and player.position.z > .0, "submerged entrance reaches the closed gate")
	game.execute(1, "use", Vector2i.ZERO)
	check(game.island.opened.has("sea"), "submerged temple chamber opens")
	Input.action_press("forward")
	await frames(50)
	Input.action_release("forward")
	game.execute(1, "use", Vector2i.ZERO)
	check(player.inventory.relic == 2, "submerged temple route reaches its relic")
	game.execute(1, "save", Vector2i.ZERO)
	var state := Slot.read()
	check(not state.is_empty(), "save round trip reads slot")
	if not state.is_empty():
		game.return_to_menu("")
		await process_frame
		game.load_local()
		await frames(3)
		check(game.avatars[1].inventory.pearl == 1 and game.avatars[1].inventory.relic == 2
			and game.island.taken.has("reef") and game.raft.modules.size() == 3
			and game.island.opened.size() == 2, "load restores inventory, resources, doors and raft")
	await process_frame
	quit(0 if failures == 0 else 1)
