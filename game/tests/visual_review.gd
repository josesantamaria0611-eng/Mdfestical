extends SceneTree

const Main := preload("res://core/main.tscn")
const Fleet := {
	"balsa": "res://assets/models/naval/raft_ref_r02.glb",
	"velero": "res://assets/models/naval/sloop_r02.glb",
	"fragata": "res://assets/models/naval/frigate_r02.glb",
	"galeon": "res://assets/models/naval/galleon_r02.glb",
}
const Lengths := {"balsa": 4.0, "velero": 9.8, "fragata": 16.4, "galeon": 21.6}
var folder := ""
var profile := 2
var quick := false
var gameplay := false
var failures := 0
var game: Node
var view: Camera3D

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Las capturas requieren una pantalla real o virtual.")
		quit(1)
		return
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--output="):
			folder = argument.trim_prefix("--output=")
		elif argument == "--gameplay":
			gameplay = true
		elif argument == "--quick":
			quick = true
		elif argument.begins_with("--profile="):
			profile = clampi(int(argument.trim_prefix("--profile=")), 0, 3)
	if folder.is_empty() or DirAccess.make_dir_recursive_absolute(folder) != OK:
		printerr("No se pudo abrir la carpeta de revisión.")
		quit(1)
		return
	game = Main.instantiate()
	root.add_child(game)
	game.graphics_profile = profile
	if gameplay:
		await capture_frame("01-menu", .25)
		game.start_world(41, {})
		await playthrough()
		quit(0 if failures == 0 else 1)
		return
	game.start_world(41, {})
	game.controls.hide()
	view = Camera3D.new()
	view.fov = 54
	view.far = 385
	game.stage.add_child(view)
	view.make_current()
	if quick:
		await shot("prueba-renderizador", Vector3(37.4,8.1,7.9), Vector3(22.0,3.7,-21.5), 56)
		quit(0 if failures == 0 else 1)
		return
	var player: CharacterBody3D = game.avatars[1]
	var actor: Node3D = player.model
	var hero := Vector3(19.0, game.island.height(19.0, 1.2), 1.2)
	player.position = hero + Vector3.UP*.05
	actor.rotation.y = 0
	await shot("01-personaje-frente", hero + Vector3(.20,1.36,-2.04), hero + Vector3.UP*1.04, 50)
	await shot("02-personaje-espalda", hero + Vector3(.26,1.47,2.03), hero + Vector3.UP*1.02, 50)
	await shot("00-puertas-de-ambar", Vector3(37.4,8.1,7.9), Vector3(22.0,3.7,-21.5), 57)
	await shot("03-costa", Vector3(24.6,4.4,6.9), Vector3(18.3,1.6,-10), 61)
	await shot("04-isla", Vector3(42.0,24.,29.0), Vector3(-8.0,4.,-6.0), 58)
	await shot("05-oceano-abierto", Vector3(100,5,-32), Vector3(204,0,-95), 59)
	await shot("06-templo-terrestre", Vector3(9.4,5.2,.6), Vector3(5,4.52,-6.4), 64)
	await shot("07-templo-sumergido", Vector3(38.7,-6.63,12.7), Vector3(42,-7.39,5), 59)
	await shot("08-arrecife", Vector3(50.8,-6.22,17.8), Vector3(45,-7.72,11.2), 63)
	await shot("09-criaturas", Vector3(46.1,-4.8,12.6), game.island.manta.position, 62)
	for vessel: String in Fleet:
		var asset := load(Fleet[vessel]) as PackedScene
		if asset == null:
			failures += 1
			continue
		var ship := asset.instantiate() as Node3D
		game.stage.add_child(ship)
		ship.position = Vector3(84, 1.25, -27)
		var size: float = Lengths[vessel]
		await shot("10-" + vessel, ship.position + Vector3(size*.81,size*.38,size*.73),
			ship.position + Vector3(0,size*.12,0), 49)
		if vessel == "galeon":
			ship.position.y = 7.5
			var lantern := OmniLight3D.new()
			lantern.position = Vector3(-.3,-.42,1.)
			lantern.light_color = Color("#efbd8e")
			lantern.light_energy = 2.0
			lantern.omni_range = 8.2
			ship.add_child(lantern)
			await shot("11-interior-galeon", ship.position + Vector3(.7,-.58,2.72),
				ship.position + Vector3(-.18,-.99,-2.87), 69)
		ship.queue_free()
		await process_frame
	player.position = game.raft.deck.position + Vector3(0,.22,.43)
	game.execute(1,"helm",Vector2i.ZERO)
	game.execute(1,"anchor",Vector2i.ZERO)
	game.camera.make_current()
	game.yaw = -PI/2.0
	game.pitch = -.28
	Input.action_press("forward")
	await create_timer(.85).timeout
	await RenderingServer.frame_post_draw
	var sailing := root.get_texture().get_image()
	if sailing == null or sailing.save_png(folder.path_join("12-navegacion-jugable.png")) != OK:
		failures += 1
	else:
		print("CAPTURE ", folder.path_join("12-navegacion-jugable.png"))
	Input.action_release("forward")
	quit(0 if failures == 0 else 1)

func playthrough() -> void:
	var player: CharacterBody3D = game.avatars[1]
	game.yaw = -.7
	game.pitch = -.19
	Input.action_press("forward")
	await capture_frame("02-exploracion-costera", .36)
	Input.action_release("forward")
	player.position = Vector3(5, game.island.height(5,-3.55)+.05, -3.55)
	game.yaw = 0.0
	await capture_frame("03-santuario-terrestre", .30)
	player.position = game.raft.deck.position + Vector3(-1.4,.18,1.65)
	game.yaw = -1.34
	game.action("editor")
	await capture_frame("04-construccion-modular", .30)
	game.action("editor")
	player.inventory.wood = 18
	for tier in [1,2]:
		for slot in 3:
			game.execute(1,"fit",Vector2i(slot,tier))
	game.action("yard")
	await capture_frame("05-astillero", .25)
	game.action("yard")
	game.execute(1,"helm",Vector2i.ZERO)
	game.execute(1,"anchor",Vector2i.ZERO)
	game.yaw = -PI*.5
	Input.action_press("forward")
	await capture_frame("06-navegacion", .95)
	Input.action_release("forward")
	game.execute(1,"helm",Vector2i.ZERO)
	player.position = Vector3(38.0,-5.4,13.2)
	game.yaw = -.42
	game.pitch = -.09
	await capture_frame("07-buceo-en-el-arrecife", .30)
	player.position = Vector3(42,-7.9,5.4)
	game.yaw = 0.
	game.pitch = -.03
	await capture_frame("08-santuario-sumergido", .27)
	var portrait := Vector3(19.0, game.island.height(19.0, 1.2), 1.2)
	player.position = portrait + Vector3.UP*.05
	player.model.rotation.y = 0
	game.controls.hide()
	view = Camera3D.new()
	game.stage.add_child(view)
	view.make_current()
	await shot("09-detalle-cartografa", portrait + Vector3(.31,1.54,-1.65),
		portrait + Vector3.UP*1.23, 46.0)

func capture_frame(label: String, hold: float) -> void:
	await create_timer(hold).timeout
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var path := folder.path_join(label + ".png")
	if image == null or image.save_png(path) != OK:
		failures += 1
	else:
		print("CAPTURE ", path)

func shot(label: String, eye: Vector3, target: Vector3, fov: float) -> void:
	view.position = eye
	view.look_at(target)
	view.fov = fov
	await create_timer(.22).timeout
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null:
		failures += 1
		return
	var path := folder.path_join(label + ".png")
	var result := image.save_png(path)
	if result != OK:
		failures += 1
	else:
		print("CAPTURE ", path)
