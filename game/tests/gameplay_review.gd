extends SceneTree
## Recorrido de revisión R02 grabado solo con la cámara jugable (main.camera).
## Marcha analógica, carrera, entrada al agua, nado, buceo, timón con giro y astillero.
## Uso (sesión gráfica):
##   godot --path game --rendering-method gl_compatibility --resolution 1280x720 \
##     --fixed-fps 24 --write-movie /tmp/recorrido.avi --script res://tests/gameplay_review.gd

const Main := preload("res://core/main.tscn")
var game: Node
var player: CharacterBody3D

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	game = Main.instantiate()
	root.add_child(game)
	game.start_world(41, {})
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	player = game.avatars[1]
	# 1. Marcha con entrada analógica parcial hacia la ensenada (este).
	await stroll(Vector3(17.0, 0, -3.2), -PI * .5, -.16, .36, 3.2)
	# 2. Carrera a velocidad completa hasta el agua.
	await stroll(player.position, -PI * .5, -.20, 1.0, 3.0)
	# 3. Nado en superficie y buceo bajo la cámara jugable.
	player.position = Vector3(36.0, -.9, -6.0)
	player.velocity = Vector3.ZERO
	await stroll(player.position, -PI * .38, -.10, 1.0, 2.2)
	Input.action_press("down")
	await stroll(player.position, -PI * .38, -.32, 1.0, 1.6)
	Input.action_release("down")
	await stroll(player.position, -PI * .30, -.12, 1.0, 2.4)
	# 4. Timón: zarpar, avanzar y girar a estribor con el mando visible.
	player.position = game.raft.deck.position + Vector3(0, .4, 1.4)
	player.velocity = Vector3.ZERO
	game.yaw = -PI * .5
	game.pitch = -.23
	game.execute(1, "helm", Vector2i.ZERO)
	game.execute(1, "anchor", Vector2i.ZERO)
	Input.action_press("forward")
	await create_timer(1.6).timeout
	Input.action_press("right")
	await create_timer(2.6).timeout
	Input.action_release("right")
	Input.action_press("left")
	await create_timer(1.4).timeout
	Input.action_release("left")
	Input.action_release("forward")
	game.execute(1, "anchor", Vector2i.ZERO)
	game.execute(1, "helm", Vector2i.ZERO)
	# 5. Astillero: el patio de trabajo, la grada y la entrada al agua.
	await stroll(Vector3(13.8, 0, 8.9), -PI * .5, -.24, .42, 3.6)
	quit()

func stroll(start: Vector3, heading: float, tilt: float, strength: float, seconds: float) -> void:
	if start.y == 0:
		start.y = game.island.height(start.x, start.z) + .1
	player.position = start
	game.yaw = heading
	game.pitch = tilt
	Input.action_press("forward", strength)
	var timer := create_timer(seconds)
	while timer.time_left > 0.0:
		await process_frame
	Input.action_release("forward")
