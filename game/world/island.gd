extends Node3D

const PALM := preload("res://assets/models/palm.glb")
const CORAL := preload("res://assets/models/coral.glb")
const FAN := preload("res://assets/models/sea_fan.glb")
const KELP := preload("res://assets/models/kelp.glb")
const BOULDER := preload("res://assets/models/shoreline_rock.glb")
const ARCH := preload("res://assets/models/stone_arch.glb")
const COAST_ARCH := preload("res://assets/models/limestone_bridge.glb")
const FISH := preload("res://assets/models/reef_fish.glb")
const DUNE := Color("#bca77e")
const GRASS := Color("#476944")
const ROCK := Color("#496563")
const TEMPLE := Color("#768f83")
const TERRAIN := preload("res://world/terrain.gdshader")
const MASONRY := preload("res://world/masonry.gdshader")

var seed_value: int
var noise := FastNoiseLite.new()
var ground_material := ShaderMaterial.new()
var masonry_finishes: Dictionary = {}
var school: Array[Node3D] = []
var pickups: Dictionary = {}
var gates: Dictionary = {}
var opened: Array = []
var taken: Array = []

func height(x: float, z: float) -> float:
	var shore := Vector2(x, z * .82).length()
	var outer := clampf((29.0 - shore) / 8.0, 0, 1)
	var inner := clampf((22.0 - shore) / 11.0, 0, 1)
	var ridge := exp(-Vector2(x + 9.0, (z + 8.0) * .8).length_squared() / 110.0)
	var natural := -9.0 + outer * 10.3 + inner * (1.0 + ridge * 6.0 + noise.get_noise_2d(x, z) * 2.4)
	var plaza_edge := maxf(absf(x - 5.0) - 4.8, absf(z + 9.25) - 6.1)
	return lerpf(3.12, natural, smoothstep(0.0, 3.0, plaza_edge))

func setup(world_seed: int) -> void:
	seed_value = world_seed
	noise.seed = world_seed
	noise.frequency = .115
	terrain()
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed
	for index in 34:
		var point := Vector3(rng.randf_range(-23, 18), 0, rng.randf_range(-25, 23))
		point.y = height(point.x, point.z)
		if point.y > .5 and Vector2(point.x - 5, point.z + 10).length() > 10.0:
			decorate(PALM, point, rng.randf_range(.68, 1.33), rng.randf() * TAU)
	for index in 13:
		var angle := index * TAU / 13.0 + rng.randf_range(-.12, .12)
		var radius := rng.randf_range(14.2, 24.0)
		var point := Vector3(cos(angle)*radius, 0, sin(angle)*radius / .82)
		if Vector2(point.x - 5, point.z + 10).length() > 9.0 and not (point.x > 13 and absf(point.z) < 7):
			point.y = height(point.x, point.z) - .32
			decorate(BOULDER, point, rng.randf_range(.65, 1.8), rng.randf() * TAU)
	var landmark := decorate(COAST_ARCH, Vector3(20.5, height(20.5, -11) - .42, -11), 2.12, -.49)
	if landmark is MeshInstance3D:
		landmark.create_trimesh_collision()
	for part: MeshInstance3D in landmark.find_children("*", "MeshInstance3D", true, false):
		part.create_trimesh_collision()
	reef_garden(rng)
	for index in 14:
		var fish := decorate(FISH, Vector3.ZERO, rng.randf_range(.32, .72), 0)
		school.append(fish)
	temple("land", Vector3(5, 3.15, -10))
	temple("sea", Vector3(42, -8.75, 2))
	add_resource("wood_beach", Vector3(20, height(20, 1) + .55, 1), "wood", Color("#b87841"))
	add_resource("wood_ruins", Vector3(1, height(1, -4) + .55, -4), "wood", Color("#b87841"))
	add_resource("reef", Vector3(37, -7.9, 9), "pearl", Color("#65f5ed"))

func reef_garden(rng: RandomNumberGenerator) -> void:
	# Leave the raised temple floor and its southern approach open.
	for focus: Vector2 in [Vector2(35, 11), Vector2(49, 9), Vector2(35, -4),
			Vector2(52, -5), Vector2(39, 14), Vector2(33, 4), Vector2(47, 16)]:
		var base := Vector3(focus.x, height(focus.x, focus.y) - .17, focus.y)
		decorate(BOULDER, base, rng.randf_range(.85, 1.65), rng.randf() * TAU)
		for index in 7:
			var angle := index * 2.39996 + rng.randf() * .42
			var spread := rng.randf_range(1.1, 3.2)
			var point := base + Vector3(cos(angle) * spread, 0, sin(angle) * spread)
			point.y = height(point.x, point.z)
			var model: PackedScene = [KELP, FAN, CORAL][index % 3]
			decorate(model, point, rng.randf_range(.47, 1.34), rng.randf() * TAU)
	for point: Vector3 in [Vector3(36.1, -8.83, 8.5), Vector3(38.4, -8.87, 9.4),
			Vector3(37.5, -8.89, 10.4)]:
		decorate(FAN, point, rng.randf_range(.72, 1.14), rng.randf() * TAU)

func light_seabed(time: float, daylight: float) -> void:
	ground_material.set_shader_parameter("wave_time", time)
	ground_material.set_shader_parameter("daylight", daylight)
	for index in school.size():
		var fish := school[index]
		var angle := time * (.36 + (index % 3) * .022) + index * .29
		var radial := 4.7 + float(index % 5) * .49
		fish.position = Vector3(40 + radial*cos(angle), -4.7 + sin(angle*2.0 + index) * 1.15,
			9.5 + radial*sin(angle))
		fish.rotation.y = -angle + .14 * sin(time * 5.3 + index)


func terrain() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in range(-68, 68):
		for x in range(-68, 68):
			var a := Vector3(x, height(x, z), z)
			var b := Vector3(x + 1, height(x + 1, z), z)
			var c := Vector3(x, height(x, z + 1), z + 1)
			var d := Vector3(x + 1, height(x + 1, z + 1), z + 1)
			for vertex: Vector3 in [a, b, c, b, d, c]:
				var sand := DUNE.darkened(clampf(-vertex.y * .047, 0, .49))
				var grass := GRASS.lerp(ROCK, smoothstep(4.5, 8.0, vertex.y))
				var color := sand.lerp(grass, smoothstep(.7, 2.6, vertex.y))
				surface.set_color(color.lightened(.09 * noise.get_noise_2d(vertex.x, vertex.z)))
				surface.add_vertex(vertex)
	surface.index()
	surface.generate_normals()
	var ground := MeshInstance3D.new()
	ground.mesh = surface.commit()
	ground_material.shader = TERRAIN
	ground.material_override = ground_material
	add_child(ground)
	ground.create_trimesh_collision()

func decorate(scene: PackedScene, point: Vector3, size: float, yaw: float) -> Node3D:
	var model := scene.instantiate() as Node3D
	add_child(model)
	model.position = point
	model.rotation.y = yaw
	model.scale = Vector3.ONE * size
	return model

func masonry(point: Vector3, size: Vector3, color: Color) -> StaticBody3D:
	var body := StaticBody3D.new()
	add_child(body)
	body.position = point
	var block := BoxMesh.new()
	block.size = size
	var model := MeshInstance3D.new()
	model.mesh = block
	if not masonry_finishes.has(color):
		var finish := ShaderMaterial.new()
		finish.shader = MASONRY
		finish.set_shader_parameter("base_tint", color)
		masonry_finishes[color] = finish
	model.material_override = masonry_finishes[color]
	body.add_child(model)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	return body

func temple(id: String, origin: Vector3) -> void:
	masonry(origin - Vector3(0, .25, 0), Vector3(9, .5, 11), TEMPLE)
	for side in [-1, 1]:
		for row in 6:
			masonry(origin + Vector3(side * 4.25, 1.3, 4.8 - row * 1.9),
				Vector3(.5, 2.6, 1.9), TEMPLE.lightened(.025 * (row % 3)))
		masonry(origin + Vector3(side * 2.9, 1.35, 5), Vector3(2.6, 2.7, .55), TEMPLE)
		masonry(origin + Vector3(side * 2.9, 1.35, .25), Vector3(2.6, 2.7, .55), TEMPLE)
	masonry(origin + Vector3(0, 1.35, -5), Vector3(9, 2.7, .55), TEMPLE)
	masonry(origin + Vector3(0, 2.95, -2.5), Vector3(9, .55, 5.5), ROCK)
	masonry(origin + Vector3(0, 2.95, 5), Vector3(9, .55, 1.25), ROCK)
	decorate(ARCH, origin + Vector3(0, 0, 5.32), 1.0, 0.0)
	decorate(ARCH, origin + Vector3(0, 0, .55), 1.0, 0.0)
	if id == "sea":
		decorate(FAN, origin + Vector3(-3.78, 2.65, -3.48), .81, 1.4)
		decorate(KELP, origin + Vector3(3.63, 2.64, -4.2), .67, 2.7)
	gates[id] = masonry(origin + Vector3(0, 1.35, .25), Vector3(3.2, 2.7, .48), Color("#32665f"))
	if id == "sea":
		for step in 3:
			masonry(origin + Vector3(0, -.15 - step * .23, 5.7 + step * .6),
				Vector3(2.8, .3, .61), TEMPLE)
	add_resource(id + "_relic", origin + Vector3(0, .85, -3.4), "relic", Color("#fbd485"))
	var lantern := OmniLight3D.new()
	lantern.light_color = Color("#a4f3cf") if id == "sea" else Color("#ffe0a0")
	lantern.light_energy = 1.2
	lantern.omni_range = 6.0
	add_child(lantern)
	lantern.position = origin + Vector3(0, 1.85, -2.65)

func add_resource(id: String, point: Vector3, kind: String, color: Color) -> void:
	var node := MeshInstance3D.new()
	var gem := PrismMesh.new()
	gem.size = Vector3(.5, .7, .55)
	node.mesh = gem
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = .6
	node.material_override = material
	add_child(node)
	node.position = point
	node.rotation.z = .23
	pickups[id] = {"node": node, "kind": kind}

func apply_progress(collected: Array, unlocked: Array) -> void:
	taken = collected.duplicate()
	opened = unlocked.duplicate()
	for id: String in pickups:
		pickups[id]["node"].visible = not taken.has(id)
	for id: String in gates:
		var gate: StaticBody3D = gates[id]
		gate.visible = not opened.has(id)
		gate.set_collision_layer_value(1, not opened.has(id))

func interact(point: Vector3) -> String:
	for id: String in gates:
		var gate: StaticBody3D = gates[id]
		if not opened.has(id) and point.distance_to(gate.position) < 3.0:
			opened.append(id)
			gate.hide()
			gate.set_collision_layer_value(1, false)
			return "gate"
	for id: String in pickups:
		var resource: Dictionary = pickups[id]
		var node: Node3D = resource["node"]
		if id.ends_with("_relic") and not opened.has(id.get_slice("_", 0)):
			continue
		if not taken.has(id) and point.distance_to(node.position) < 2.15:
			taken.append(id)
			node.hide()
			return resource["kind"]
	return ""
