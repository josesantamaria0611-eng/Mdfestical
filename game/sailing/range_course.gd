extends Node3D

const BUOY := preload("res://assets/models/naval/range_buoy_r02.glb")
const STATIONS := [Vector3(43, 0, 1.0), Vector3(47, 0, -4.9), Vector3(53, 0, 4.8)]
const START := Vector3i(2, 2, 2)
var remaining := START
var targets: Array[Node3D] = []
var shot := MeshInstance3D.new()
var shot_heading := Vector3.ZERO
var shot_distance := 0.0
var shot_limit := 0.0
var shot_speed := 0.0
var shot_power := 0
var cooldown := 0.0

func _ready() -> void:
	for point: Vector3 in STATIONS:
		var buoy := BUOY.instantiate() as Node3D
		add_child(buoy)
		buoy.position = point
		buoy.rotation.y = -PI/2.0
		targets.append(buoy)
	var flare := SphereMesh.new()
	flare.height = .23
	flare.radius = .115
	shot.mesh = flare
	var light := StandardMaterial3D.new()
	light.albedo_color = Color("#9c64ed")
	light.emission_enabled = true
	light.emission = Color("#bd8fff")
	light.emission_energy_multiplier = 2.2
	shot.material_override = light
	var flash := OmniLight3D.new()
	flash.light_color = Color("#af8cfd")
	flash.light_energy = 1.1
	flash.omni_range = 2.1
	shot.add_child(flash)
	add_child(shot)
	shot.hide()

func animate_buoys(water: Node3D, time: float) -> void:
	for index in targets.size():
		var buoy := targets[index]
		buoy.position.y = water.height_at(STATIONS[index])
		buoy.rotation.x = .095 * sin(time * 1.82 + index)
		buoy.visible = remaining[index] > 0

func launch(deck: Transform3D, tier: int) -> bool:
	if tier < 1 or tier > 2 or cooldown > 0 or shot.visible:
		return false
	var forward := -deck.basis.z
	forward.y = 0
	shot_heading = forward.normalized()
	shot.position = deck * Vector3(-.53,.68,-1.44)
	shot_speed = 18.0 if tier == 1 else 24.0
	shot_limit = 23.0 if tier == 1 else 36.0
	shot_power = tier
	shot_distance = 0.0
	cooldown = 1.55 if tier == 1 else 1.2
	shot.show()
	return true

func simulate(delta: float, island: Node3D) -> bool:
	cooldown = maxf(cooldown - delta, 0)
	if not shot.visible:
		return false
	var stride := minf(shot_speed * delta, shot_limit - shot_distance)
	var before := shot.position
	shot.position += shot_heading * stride
	shot_distance += stride
	for index in targets.size():
		if remaining[index] <= 0:
			continue
		var bullseye := targets[index].position + Vector3.UP * .84
		var nearest := Geometry3D.get_closest_point_to_segment(bullseye, before, shot.position)
		if bullseye.distance_squared_to(nearest) < 1.10:
			remaining[index] = maxi(0, remaining[index] - shot_power)
			shot.hide()
			targets[index].visible = remaining[index] > 0
			return true
	if shot_distance >= shot_limit or island.height(shot.position.x, shot.position.z) > shot.position.y:
		shot.hide()
	return false

func state() -> Dictionary:
	return {"buoys": remaining, "shot": shot.position if shot.visible else null}

func apply_state(data: Variant) -> void:
	if data is not Dictionary:
		return
	var progress: Variant = data.get("buoys")
	if progress is Vector3i:
		remaining = progress.clamp(Vector3i.ZERO, START)
	var flare: Variant = data.get("shot")
	if flare is Vector3 and flare.is_finite():
		shot.position = flare
		shot.show()
	else:
		shot.hide()
