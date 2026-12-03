extends Node3D

const PALM := preload("res://assets/models/palm.glb")
const CORAL := preload("res://assets/models/coral.glb")
const DUNE := Color("#cab681")
const GRASS := Color("#557e4a")
const ROCK := Color("#496563")
const TEMPLE := Color("#768f83")
const TERRAIN := preload("res://world/terrain.gdshader")

var seed_value: int
var noise := FastNoiseLite.new()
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
	for index in 28:
		var point := Vector3(rng.randf_range(31, 53), 0, rng.randf_range(-9, 13))
		point.y = height(point.x, point.z)
		decorate(CORAL, point, rng.randf_range(.45, 1.1), rng.randf() * TAU)
	temple("land", Vector3(5, 3.15, -10))
	temple("sea", Vector3(42, -8.75, 2))
	add_resource("wood_beach", Vector3(20, height(20, 1) + .55, 1), "wood", Color("#b87841"))
	add_resource("wood_ruins", Vector3(1, height(1, -4) + .55, -4), "wood", Color("#b87841"))
	add_resource("reef", Vector3(37, -7.9, 9), "pearl", Color("#65f5ed"))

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
	var material := ShaderMaterial.new()
	material.shader = TERRAIN
	ground.material_override = material
	add_child(ground)
	ground.create_trimesh_collision()

func decorate(scene: PackedScene, point: Vector3, size: float, yaw: float) -> void:
	var model := scene.instantiate() as Node3D
	add_child(model)
	model.position = point
	model.rotation.y = yaw
	model.scale = Vector3.ONE * size

func masonry(point: Vector3, size: Vector3, color: Color) -> StaticBody3D:
	var body := StaticBody3D.new()
	add_child(body)
	body.position = point
	var block := BoxMesh.new()
	block.size = size
	var model := MeshInstance3D.new()
	model.mesh = block
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	model.material_override = material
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
