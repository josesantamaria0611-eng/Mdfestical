extends SceneTree

const Main := preload("res://core/main.tscn")
var game: Node
var player: CharacterBody3D
var camera: Camera3D

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	game = Main.instantiate()
	root.add_child(game)
	game.start_world(41, {})
	player = game.avatars[1]
	camera = Camera3D.new()
	camera.fov = 51.0
	game.stage.add_child(camera)
	await track(Vector3(18.0, game.island.height(18, 4) + 0.1, 4.0),
		Vector3(3.4, 1.6, -1.1), 2.7)
	await track(Vector3(47.0, -4.5, 19.0), Vector3(3.5, 0.55, -1.5), 2.7)
	player.position = game.raft.deck.position + Vector3(0, 0.22, 0.43)
	game.camera.make_current()
	game.execute(1, "helm", Vector2i.ZERO)
	game.execute(1, "anchor", Vector2i.ZERO)
	Input.action_press("forward")
	await create_timer(1.2).timeout
	Input.action_press("right")
	await create_timer(2.0).timeout
	Input.action_release("right")
	Input.action_release("forward")
	quit()

func track(start: Vector3, offset: Vector3, seconds: float) -> void:
	player.position = start
	player.velocity = Vector3.ZERO
	game.yaw = 0.0
	game.pitch = 0.0
	camera.make_current()
	Input.action_press("forward")
	var timer := create_timer(seconds)
	while timer.time_left > 0.0:
		var focus := player.position + Vector3.UP * 0.9
		camera.global_position = focus + offset
		camera.look_at(focus)
		await process_frame
	Input.action_release("forward")
