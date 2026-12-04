extends Node3D

const PLANK := preload("res://assets/models/naval/deck_live_r02.glb")
const WHEEL := preload("res://assets/models/naval/helm_wheel_r02.glb")
const PEDESTAL := preload("res://assets/models/naval/helm_pedestal_r02.glb")
const PROW := preload("res://assets/models/naval/prow_r02.glb")
const CanvasWind := preload("res://sailing/canvas_wind.gdshader")
const Catalog := preload("res://sailing/fitting_catalog.gd")
const HULLS := [
	preload("res://assets/models/naval/hull_edge_r02.glb"),
	preload("res://assets/models/naval/fitting_hull_1.glb"),
	preload("res://assets/models/naval/fitting_hull_2.glb"),
]
## Prolongación recta (hacia e+ y e-) y codillo de esquina de cada familia de casco.
const HULL_JOINS := [
	[preload("res://assets/models/naval/hull_edge_r02_run_a.glb"),
		preload("res://assets/models/naval/hull_edge_r02_run_b.glb"),
		preload("res://assets/models/naval/hull_edge_r02_corner.glb")],
	[preload("res://assets/models/naval/fitting_hull_1_run_a.glb"),
		preload("res://assets/models/naval/fitting_hull_1_run_b.glb"),
		preload("res://assets/models/naval/fitting_hull_1_corner.glb")],
	[preload("res://assets/models/naval/fitting_hull_2_run_a.glb"),
		preload("res://assets/models/naval/fitting_hull_2_run_b.glb"),
		preload("res://assets/models/naval/fitting_hull_2_corner.glb")],
]
const SAILS := [
	preload("res://assets/models/naval/rig_live_r02.glb"),
	preload("res://assets/models/naval/fitting_sail_1.glb"),
	preload("res://assets/models/naval/fitting_sail_2.glb"),
]
const CANNONS := [
	null,
	preload("res://assets/models/naval/fitting_cannon_1.glb"),
	preload("res://assets/models/naval/fitting_cannon_2.glb"),
]
const THRUST_FACTOR := [1.0, 1.19, 1.37]
const WAVE_ROLL := [1.0, .81, .64]
const HELM_STAND := Vector3(0, .15, .72)
const KEEL := Vector2i.ZERO
const STEP := 2.0
const BOUND := 4
const NEIGHBORS := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
var modules: Dictionary = {}
var hull_trim: Dictionary = {}
## Piezas de unión por celda: prolongaciones y codillos que cierran el casco sin costuras.
var hull_joins: Dictionary = {}
var equipped := Vector3i.ZERO
var owned := Vector3i.ZERO
var rig: Node3D
var prow: Node3D
var wheel: Node3D
var steering := 0.0
var prow_cell := Vector2i(99, 99)
var canvas_finishes: Array[ShaderMaterial] = []
var cannon: Node3D
var deck := AnimatableBody3D.new()
var pilot := 0
var speed := 0.0
var vertical_speed := 0.0
var anchor := true
var ghost := MeshInstance3D.new()

func _ready() -> void:
	add_child(deck)
	deck.sync_to_physics = false
	var pedestal := PEDESTAL.instantiate() as Node3D
	deck.add_child(pedestal)
	pedestal.position.z = HELM_STAND.z
	wheel = WHEEL.instantiate()
	wheel.add_to_group(&"helm_wheel")
	deck.add_child(wheel)
	wheel.position = Vector3(0, 1.30, HELM_STAND.z - .49)
	rebuild_rig()
	install(KEEL)
	install(Vector2i(0, 1))
	var marker := BoxMesh.new()
	marker.size = Vector3(1.9, .06, 1.9)
	ghost.mesh = marker
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(.2, 1, .77, .38)
	ghost.material_override = material
	deck.add_child(ghost)
	ghost.hide()

func rebuild_rig() -> void:
	if is_instance_valid(rig):
		deck.remove_child(rig)
		rig.queue_free()
	rig = SAILS[equipped.x].instantiate() as Node3D
	deck.add_child(rig)
	canvas_finishes.clear()
	for part: MeshInstance3D in rig.find_children("*", "MeshInstance3D", true, false):
		for surface in part.mesh.get_surface_count():
			var fabric := part.mesh.surface_get_material(surface) as StandardMaterial3D
			if fabric == null or not ("Lona" in fabric.resource_name or "Paño" in fabric.resource_name):
				continue
			var variant := ShaderMaterial.new()
			variant.shader = CanvasWind
			variant.set_shader_parameter("weave", fabric.albedo_texture)
			variant.set_shader_parameter("dye", fabric.albedo_color)
			part.set_surface_override_material(surface, variant)
			canvas_finishes.append(variant)

func animate_canvas(time: float) -> void:
	wheel.rotation.z = -steering * .77
	for cloth: ShaderMaterial in canvas_finishes:
		cloth.set_shader_parameter("sea_time", time)
		cloth.set_shader_parameter("gust", clampf(absf(speed) / 6.0, .17, 1.0))

func update_prow() -> void:
	var tip := KEEL
	while modules.has(tip + Vector2i.UP):
		tip += Vector2i.UP
	if is_instance_valid(prow) and prow_cell == tip:
		return
	if is_instance_valid(prow):
		deck.remove_child(prow)
		prow.queue_free()
	prow_cell = tip
	prow = PROW.instantiate() as Node3D
	deck.add_child(prow)
	prow.position = local_cell(tip)


func rebuild_cannon() -> void:
	if is_instance_valid(cannon):
		deck.remove_child(cannon)
		cannon.queue_free()
		cannon = null
	if equipped.z > 0:
		cannon = CANNONS[equipped.z].instantiate() as Node3D
		deck.add_child(cannon)

func rebuild_hull() -> void:
	for edges: Dictionary in hull_trim.values():
		for side: Node3D in edges.values():
			deck.remove_child(side)
			side.queue_free()
	hull_trim.clear()
	for cell: Vector2i in hull_joins.keys():
		clear_joins(cell)
	for cell: Vector2i in modules:
		update_trim(cell)

func fit_state() -> Array:
	return [equipped, owned]

func apply_fittings(state: Variant) -> void:
	if not Catalog.valid(state):
		return
	var previous := equipped
	equipped = state[0]
	owned = state[1]
	if equipped.x != previous.x:
		rebuild_rig()
	if equipped.y != previous.y:
		rebuild_hull()
	if equipped.z != previous.z:
		rebuild_cannon()

func thrust_factor() -> float:
	return THRUST_FACTOR[equipped.x]

func stability_factor() -> float:
	return WAVE_ROLL[equipped.y]

func local_cell(cell: Vector2i) -> Vector3:
	return Vector3(cell.x * STEP, 0, cell.y * STEP)

func can_install(cell: Vector2i) -> bool:
	if modules.has(cell) or absi(cell.x) > BOUND or absi(cell.y) > BOUND:
		return false
	for direction: Vector2i in NEIGHBORS:
		if modules.has(cell + direction):
			return true
	return false

func install(cell: Vector2i) -> void:
	var model := PLANK.instantiate() as Node3D
	deck.add_child(model)
	model.position = local_cell(cell)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2, .25, 2)
	collision.shape = shape
	deck.add_child(collision)
	collision.position = model.position
	modules[cell] = [model, collision]
	update_prow()
	update_trim(cell)
	for direction: Vector2i in NEIGHBORS:
		update_trim(cell + direction)

func update_trim(cell: Vector2i) -> void:
	if not hull_trim.has(cell) and not modules.has(cell):
		return
	if not hull_trim.has(cell):
		hull_trim[cell] = {}
	var edges: Dictionary = hull_trim[cell]
	for direction: Vector2i in NEIGHBORS:
		var exposed := modules.has(cell) and not modules.has(cell + direction)
		if exposed and not edges.has(direction):
			var side := HULLS[equipped.y].instantiate() as Node3D
			deck.add_child(side)
			side.position = local_cell(cell)
			side.rotation.y = atan2(-direction.y, direction.x)
			edges[direction] = side
		elif not exposed and edges.has(direction):
			var side: Node3D = edges[direction]
			deck.remove_child(side)
			side.queue_free()
			edges.erase(direction)
	if edges.is_empty() and not modules.has(cell):
		hull_trim.erase(cell)
	update_joins(cell)

func clear_joins(cell: Vector2i) -> void:
	for piece: Node3D in hull_joins.get(cell, []):
		deck.remove_child(piece)
		piece.queue_free()
	hull_joins.erase(cell)

## Para cada borde expuesto d, sus extremos miran a e+ = (d.y, -d.x) y e- = -e+.
## Si hay módulo en esa dirección la traca sigue recta hasta el límite de la celda;
## si no, la esquina es convexa y la cierra un codillo (cada esquina la crea un solo borde).
func update_joins(cell: Vector2i) -> void:
	clear_joins(cell)
	if not modules.has(cell):
		return
	var pieces: Array[Node3D] = []
	var family: Array = HULL_JOINS[equipped.y]
	for direction: Vector2i in NEIGHBORS:
		if modules.has(cell + direction):
			continue
		var ahead := Vector2i(direction.y, -direction.x)
		var parts: Array[PackedScene] = []
		parts.append(family[0] if modules.has(cell + ahead) else family[2])
		if modules.has(cell - ahead):
			parts.append(family[1])
		for scene: PackedScene in parts:
			var piece := scene.instantiate() as Node3D
			deck.add_child(piece)
			piece.position = local_cell(cell)
			piece.rotation.y = atan2(-direction.y, direction.x)
			pieces.append(piece)
	hull_joins[cell] = pieces

func remove(cell: Vector2i) -> bool:
	if cell == KEEL or not modules.has(cell):
		return false
	var seen := {KEEL: true}
	var frontier: Array[Vector2i] = [KEEL]
	while not frontier.is_empty():
		var current: Vector2i = frontier.pop_back()
		for direction: Vector2i in NEIGHBORS:
			var next := current + direction
			if next != cell and modules.has(next) and not seen.has(next):
				seen[next] = true
				frontier.append(next)
	if seen.size() != modules.size() - 1:
		return false
	for node: Node in modules[cell]:
		deck.remove_child(node)
		node.queue_free()
	modules.erase(cell)
	update_prow()
	update_trim(cell)
	for direction: Vector2i in NEIGHBORS:
		update_trim(cell + direction)
	return true

func plan() -> Array:
	var cells: Array = []
	for cell: Vector2i in modules:
		cells.append([cell.x, cell.y])
	return cells

func apply_plan(cells: Array) -> void:
	if cells == plan():
		return
	for nodes: Array in modules.values():
		for node: Node in nodes:
			deck.remove_child(node)
			node.queue_free()
	modules.clear()
	for cell: Vector2i in hull_trim.keys():
		update_trim(cell)
	for coordinates: Array in cells:
		install(Vector2i(int(coordinates[0]), int(coordinates[1])))

func sail(delta: float, water: Node3D, island: Node3D, controls: Vector2) -> void:
	steering = lerpf(steering, controls.x, 1.0 - exp(-delta * 6.5))
	var forward := -deck.global_basis.z
	forward.y = 0
	forward = forward.normalized()
	var wind := Vector3(.8, 0, -.6)
	var thrust := (5.0 + 2.3 * absf(wind.dot(forward))) * thrust_factor()
	var target_speed := 0.0 if anchor else -controls.y * thrust / (1.0 + .06 * modules.size() + .035 * equipped.y)
	speed = move_toward(speed, target_speed, delta * 3.2)
	var next := deck.position + forward * speed * delta
	var supported_height := 0.0
	var center := Vector3.ZERO
	for cell: Vector2i in modules:
		var offset := deck.basis * local_cell(cell)
		center += offset
		if island.height(next.x + offset.x, next.z + offset.z) > -.55:
			next = deck.position
			speed = 0
		supported_height += water.height_at(deck.position + offset)
	center /= float(modules.size())
	var buoyancy := supported_height / modules.size() + .38 - minf(.18, modules.size() * .008)
	vertical_speed += ((buoyancy - deck.position.y) * 12.0 - vertical_speed * 4.4) * delta
	next.y += vertical_speed * delta
	deck.position = next
	var pitch: float = (water.height_at(next + Vector3.BACK) - water.height_at(next + Vector3.FORWARD)) * -.25
	var roll: float = (water.height_at(next + Vector3.RIGHT) - water.height_at(next + Vector3.LEFT)) * .25
	deck.rotation.x = lerp_angle(deck.rotation.x, pitch * stability_factor() + clampf(center.z * .013, -.12, .12), delta * 2.5)
	deck.rotation.z = lerp_angle(deck.rotation.z, roll * stability_factor() - clampf(center.x * .013, -.12, .12), delta * 2.5)
	if not anchor:
		deck.rotation.y -= controls.x * delta * .92
