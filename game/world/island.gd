extends Node3D

const WORKSHOP := preload("res://assets/models/naval/dock_pavilion_r02.glb")
const SLIPWAY := preload("res://assets/models/naval/shipyard_slipway_r02.glb")
const BENCH := preload("res://assets/models/naval/shipyard_bench_r02.glb")
const LUMBER := preload("res://assets/models/naval/shipyard_lumber_r02.glb")
const SAWHORSE := preload("res://assets/models/naval/shipyard_sawhorse_r02.glb")
const RIGGING := preload("res://assets/models/naval/shipyard_rigging_r02.glb")
## Centro del astillero en tierra; la vegetación generada deja libre este patio.
const YARD_CENTER := Vector2(18.0, 9.6)
const YARD_RADIUS := 4.3
const STACK := preload("res://assets/models/amber_stacks_r02.glb")
const SALTWIND := preload("res://assets/models/saltwind_tree_r02.glb")
const SCRUB := preload("res://assets/models/jade_scrub_r02.glb")
const EMBER := preload("res://assets/models/ember_ledge_r02.glb")
const PALM := preload("res://assets/models/palm.glb")
const CORAL := preload("res://assets/models/coral.glb")
const FAN := preload("res://assets/models/sea_fan.glb")
const KELP := preload("res://assets/models/kelp_r02.glb")
const BLOOM := preload("res://assets/models/tide_bloom_r02.glb")
const SPONGE := preload("res://assets/models/tube_sponge_r02.glb")
const MANTA := preload("res://assets/models/manta_r02.glb")
const COLUMN := preload("res://assets/models/temple_column_r02.glb")
const RELIEF := preload("res://assets/models/temple_relief_r02.glb")
const KELP_SHADER := preload("res://world/kelp.gdshader")
const RELIEF_SHADER := preload("res://world/tide_relief.gdshader")
const ROCK_SHADER := preload("res://world/rock.gdshader")
const BOULDER := preload("res://assets/models/shoreline_rock.glb")
const ARCH := preload("res://assets/models/stone_arch.glb")
const COAST_ARCH := preload("res://assets/models/limestone_bridge.glb")
const FISH := preload("res://assets/models/tropical_fish_r02.glb")
const DUNE := Color("#c7b78d")
const GRASS := Color("#4a7850")
const ROCK := Color("#49706a")
const TEMPLE := Color("#779287")
const TERRAIN := preload("res://world/terrain.gdshader")
const MASONRY := preload("res://world/masonry.gdshader")
const PickupVisual := preload("res://world/pickup_visual.gd")

var seed_value: int
var noise := FastNoiseLite.new()
var ground_material := ShaderMaterial.new()
var kelp_material := ShaderMaterial.new()
var rock_material := ShaderMaterial.new()
var relief_material := ShaderMaterial.new()
var manta: Node3D
var decorative_density := 1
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
	var inland := exp(-Vector2((x+14.0)*.72, z+10.0).length_squared()/67.0)
	var strata := noise.get_noise_2d(x*1.8, z*.78)*1.7 + absf(noise.get_noise_2d(x*.51,z*.8))*2.05
	var deep_drop := smoothstep(46.0,87.0,shore)*15.0
	var natural := -9.0 + outer*10.3 + inner*(1.0+ridge*5.8+noise.get_noise_2d(x,z)*2.4+
		inland*(8.7+strata)) - deep_drop
	var plaza_edge := maxf(absf(x - 5.0) - 4.8, absf(z + 9.25) - 6.1)
	return lerpf(3.12, natural, smoothstep(0.0, 3.0, plaza_edge))

func setup(world_seed: int) -> void:
	seed_value = world_seed
	noise.seed = world_seed
	noise.frequency = .115
	terrain()
	kelp_material.shader = KELP_SHADER
	rock_material.shader = ROCK_SHADER
	relief_material.shader = RELIEF_SHADER
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed
	var palms: Array[Transform3D] = []
	for index in (36 + decorative_density * 8):
		var point := Vector3(rng.randf_range(-23, 18), 0, rng.randf_range(-25, 23))
		point.y = height(point.x, point.z)
		var ground_slope := Vector2(height(point.x+.65, point.z)-point.y, height(point.x,point.z+.65)-point.y).length()
		var moisture := noise.get_noise_2d(point.x*.32+325,point.z*.32)
		if point.y > .68 and point.y < 7.5 and ground_slope < .68 and moisture > -.43 				and Vector2(point.x - 5, point.z + 10).length() > 10.0 				and not (point.x > 14 and absf(point.z) < 5) and not in_yard(point):
			var scale := rng.randf_range(.68, 1.33)
			var angle := rng.randf() * TAU
			palms.append(Transform3D(Basis(Vector3.UP, angle).scaled(Vector3.ONE * scale), point))
	plant_instances(PALM, palms)
	dress_amber_shore(rng)
	for focus: Vector2 in [Vector2(17.4,-4),Vector2(20.1,-6.2),Vector2(16.6,-10.4),
			Vector2(9.2,-3.15),Vector2(1.05,-4.05),Vector2(-7,-14),Vector2(-14,-6),Vector2(-12,3)]:
		decorate(BLOOM, Vector3(focus.x,height(focus.x,focus.y)-.09,focus.y),
			rng.randf_range(.67,1.19),rng.randf()*TAU)
	for index in 13:
		var angle := index * TAU / 13.0 + rng.randf_range(-.12, .12)
		var radius := rng.randf_range(14.2, 24.0)
		var point := Vector3(cos(angle)*radius, 0, sin(angle)*radius / .82)
		if Vector2(point.x - 5, point.z + 10).length() > 9.0 and not (point.x > 13 and absf(point.z) < 7) and not in_yard(point):
			point.y = height(point.x, point.z) - .32
			decorate(BOULDER, point, rng.randf_range(.65, 1.8), rng.randf() * TAU)
	var landmark := decorate(COAST_ARCH, Vector3(20.5, height(20.5, -11) - .42, -11), 2.12, -.49)
	if landmark is MeshInstance3D:
		landmark.create_trimesh_collision()
	for part: MeshInstance3D in landmark.find_children("*", "MeshInstance3D", true, false):
		part.create_trimesh_collision()
	reef_garden(rng)
	suspended_sediment()
	for index in (10 + decorative_density * 5):
		var fish := decorate(FISH, Vector3.ZERO, rng.randf_range(.32, .72), 0)
		school.append(fish)
		swim_loop(fish, .55 + rng.randf()*.65)
	manta = decorate(MANTA, Vector3(43,-4,11), .93, 0)
	swim_loop(manta, .71)
	var shop := decorate(WORKSHOP, Vector3(23.0,.50,6.2), 1.0, -PI/2.0)
	for side in [-1, 1]:
		var lamp := OmniLight3D.new()
		lamp.light_color = Color("#ffad67")
		lamp.light_energy = .87
		lamp.omni_range = 4.7
		shop.add_child(lamp)
		lamp.position = Vector3(side*.92,2.34,.68)
	build_shipyard()
	add_resource("yard_cedar", Vector3(15.6,height(15.6,11.6)+.78,11.6), "supplies", Color("#caab76"))
	temple("land", Vector3(5, 3.15, -10))
	temple("sea", Vector3(42, -8.75, 2))
	add_resource("wood_beach", Vector3(20, height(20, 1) + .55, 1), "wood", Color("#b87841"))
	add_resource("wood_ruins", Vector3(1, height(1, -4) + .55, -4), "wood", Color("#b87841"))
	add_resource("reef", Vector3(37, -7.9, 9), "pearl", Color("#65f5ed"))

func dress_amber_shore(rng: RandomNumberGenerator) -> void:
	for entry: Vector4 in [Vector4(26,-.38,-22,1.37), Vector4(35,-.91,-24.6,1.24),
			Vector4(41,-1.2,-32,1.75),Vector4(17,-.98,-30,1.59),Vector4(-8,.72,-23,1.23),
			Vector4(-23,.48,-20,1.41), Vector4(-30,-.7,-9,1.47)]:
		var stack := decorate(STACK, Vector3(entry.x,entry.y,entry.z),entry.w,rng.randf()*TAU)
		for ledge: MeshInstance3D in stack.find_children("*", "MeshInstance3D", true, false):
			ledge.create_trimesh_collision()
	for focus: Vector2 in [Vector2(17,-8),Vector2(13,-15),Vector2(-7,-15),Vector2(-10,-3),
			Vector2(9,5.8),Vector2(-17,0),Vector2(14.2,14.6),Vector2(-1.1,8.2)]:
		decorate(SALTWIND,Vector3(focus.x,height(focus.x,focus.y)-.29,focus.y),
			rng.randf_range(.91,1.36),rng.randf()*TAU)
	var brushes: Array[Transform3D] = []
	for cluster: Vector2 in [Vector2(20,-10),Vector2(15.4,-5.4), Vector2(13.0,4.6),
			Vector2(1,-4.3),Vector2(-7,-6.4),Vector2(10,11.0),Vector2(12.6,9.4)]:
		for index in (6 + decorative_density * 4):
			var heading := index * 2.39996 + rng.randf()*.75
			var offset := Vector2(cos(heading),sin(heading))*rng.randf_range(.35,3.5)
			var site := cluster+offset
			var elevation := height(site.x,site.y)
			if elevation < .22:
				continue
			var scale := rng.randf_range(.65,1.49)
			brushes.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*scale),
				Vector3(site.x,elevation-.08,site.y)))
	plant_instances(SCRUB,brushes)
	for cluster: Vector3 in [Vector3(24,1.7,-20),Vector3(25.1,3.8,-20.6),
			Vector3(27.1,5.3,-22.4),Vector3(27.1,1.15,-18.1),Vector3(34.7,4.69,-23.4),
			Vector3(36.1,1.63,-20.8),Vector3(37.5,3.2,-24.8),Vector3(18.1,2.4,-28.8),
			Vector3(36,-8.93,12),Vector3(44,-8.64,10),Vector3(49,-8.9,7.4)]:
		decorate(EMBER,cluster,rng.randf_range(.96,1.83),rng.randf()*TAU)

func plant_instances(specimen: PackedScene, placements: Array[Transform3D]) -> void:
	if placements.is_empty():
		return
	var source := specimen.instantiate() as Node3D
	add_child(source)
	var localize := source.global_transform.affine_inverse()
	for part: MeshInstance3D in source.find_children("*", "MeshInstance3D", true, false):
		var layout := MultiMesh.new()
		layout.transform_format = MultiMesh.TRANSFORM_3D
		layout.mesh = part.mesh
		layout.instance_count = placements.size()
		var component := localize * part.global_transform
		for index in placements.size():
			layout.set_instance_transform(index, placements[index] * component)
		var grove := MultiMeshInstance3D.new()
		grove.multimesh = layout
		add_child(grove)
	remove_child(source)
	source.free()

func reef_garden(rng: RandomNumberGenerator) -> void:
	# Leave the raised temple floor and its southern approach open.
	for focus: Vector2 in [Vector2(35, 11), Vector2(49, 9), Vector2(35, -4),
			Vector2(52, -5), Vector2(39, 14), Vector2(33, 4), Vector2(47, 16)]:
		var base := Vector3(focus.x, height(focus.x, focus.y) - .17, focus.y)
		decorate(BOULDER, base, rng.randf_range(.85, 1.65), rng.randf() * TAU)
		for index in (6 + decorative_density * 2):
			var angle := index * 2.39996 + rng.randf() * .42
			var spread := rng.randf_range(1.1, 3.2)
			var point := base + Vector3(cos(angle) * spread, 0, sin(angle) * spread)
			point.y = height(point.x, point.z)
			var model: PackedScene = [KELP, FAN, CORAL, SPONGE][index % 4]
			decorate(model, point, rng.randf_range(.47, 1.34), rng.randf() * TAU)
	for point: Vector3 in [Vector3(36.1, -8.83, 8.5), Vector3(38.4, -8.87, 9.4),
			Vector3(37.5, -8.89, 10.4)]:
		decorate(FAN, point, rng.randf_range(.72, 1.14), rng.randf() * TAU)

func suspended_sediment() -> void:
	var sediment := CPUParticles3D.new()
	sediment.amount = 38 + decorative_density * 34
	sediment.lifetime = 19.0
	sediment.preprocess = 12.0
	sediment.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	sediment.emission_box_extents = Vector3(10.4, 2.38, 9.7)
	sediment.gravity = Vector3.ZERO
	sediment.direction = Vector3(.8,.17,.35).normalized()
	sediment.spread = 38.0
	sediment.initial_velocity_min = .06
	sediment.initial_velocity_max = .17
	sediment.scale_amount_min = .31
	sediment.scale_amount_max = 1.0
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(.31,.52,.51,.45)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var mote := SphereMesh.new()
	mote.radial_segments = 4
	mote.rings = 2
	mote.radius = .023
	mote.height = .046
	mote.material = material
	sediment.mesh = mote
	add_child(sediment)
	sediment.position = Vector3(42,-5.6,8)

func light_seabed(time: float, daylight: float) -> void:
	ground_material.set_shader_parameter("wave_time", time)
	ground_material.set_shader_parameter("daylight", daylight)
	kelp_material.set_shader_parameter("wave_time", time)
	relief_material.set_shader_parameter("wave_time", time)
	var circle := time*.19
	manta.position = Vector3(46+7.*cos(circle), -4.1+.75*sin(circle*1.14), 12+5.5*sin(circle))
	manta.rotation.y = -circle
	for index in school.size():
		var fish := school[index]
		var angle := time * (.36 + (index % 3) * .022) + index * .29
		var radial := 4.7 + float(index % 5) * .49
		fish.position = Vector3(40 + radial*cos(angle), -4.7 + sin(angle*2.0 + index) * 1.15,
			9.5 + radial*sin(angle))
		fish.rotation.y = -angle + .14 * sin(time * 5.3 + index)

func swim_loop(actor: Node3D, speed: float) -> void:
	var animator := actor.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if animator != null and animator.has_animation(&"swim"):
		animator.get_animation(&"swim").loop_mode = Animation.LOOP_LINEAR
		animator.play(&"swim", -1.0, speed)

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

func in_yard(point: Vector3) -> bool:
	return Vector2(point.x, point.z).distance_to(YARD_CENTER) < YARD_RADIUS

## Astillero físico: grada con casco en obra y cabria, banco de carpintero, madera,
## caballetes y rincón de jarcia. Las colisiones vienen de las piezas -colonly del GLB.
func build_shipyard() -> void:
	var slip_x := 19.4
	decorate(SLIPWAY, Vector3(slip_x, maxf(height(slip_x, 10.0), .45) + .03, 10.0), 1.0, 0.0)
	var bench: Node3D
	for entry: Array in [[BENCH, Vector2(17.3, 7.3), .35], [LUMBER, Vector2(15.6, 11.6), -.2],
			[SAWHORSE, Vector2(17.6, 12.6), .95], [RIGGING, Vector2(19.4, 6.8), -.5]]:
		var site: Vector2 = entry[1]
		var piece := decorate(entry[0], Vector3(site.x, height(site.x, site.y) - .03, site.y), 1.0, entry[2])
		if entry[0] == BENCH:
			bench = piece
	var lantern := OmniLight3D.new()
	lantern.light_color = Color("#ffb36b")
	lantern.light_energy = .8
	lantern.omni_range = 5.5
	bench.add_child(lantern)
	lantern.position = Vector3(-.85, 1.8, -.45)

func decorate(scene: PackedScene, point: Vector3, size: float, yaw: float) -> Node3D:
	var model := scene.instantiate() as Node3D
	add_child(model)
	model.position = point
	model.rotation.y = yaw
	model.scale = Vector3.ONE * size
	if scene == RELIEF:
		inscribe(model)
	if scene == KELP or scene == BOULDER or scene == COAST_ARCH:
		for leaf: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			leaf.material_override = kelp_material if scene == KELP else rock_material
	return model

func inscribe(model: Node3D) -> void:
	for glyph: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		glyph.material_override = relief_material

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
	for side: float in [-1.0,1.0]:
		for depth: float in [5.54, 1.18, -3.60]:
			decorate(COLUMN, origin + Vector3(2.85*side,0,depth), 1.0, side*.12)
		var carving := decorate(RELIEF, origin + Vector3(3.07*side,.31,5.34), .67, 0)
		carving.rotation.y = side*.08
	for depth: float in [-1.75,-3.22]:
		decorate(ARCH, origin + Vector3(0,0,depth), .92, 0)
	var gate := masonry(origin + Vector3(0,1.35,.25), Vector3(3.2,2.7,.48), Color("#32665f"))
	var plaque := RELIEF.instantiate() as Node3D
	gate.add_child(plaque)
	inscribe(plaque)
	plaque.position = Vector3(0,-1.14,.257)
	plaque.scale = Vector3.ONE * .92
	gates[id] = gate
	if id == "sea":
		for step in 3:
			masonry(origin + Vector3(0, -.15 - step * .23, 5.7 + step * .6),
				Vector3(2.8, .3, .61), TEMPLE)
	add_resource(id + "_relic", origin + Vector3(0, .85, -3.4), "relic", Color("#fbd485"))
	var lantern := OmniLight3D.new()
	lantern.light_color = Color("#63e3d3") if id == "sea" else Color("#ffcf8d")
	lantern.light_energy = 1.45
	lantern.omni_range = 6.0
	add_child(lantern)
	lantern.position = origin + Vector3(0, 1.85, -2.65)

func add_resource(id: String, point: Vector3, kind: String, color: Color) -> void:
	var node := PickupVisual.new()
	add_child(node)
	node.position = point
	node.style(kind, color)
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
