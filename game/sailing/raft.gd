extends Node3D

const PLANK := preload("res://assets/models/naval/deck_live_r02.glb")
const HULL_EDGE := preload("res://assets/models/naval/hull_edge_r02.glb")
const RIG := preload("res://assets/models/naval/rig_live_r02.glb")
const KEEL := Vector2i.ZERO
const STEP := 2.0
const BOUND := 4
const NEIGHBORS := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
var modules: Dictionary = {}
var hull_trim: Dictionary = {}
var deck := AnimatableBody3D.new()
var pilot := 0
var speed := 0.0
var vertical_speed := 0.0
var anchor := true
var ghost := MeshInstance3D.new()

func _ready() -> void:
	add_child(deck)
	deck.sync_to_physics = false
	deck.add_child(RIG.instantiate())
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
			var side := HULL_EDGE.instantiate() as Node3D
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
	var forward := -deck.global_basis.z
	forward.y = 0
	forward = forward.normalized()
	var wind := Vector3(.8, 0, -.6)
	var thrust := 5.0 + 2.3 * absf(wind.dot(forward))
	var target_speed := 0.0 if anchor else -controls.y * thrust / (1.0 + .06 * modules.size())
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
	deck.rotation.x = lerp_angle(deck.rotation.x, pitch + clampf(center.z * .013, -.12, .12), delta * 2.5)
	deck.rotation.z = lerp_angle(deck.rotation.z, roll - clampf(center.x * .013, -.12, .12), delta * 2.5)
	if not anchor:
		deck.rotation.y -= controls.x * delta * .92
