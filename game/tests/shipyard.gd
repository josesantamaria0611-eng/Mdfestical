extends SceneTree

const Main := preload("res://core/main.tscn")
const Slot := preload("res://save_system/slot.gd")
var errors := 0

func _initialize() -> void:
	run.call_deferred()

func verify(condition: bool, description: String) -> void:
	if condition:
		print("PASS ", description)
	else:
		errors += 1
		printerr("FAIL ", description)

func run() -> void:
	var game := Main.instantiate()
	root.add_child(game)
	game.start_world(41, {})
	var player: CharacterBody3D = game.avatars[1]
	game.execute(1, "fit", Vector2i(0, 1))
	verify(game.raft.equipped == Vector3i.ZERO and player.inventory.wood == 3,
		"fittings reject players away from the raft")
	var supply: Node3D = game.island.pickups["yard_cedar"].node
	player.position = supply.position
	game.execute(1, "use", Vector2i.ZERO)
	verify(player.inventory.wood == 13, "workshop provides a cedar supply once")
	game.execute(1, "use", Vector2i.ZERO)
	verify(player.inventory.wood == 13, "workshop cannot grant the same supply twice")
	player.position = game.raft.deck.position + Vector3(0,.15,.38)
	game.execute(1, "fit", Vector2i(0, 2))
	verify(game.raft.equipped.x == 0 and player.inventory.wood == 13,
		"crafting cannot skip a tier")
	game.execute(1, "fit", Vector2i(0, 1))
	game.execute(1, "fit", Vector2i(1, 1))
	game.execute(1, "fit", Vector2i(2, 1))
	verify(game.raft.equipped == Vector3i.ONE and player.inventory.wood == 7,
		"all three fittings craft and spend cedar atomically")
	verify(game.raft.thrust_factor() > 1.0 and game.raft.stability_factor() < 1.0
		and is_instance_valid(game.raft.cannon), "fittings change sail, wave and cannon behavior")
	game.execute(1, "fit", Vector2i(0, 0))
	game.execute(1, "fit", Vector2i(0, 1))
	verify(game.raft.equipped.x == 1 and player.inventory.wood == 7,
		"switching owned fittings costs no cedar")
	game.execute(1, "helm", Vector2i.ZERO)
	game.execute(1, "anchor", Vector2i.ZERO)
	game.execute(1, "fit", Vector2i(1, 2))
	verify(game.raft.equipped.y == 1 and player.inventory.wood == 7,
		"crafting is blocked under sail")
	game.execute(1, "anchor", Vector2i.ZERO)
	game.execute(1, "fit", Vector2i(2, 2))
	verify(game.raft.equipped.z == 2 and player.inventory.wood == 4,
		"upgraded cannon mounts on the keel")
	game.execute(1, "fire", Vector2i.ZERO)
	for frame in 98:
		await physics_frame
	verify(game.naval_range.remaining.x == 0,
		"upgraded fantasy cannon hits the practice buoy during gameplay")
	game.execute(1, "save", Vector2i.ZERO)
	var state := Slot.read()
	verify(not state.is_empty() and state.world.fittings[0] == Vector3i(1, 1, 2)
		and state.world.range.buoys.x == 0 and state.world.range.shot == null,
		"save keeps owned fittings and practice progress without an in-flight shot")
	if not state.is_empty():
		game.return_to_menu("")
		await process_frame
		game.load_local()
		await physics_frame
		verify(game.raft.equipped == Vector3i(1, 1, 2) and game.naval_range.remaining.x == 0,
			"loading restores the same boat fittings and cleared buoy")
		state.world.erase("fittings")
		state.world.erase("range")
		verify(Slot.write(state) == OK and not Slot.read().is_empty(),
			"legacy worlds without fittings remain readable")
	quit(1 if errors else 0)
