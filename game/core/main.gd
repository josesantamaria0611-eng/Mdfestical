extends Node

const World := preload("res://world/island.gd")
const Water := preload("res://ocean/ocean.gd")
const Raft := preload("res://sailing/raft.gd")
const Explorer := preload("res://player/explorer.gd")
const Slot := preload("res://save_system/slot.gd")
const Network := preload("res://multiplayer/session.gd")
const FittingCatalog := preload("res://sailing/fitting_catalog.gd")
const NavalRange := preload("res://sailing/range_course.gd")
const Controls := preload("res://interface/controls.gd")
const Graphics := preload("res://interface/graphics_profile.gd")
const SKY_SHADER := preload("res://ocean/sky.gdshader")

var session := Network.new()
var menu: CanvasLayer
var status: Label
var seed_input: LineEdit
var address_input: LineEdit
var port_input: SpinBox
var stage: Node3D
var island: World
var ocean: Water
var raft: Raft
var naval_range: NavalRange
var yard_open := false
var camera: Camera3D
var environment: Environment
var sun: DirectionalLight3D
var sky_material: ShaderMaterial
var graphics_profile := 1
var exposure := 1.0
var input_received: Dictionary = {}
var controls: Controls
var avatars: Dictionary = {}
var networked := false
var dedicated := false
var editor := false
var clock := 0.0
var snapshot_time := 0.0
var yaw := -PI / 2
var pitch := -.38
## Segundos desde la última entrada de cámara; al timón la cámara vuelve a popa tras una pausa.
var look_rest := 0.0
var next_command_at: Dictionary = {}
var command_queue: Array[Dictionary] = []
var local_notice := ""

func _ready() -> void:
	get_window().title = "MDFESTICAL — R02"
	add_child(session)
	if OS.has_feature("android"):
		graphics_profile = 0
	var preferences := ConfigFile.new()
	if preferences.load("user://settings.cfg") == OK:
		graphics_profile = clampi(int(preferences.get_value("video", "profile", graphics_profile)), 0, 3)
		exposure = clampf(float(preferences.get_value("video", "exposure", 1.0)), .7, 1.4)
	multiplayer.peer_connected.connect(peer_joined)
	multiplayer.peer_disconnected.connect(peer_left)
	multiplayer.connection_failed.connect(network_failed)
	multiplayer.server_disconnected.connect(network_failed)
	bind_keys()
	show_menu("")
	if "--dedicated" in OS.get_cmdline_user_args():
		dedicated = true
		var port := Network.PORT
		for argument: String in OS.get_cmdline_user_args():
			if argument.begins_with("--port="):
				port = int(argument.trim_prefix("--port="))
		start_host(port, Slot.read(), 41)
		if not networked:
			get_tree().quit(1)

func bind_keys() -> void:
	var keys := {"forward": KEY_W, "back": KEY_S, "left": KEY_A, "right": KEY_D,
		"up": KEY_SPACE, "down": KEY_CTRL, "use": KEY_E, "helm": KEY_F,
		"anchor": KEY_H, "editor": KEY_B, "add": KEY_Q, "remove": KEY_R, "save": KEY_F5,
		"yard": KEY_J, "fire": KEY_G}
	for action: String in keys:
		InputMap.add_action(action)
		var event := InputEventKey.new()
		event.physical_keycode = keys[action]
		InputMap.action_add_event(action, event)
	var buttons := {"up": JOY_BUTTON_A, "down": JOY_BUTTON_B, "use": JOY_BUTTON_X,
		"helm": JOY_BUTTON_Y, "anchor": JOY_BUTTON_RIGHT_SHOULDER,
		"editor": JOY_BUTTON_LEFT_SHOULDER, "add": JOY_BUTTON_DPAD_UP,
		"remove": JOY_BUTTON_DPAD_DOWN, "save": JOY_BUTTON_BACK,
		"yard": JOY_BUTTON_RIGHT_STICK, "fire": JOY_BUTTON_LEFT_STICK}
	buttons["ui_cancel"] = JOY_BUTTON_START
	for action: String in buttons:
		var event := InputEventJoypadButton.new()
		event.button_index = buttons[action]
		InputMap.action_add_event(action, event)

func show_menu(message: String) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if is_instance_valid(menu):
		menu.queue_free()
	menu = CanvasLayer.new()
	add_child(menu)
	var backdrop := ColorRect.new()
	backdrop.color = Color("#102c30")
	menu.add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	menu.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 414
	column.add_theme_constant_override("separation", 9)
	center.add_child(column)
	var title := Label.new()
	title.text = "MDFESTICAL"
	title.add_theme_font_size_override("font_size", 54)
	column.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "R02  /  Ensenada de las Mareas"
	subtitle.modulate = Color("#a9d8c7")
	column.add_child(subtitle)
	seed_input = LineEdit.new()
	seed_input.placeholder_text = "Semilla del mundo"
	seed_input.text = "41"
	column.add_child(seed_input)
	menu_button(column, "Nueva partida", func() -> void: start_world(int(seed_input.text), {}))
	var load_button := menu_button(column, "Cargar partida", load_local)
	load_button.disabled = Slot.read().is_empty()
	var endpoint := HBoxContainer.new()
	column.add_child(endpoint)
	address_input = LineEdit.new()
	address_input.text = "127.0.0.1"
	address_input.placeholder_text = "Dirección del anfitrión"
	address_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	endpoint.add_child(address_input)
	port_input = SpinBox.new()
	port_input.min_value = 1024
	port_input.max_value = 65535
	port_input.value = Network.PORT
	endpoint.add_child(port_input)
	menu_button(column, "Alojar partida", func() -> void: start_host(int(port_input.value), Slot.read(), int(seed_input.text)))
	menu_button(column, "Unirse por dirección", join_host)
	var profile := OptionButton.new()
	for label: String in Graphics.LABELS:
		profile.add_item("Gráficos · " + label)
	profile.select(graphics_profile)
	profile.item_selected.connect(set_profile)
	column.add_child(profile)
	var exposure_label := Label.new()
	exposure_label.text = "Exposición"
	column.add_child(exposure_label)
	var exposure_control := HSlider.new()
	exposure_control.min_value = .7
	exposure_control.max_value = 1.4
	exposure_control.step = .05
	exposure_control.value = exposure
	exposure_control.value_changed.connect(set_exposure)
	column.add_child(exposure_control)
	status = Label.new()
	status.text = message
	column.add_child(status)

func menu_button(container: VBoxContainer, title: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size.y = 45
	container.add_child(button)
	button.pressed.connect(callback)
	return button

func set_profile(profile: int) -> void:
	graphics_profile = profile
	save_graphics()

func set_exposure(value: float) -> void:
	exposure = value
	save_graphics()

func save_graphics() -> void:
	var preferences := ConfigFile.new()
	preferences.set_value("video", "profile", graphics_profile)
	preferences.set_value("video", "exposure", exposure)
	if preferences.save("user://settings.cfg") != OK:
		status.text = "El perfil se aplicará durante esta sesión."

func load_local() -> void:
	var state := Slot.read()
	if state.is_empty():
		status.text = "La partida no está disponible."
		return
	start_world(state.seed, state)

func start_host(port: int, state: Dictionary, chosen_seed: int) -> void:
	var result := session.host(port)
	if result != OK:
		status.text = "No se pudo abrir el puerto UDP %d." % port
		push_error(status.text)
		return
	networked = true
	start_world(state.get("seed", chosen_seed), state)
	print("MDFESTICAL host UDP ", port)

func join_host() -> void:
	if networked:
		return
	var result := session.join(address_input.text.strip_edges(), int(port_input.value))
	if result != OK:
		status.text = "Dirección o puerto no disponible."
		return
	networked = true
	status.text = "Conectando…"

func start_world(world_seed: int, state: Dictionary) -> void:
	menu.hide()
	if not dedicated and not DisplayServer.is_touchscreen_available():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	clock = 0.0
	editor = false
	yard_open = false
	yaw = -PI / 2
	pitch = -.38
	local_notice = ""
	stage = Node3D.new()
	add_child(stage)
	var scenery := WorldEnvironment.new()
	environment = Environment.new()
	var sky := Sky.new()
	sky_material = ShaderMaterial.new()
	sky_material.shader = SKY_SHADER
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	sky.sky_material = sky_material
	environment.sky = sky
	environment.background_mode = Environment.BG_SKY
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#bce8ed")
	environment.ambient_light_energy = .68
	environment.fog_enabled = true
	environment.fog_light_color = Color("#a4d1d9")
	environment.fog_density = .003
	scenery.environment = environment
	stage.add_child(scenery)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -34, 0)
	sun.light_color = Color("#ffd8a6")
	sun.light_energy = 1.18
	stage.add_child(sun)
	island = World.new()
	island.decorative_density = graphics_profile
	stage.add_child(island)
	island.setup(world_seed)
	ocean = Water.new()
	ocean.subdivisions = Graphics.OCEAN_GRID[graphics_profile]
	ocean.refract = Graphics.advanced() and graphics_profile >= 2
	stage.add_child(ocean)
	raft = Raft.new()
	stage.add_child(raft)
	raft.deck.position = Vector3(29, .38, 1)
	raft.deck.rotation.y = -PI / 2
	naval_range = NavalRange.new()
	stage.add_child(naval_range)
	if not dedicated:
		camera = Camera3D.new()
		camera.fov = 66
		camera.current = true
		stage.add_child(camera)
		controls = Controls.new()
		controls.command = action
		controls.select_fitting = select_fitting
		stage.add_child(controls)
	Graphics.apply(environment, sun, camera, get_viewport() if not dedicated else null, graphics_profile, exposure)
	if multiplayer.is_server() and not dedicated:
		ensure_avatar(1).position = spawn_point()
	if not state.is_empty():
		apply_world(state.world)
		if avatars.has(1):
			avatars[1].position = state.position
			avatars[1].inventory = state.inventory

func spawn_point() -> Vector3:
	return Vector3(19, island.height(19, 0) + .15, 0)

func ensure_avatar(id: int) -> Explorer:
	if not avatars.has(id):
		var player := Explorer.new()
		stage.add_child(player)
		player.position = spawn_point() + Vector3(0, 0, float(avatars.size()) * .9)
		avatars[id] = player
	return avatars[id]

func peer_joined(id: int) -> void:
	if not multiplayer.is_server() or not is_instance_valid(stage):
		return
	ensure_avatar(id)
	initialize_client.rpc_id(id, island.seed_value)

func peer_left(id: int) -> void:
	if avatars.has(id):
		avatars[id].queue_free()
		avatars.erase(id)
	next_command_at.erase(id)
	input_received.erase(id)
	if is_instance_valid(raft) and raft.pilot == id:
		raft.pilot = 0
		raft.anchor = true

func network_failed() -> void:
	return_to_menu("La conexión se cerró.")

func return_to_menu(message: String) -> void:
	networked = false
	session.stop()
	avatars.clear()
	next_command_at.clear()
	input_received.clear()
	command_queue.clear()
	if is_instance_valid(stage):
		stage.queue_free()
		stage = null
	show_menu(message)

@rpc("authority", "call_remote", "reliable")
func initialize_client(world_seed: int) -> void:
	if not is_instance_valid(stage):
		start_world(world_seed, {})

@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func submit_input(move: Vector2, look: float, vertical: float) -> void:
	if multiplayer.is_server():
		var sender := multiplayer.get_remote_sender_id()
		input_received[sender] = Time.get_ticks_msec()
		set_input(sender, move, look, vertical)

func set_input(id: int, move: Vector2, look: float, vertical: float) -> void:
	if not avatars.has(id) or not move.is_finite() or not is_finite(look) or not is_finite(vertical):
		return
	var player: Explorer = avatars[id]
	player.wish = move.limit_length()
	player.yaw = wrapf(look, -PI, PI)
	player.rise = clampf(vertical, -1.0, 1.0)

@rpc("any_peer", "call_remote", "reliable")
func submit_command(command: String, cell: Vector2i) -> void:
	if multiplayer.is_server():
		var id := multiplayer.get_remote_sender_id()
		var now := Time.get_ticks_msec()
		if now >= int(next_command_at.get(id, 0)):
			next_command_at[id] = now + 150
			command_queue.append({"id": id, "command": command, "cell": cell})

func world_state() -> Dictionary:
	return {"raft": raft.deck.transform, "plan": raft.plan(), "anchor": raft.anchor,
		"pilot": raft.pilot, "taken": island.taken, "opened": island.opened,
		"fittings": raft.fit_state(), "range": naval_range.state(), "steering": raft.steering}

func apply_world(state: Dictionary) -> void:
	raft.deck.transform = state.raft
	raft.apply_plan(state.plan)
	raft.apply_fittings(state.get("fittings", FittingCatalog.BASIC))
	naval_range.apply_state(state.get("range", {}))
	raft.anchor = state.anchor
	raft.steering = clampf(float(state.get("steering", 0.0)), -1.0, 1.0)
	raft.pilot = state.get("pilot", 0) if not multiplayer.is_server() else 0
	island.apply_progress(state.taken, state.opened)

@rpc("authority", "call_remote", "unreliable_ordered", 2)
func snapshot(time: float, state: Dictionary, players: Dictionary) -> void:
	if not is_instance_valid(stage):
		return
	clock = time
	apply_world(state)
	for id: int in players:
		var player := ensure_avatar(id)
		var data: Array = players[id]
		player.position = data[0]
		player.model.rotation.y = data[1]
		player.oxygen = data[2]
		player.health = data[3]
		player.inventory = data[4]
		player.message = data[5]
		player.airborne = data[6] if data.size() > 6 else false
	for id: int in avatars.keys():
		if not players.has(id):
			peer_left(id)

func send_snapshot() -> void:
	var players := {}
	for id: int in avatars:
		var player: Explorer = avatars[id]
		players[id] = [player.position, player.model.rotation.y, player.oxygen,
			player.health, player.inventory, player.message, player.airborne]
	snapshot.rpc(clock, world_state(), players)

func _physics_process(delta: float) -> void:
	if not is_instance_valid(stage):
		return
	clock += delta
	ocean.advance(clock)
	naval_range.animate_buoys(ocean, clock)
	var id := multiplayer.get_unique_id()
	if not dedicated:
		var motion := Input.get_vector("left", "right", "forward", "back")
		motion += controls.move_vector + stick_vector(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y)
		var vertical := Input.get_axis("down", "up") + float(controls.up) - float(controls.down)
		var look := controls.look_delta * .005 + stick_vector(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y) * delta * 2.1
		controls.look_delta = Vector2.ZERO
		if yard_open:
			motion = Vector2.ZERO
			vertical = 0
		else:
			look_at_input(look)
		if multiplayer.is_server():
			set_input(id, motion, yaw, vertical)
		else:
			submit_input.rpc_id(1, motion, yaw, vertical)
	if multiplayer.is_server():
		for entry: Dictionary in command_queue:
			execute(entry.id, entry.command, entry.cell)
		command_queue.clear()
		if networked:
			var now := Time.get_ticks_msec()
			for peer: int in input_received:
				if now - int(input_received[peer]) > 650 and avatars.has(peer):
					avatars[peer].wish = Vector2.ZERO
					avatars[peer].rise = 0.0
		var pilot_motion := Vector2.ZERO
		if avatars.has(raft.pilot):
			pilot_motion = avatars[raft.pilot].wish
		raft.sail(delta, ocean, island, pilot_motion)
		if naval_range.simulate(delta, island) and avatars.has(raft.pilot):
			avatars[raft.pilot].message = "Impacto en el campo de pruebas."
		for player_id: int in avatars:
			var player: Explorer = avatars[player_id]
			if player_id == raft.pilot:
				player.position = raft.deck.to_global(Raft.HELM_STAND)
				player.model.rotation.y = raft.deck.rotation.y
				player.velocity = Vector3.ZERO
			else:
				player.travel(delta, ocean.height_at(player.position), spawn_point())
		if networked:
			snapshot_time += delta
			if snapshot_time >= .065:
				snapshot_time = 0
				send_snapshot()

func stick_vector(horizontal: JoyAxis, vertical: JoyAxis) -> Vector2:
	var devices := Input.get_connected_joypads()
	if devices.is_empty():
		return Vector2.ZERO
	var value := Vector2(Input.get_joy_axis(devices[0], horizontal), Input.get_joy_axis(devices[0], vertical))
	return value if value.length_squared() > .045 else Vector2.ZERO

func look_at_input(delta: Vector2) -> void:
	if delta.length_squared() > 1e-8:
		look_rest = 0.0
	yaw = wrapf(yaw - delta.x, -PI, PI)
	pitch = clampf(pitch - delta.y, -1.13, .56)

func _unhandled_input(event: InputEvent) -> void:
	if not is_instance_valid(stage) or dedicated:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look_at_input(event.relative * .0032)
	if event.is_action_pressed("ui_cancel"):
		action("yard" if yard_open else "exit")
		return
	for command: String in ["use", "helm", "anchor", "editor", "add", "remove", "save", "yard", "fire"]:
		if event.is_action_pressed(command):
			action(command)

func target_cell(player: Explorer) -> Vector2i:
	var direction := Vector3.FORWARD.rotated(Vector3.UP, yaw)
	var point := raft.deck.to_local(player.position + direction * 2.1)
	return Vector2i(roundi(point.x / Raft.STEP), roundi(point.z / Raft.STEP))

func action(command: String) -> void:
	if command == "exit":
		return_to_menu("")
		return
	if command == "yard":
		yard_open = not yard_open
		controls.fitting_panel.visible = yard_open
		if not controls.touch_enabled:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if yard_open else Input.MOUSE_MODE_CAPTURED
		if yard_open and avatars.has(multiplayer.get_unique_id()):
			refresh_yard(avatars[multiplayer.get_unique_id()])
			var close: Button = controls.fitting_panel.find_children("*", "Button", true, false).back()
			close.grab_focus()
		return
	if command == "editor":
		editor = not editor
		return
	var id := multiplayer.get_unique_id()
	if not avatars.has(id):
		return
	if command in ["add", "remove"] and not editor:
		return
	if command == "save" and not multiplayer.is_server():
		local_notice = "El anfitrión administra el guardado."
		return
	queue_order(command, target_cell(avatars[id]))

func select_fitting(slot: int, tier: int) -> void:
	queue_order("fit", Vector2i(slot, tier))

func queue_order(command: String, cell: Vector2i) -> void:
	var id := multiplayer.get_unique_id()
	if not avatars.has(id):
		return
	if multiplayer.is_server():
		command_queue.append({"id": id, "command": command, "cell": cell})
	else:
		submit_command.rpc_id(1, command, cell)

func can_fit(player: Explorer) -> bool:
	return raft.anchor and player.position.distance_to(raft.deck.position) <= 5.0

func refresh_yard(player: Explorer) -> void:
	controls.fitting_panel.refresh(raft.equipped, raft.owned, player.inventory.wood, can_fit(player))

func fit(player: Explorer, slot: int, tier: int) -> void:
	if slot < 0 or slot >= 3 or tier < 0 or tier > 2:
		return
	if not can_fit(player):
		player.message = "Fondea la balsa y acércate al casco."
		return
	var equipped := raft.equipped
	var owned := raft.owned
	if equipped[slot] == tier:
		return
	if tier > owned[slot] + 1:
		player.message = "Fabrica el nivel anterior."
		return
	if tier > owned[slot]:
		var cost: int = FittingCatalog.COST[slot][tier]
		if player.inventory.wood < cost:
			player.message = "Faltan %d piezas de cedro." % (cost - player.inventory.wood)
			return
		player.inventory.wood -= cost
		owned[slot] = tier
	equipped[slot] = tier
	raft.apply_fittings([equipped, owned])
	player.message = "%s instalado." % FittingCatalog.NAMES[slot][tier]

func execute(id: int, command: String, cell: Vector2i) -> void:
	if not avatars.has(id):
		return
	var player: Explorer = avatars[id]
	player.message = ""
	match command:
		"fit":
			fit(player, cell.x, cell.y)
		"fire":
			if raft.pilot != id:
				player.message = "Toma el timón para usar el cañón."
			elif raft.equipped.z == 0:
				player.message = "Instala un cañón de bruma en el astillero."
			elif naval_range.launch(raft.deck.global_transform, raft.equipped.z):
				player.message = "Pulso de bruma lanzado."
			else:
				player.message = "El emisor está recargando."
		"use":
			var outcome := island.interact(player.position + Vector3.UP * .7)
			if not outcome.is_empty():
				player.model.gesture = .75
			match outcome:
				"wood":
					player.inventory.wood += 3
					player.message = "Recogiste 3 piezas de cedro."
				"supplies":
					player.inventory.wood += 10
					player.message = "Recogiste 10 piezas de cedro del astillero."
				"pearl":
					player.inventory.pearl += 1
					player.message = "Encontraste una perla de marea."
				"relic":
					player.inventory.relic += 1
					player.message = "Recuperaste un sello antiguo."
				"gate":
					player.message = "Abriste la cámara del templo."
		"helm":
			if raft.pilot == id:
				raft.pilot = 0
				raft.anchor = true
				player.position = raft.deck.to_global(Vector3(1.65, .35, 0))
			elif raft.pilot == 0 and player.position.distance_to(raft.deck.position) <= 4.0:
				raft.pilot = id
				player.position = raft.deck.to_global(Raft.HELM_STAND)
		"anchor":
			if raft.pilot == id:
				raft.anchor = not raft.anchor
		"add", "remove":
			if absi(cell.x) > Raft.BOUND or absi(cell.y) > Raft.BOUND:
				return
			var build_origin := raft.deck.global_position if raft.pilot == id else player.global_position
			if not raft.anchor or build_origin.distance_to(raft.deck.to_global(raft.local_cell(cell))) > 4.4:
				player.message = "Fondea la balsa y acércate a la pieza."
				return
			if command == "add" and player.inventory.wood > 0 and raft.can_install(cell):
				raft.install(cell)
				player.inventory.wood -= 1
				player.message = "Tablones instalados."
			elif command == "remove" and raft.remove(cell):
				player.inventory.wood += 1
				player.message = "Tablones recuperados."
			else:
				player.message = "Busca un borde unido a la quilla y revisa el cedro."
		"save":
			if id == 1:
				var saved_world := world_state()
				saved_world.pilot = 0
				saved_world.anchor = true
				saved_world.range.shot = null
				var result := Slot.write({"seed": island.seed_value, "position": player.position,
					"inventory": player.inventory, "world": saved_world})
				player.message = "Bitácora guardada." if result == OK else "No se pudo guardar."

func _process(delta: float) -> void:
	if not is_instance_valid(stage) or dedicated or not avatars.has(multiplayer.get_unique_id()):
		return
	var day_phase := fmod(clock / 420.0 + .377, 1.0)
	var daylight := smoothstep(-.14, .25, sin(day_phase * TAU))
	sun.rotation_degrees.x = -sin(day_phase * TAU) * 65.0
	sun.rotation_degrees.y = day_phase * 360.0 - 195.0
	sun.light_energy = lerpf(.14, 1.17, daylight)
	sun.light_color = Color("#738db4").lerp(Color("#ffd8a6"), daylight)
	sky_material.set_shader_parameter("daylight", daylight)
	sky_material.set_shader_parameter("wave_time", clock)
	ocean.water_material.set_shader_parameter("daylight", daylight)
	ocean.water_material.set_shader_parameter("sun_direction", sun.global_basis.z)
	island.light_seabed(clock, daylight)
	environment.ambient_light_energy = lerpf(.19, .36, daylight)
	var id := multiplayer.get_unique_id()
	var player: Explorer = avatars[id]
	if yard_open:
		refresh_yard(player)
	for peer_id: int in avatars:
		var avatar: Explorer = avatars[peer_id]
		avatar.model.present(delta, avatar.position, ocean.height_at(avatar.position), raft.pilot == peer_id, avatar.rise, avatar.airborne)
	var piloting := raft.pilot == id
	var bow := -raft.deck.global_basis.z
	var focus := player.position + Vector3.UP * (1.05 if player.position.y < -.85 else 1.30)
	if piloting:
		focus += bow*1.79
		focus.y += .14
		look_rest += delta
		if look_rest > 1.4 and not yard_open:
			yaw = lerp_angle(yaw, raft.deck.rotation.y, 1.0 - exp(-delta * 1.3))
	camera.fov = lerpf(camera.fov, 57.0 if piloting else (62.0 if player.position.y < -.85 else 66.0),
		minf(delta * 3.0, 1.0))
	var reverse := Vector3(0, -sin(pitch), cos(pitch)).rotated(Vector3.UP, yaw)
	var reach := 6.2 + clampf(absf(raft.speed) * .22, 0.0, 1.5)
	var desired := focus + reverse * (reach if piloting else (4.6 if player.position.y > -.6 else 2.8))
	if piloting:
		desired += Vector3.RIGHT.rotated(Vector3.UP, yaw) * 2.55 + Vector3.UP * .26
	var ray := PhysicsRayQueryParameters3D.create(focus, desired)
	ray.exclude = [player.get_rid()]
	var obstacle := stage.get_world_3d().direct_space_state.intersect_ray(ray)
	var placed: Vector3 = desired if obstacle.is_empty() else obstacle.position.lerp(focus, .12)
	# Al timón se amortigua el cabeceo de la balsa para que el horizonte no tiemble.
	if piloting and camera.position.distance_to(placed) < 3.0:
		camera.position = camera.position.lerp(placed, 1.0 - exp(-delta * 7.0))
	else:
		camera.position = placed
	if camera.position.distance_squared_to(focus) > .001:
		camera.look_at(focus)
	var eye := get_viewport().get_camera_3d().global_position
	var underwater := eye.y < ocean.height_at(eye)
	var depth := maxf(0.0, ocean.height_at(eye) - eye.y)
	environment.fog_density = (Graphics.SUBMERGED_RANGE[graphics_profile] + depth * .0034) if underwater else .0021
	environment.fog_sky_affect = 1.0 if underwater else .10
	environment.fog_light_color = Color("#31a4b1").lerp(Color("#173450"), clampf(depth / 14.0, 0, 1)) if underwater else Color("#a4d1d9")
	ocean.show_wake(raft.deck.global_transform, raft.speed)
	raft.animate_canvas(clock)
	var cell := target_cell(player)
	raft.ghost.visible = editor and player.position.distance_to(raft.deck.position) < 10.0
	raft.ghost.position = raft.local_cell(cell) + Vector3.UP * .18
	var mode := "A pie"
	if editor:
		mode = "Astillero"
	elif raft.pilot == id:
		mode = "Timón · " + ("Fondeado" if raft.anchor else "En marcha")
	elif player.position.y < -.55:
		mode = "Buceo"
	var orientation: float = raft.deck.rotation.y if raft.pilot == id else yaw
	var heading := fposmod(rad_to_deg(-orientation), 360.0)
	var cardinal: String = ["N", "NE", "E", "SE", "S", "SO", "O", "NO"][roundi(heading / 45.0) % 8]
	controls.hud.text = "%s  ·  %s %03d°  ·  Salud %d  ·  Aire %d\nCedro %d   Perlas %d   Sellos %d   ·   Prof. %.1f m" % [
		mode, cardinal, int(heading), player.health, player.oxygen, player.inventory.wood,
		player.inventory.pearl, player.inventory.relic, maxf(0, -player.position.y)]
	var guide := "E usar  ·  F timón  ·  H ancla  ·  B/Q/R construir  ·  J astillero  ·  G bruma  ·  F5 guardar"
	if controls.touch_enabled:
		guide = "Arrastra a la derecha para mirar."
	elif raft.pilot != id:
		guide += "\nWASD moverse  ·  Espacio/Ctrl nadar  ·  Esc menú"
	var prompt := player.message
	if prompt.is_empty():
		prompt = "Balsa al este. Templo en la colina. Arrecife mar adentro."
	if not local_notice.is_empty():
		prompt = local_notice
	controls.note.text = prompt + "\n" + guide
