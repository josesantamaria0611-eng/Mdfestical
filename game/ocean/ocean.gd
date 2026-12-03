extends MeshInstance3D

const SURFACE := preload("res://ocean/water.gdshader")
var clock := 0.0
var subdivisions := 144
var water_material: ShaderMaterial

func _ready() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(540, 540)
	plane.subdivide_width = subdivisions
	plane.subdivide_depth = subdivisions
	mesh = plane
	water_material = ShaderMaterial.new()
	water_material.shader = SURFACE
	material_override = water_material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 1.0

func advance(time: float) -> void:
	clock = time
	water_material.set_shader_parameter("wave_time", clock)

func height_at(point: Vector3) -> float:
	return .30 * sin(.18 * point.x + clock * 1.2) + .20 * cos(.14 * point.z - clock * .9)
