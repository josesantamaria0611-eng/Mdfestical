extends SceneTree
## Vistas del casco modular (balsa inicial, ampliada en L, reforzada) y del astillero físico.
## godot --path game --rendering-method gl_compatibility --script res://tests/hull_review.gd -- --output=/ruta

const Main := preload("res://core/main.tscn")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var output := "user://"
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--output="):
			output = argument.trim_prefix("--output=")
	root.size = Vector2i(1280, 720)
	var game := Main.instantiate()
	root.add_child(game)
	game.start_world(41, {})
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	game.controls.hide()
	var raft: Node3D = game.raft
	var camera := Camera3D.new()
	camera.fov = 50
	game.stage.add_child(camera)
	camera.make_current()
	var shots := [["inicial_popa", Vector3(4.2, 3.0, 6.5)], ["inicial_proa", Vector3(-3.5, 2.6, -6.0)]]
	for shot: Array in shots:
		await frame(camera, raft, shot[1], output + "/casco_" + shot[0] + ".png")
	for cell: Vector2i in [Vector2i(1, 0), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(0, -1)]:
		raft.install(cell)
	await frame(camera, raft, Vector3(6.0, 4.6, 7.5), output + "/casco_ampliado.png")
	raft.apply_fittings([Vector3i(0, 2, 0), Vector3i(0, 2, 0)])
	await frame(camera, raft, Vector3(7.0, 3.4, -5.5), output + "/casco_reforzado.png")
	var yard := Node3D.new()
	game.stage.add_child(yard)
	for shot: Array in [["astillero_patio", Vector3(17.5, 1.6, 9.4), Vector3(-2.5, 4.5, -3.5)],
			["astillero_grada", Vector3(21.5, .6, 11.0), Vector3(5.5, 3.0, 5.0)],
			["astillero_mar", Vector3(19.0, 1.0, 9.0), Vector3(12.0, 4.5, -4.0)]]:
		yard.position = shot[1]
		await frame(camera, yard, shot[2], output + "/" + shot[0] + ".png", true)
	quit()

func frame(camera: Camera3D, raft: Node3D, offset: Vector3, path: String, fixed := false) -> void:
	for step in 20:
		var focus: Vector3 = raft.global_position if fixed else raft.deck.global_position + Vector3(0, .2, 1)
		camera.global_position = focus + offset
		camera.look_at(focus)
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
