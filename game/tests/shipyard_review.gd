extends SceneTree

const Main := preload("res://core/main.tscn")
var output := ""
var enabled := true

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	if DisplayServer.get_name() == "headless":
		quit(1)
		return
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--output="):
			output = argument.trim_prefix("--output=")
		elif argument == "--only-boat":
			enabled = false
	if output.is_empty() or DirAccess.make_dir_recursive_absolute(output) != OK:
		quit(1)
		return
	var game := Main.instantiate()
	root.add_child(game)
	game.graphics_profile = 2
	game.exposure = .93
	game.start_world(41, {})
	game.clock = 32.5
	game.raft.deck.position = Vector3(27.3,.37,5.42)
	var voyager: CharacterBody3D = game.avatars[1]
	voyager.position = game.raft.deck.position + Vector3(.11,.24,-.08)
	voyager.inventory.wood = 20
	for tier in [1,2]:
		for slot in 3:
			game.execute(1,"fit",Vector2i(slot,tier))
	if game.raft.equipped != Vector3i(2,2,2):
		printerr("The review requires all three gameplay fittings installed")
		quit(1)
		return
	game.execute(1,"helm",Vector2i.ZERO)
	var view := Camera3D.new()
	game.stage.add_child(view)
	view.fov = 47.0
	view.make_current()
	game.controls.hide()
	view.position = Vector3(32.35,2.5,9.9)
	view.look_at(Vector3(25.9,1.46,5.55))
	if not await capture("01-astillero-y-balsa"):
		quit(1)
		return
	if not enabled:
		quit()
		return
	view.position = Vector3(29.52,1.68,4.01)
	view.look_at(Vector3(27.35,.94,5.57))
	if not await capture("02-emisor-astral"):
		quit(1)
		return
	game.controls.show()
	game.action("yard")
	game.raft.apply_fittings([Vector3i(2,1,2),Vector3i(2,2,2)])
	view.position = Vector3(31.48,2.11,9.23)
	view.look_at(Vector3(26.28,1.29,5.5))
	if not await capture("03-personalizacion"):
		quit(1)
		return
	game.action("yard")
	game.camera.make_current()
	game.yaw = -PI/2.0
	game.pitch = -.205
	game.execute(1,"anchor",Vector2i.ZERO)
	Input.action_press("forward")
	var completed := await capture("04-navegacion-ajustada")
	Input.action_release("forward")
	if not completed:
		quit(1)
		return
	game.execute(1,"fire",Vector2i.ZERO)
	await RenderingServer.frame_post_draw
	var pulse := root.get_texture().get_image()
	if pulse == null or pulse.save_png(output.path_join("05-pulso-de-bruma.png")) != OK:
		quit(1)
		return
	print("CAPTURE ", output.path_join("05-pulso-de-bruma.png"))
	quit()

func capture(name: String) -> bool:
	await create_timer(.46).timeout
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var path := output.path_join(name + ".png")
	if image == null or image.save_png(path) != OK:
		return false
	print("CAPTURE ", path)
	return true
