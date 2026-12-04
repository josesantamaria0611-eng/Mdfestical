extends MeshInstance3D

const SURFACE := preload("res://ocean/water.gdshader")
const REFRACTION := preload("res://ocean/water_refraction.gdshader")
# Wave vector X/Z, amplitude in meters, angular velocity.
const WAVES := [
	Vector4(.18, 0, .27, 1.20), Vector4(0, .14, .18, -.90),
	Vector4(.091, .240, .065, 1.57), Vector4(-.226, .087, .050, 1.83),
	Vector4(.337, -.191, .036, -2.15),
]
var clock := 0.0
var subdivisions := 144
var refract := false
var water_material: ShaderMaterial

func _ready() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(540, 540)
	plane.subdivide_width = subdivisions
	plane.subdivide_depth = subdivisions
	mesh = plane
	water_material = ShaderMaterial.new()
	water_material.shader = REFRACTION if refract else SURFACE
	water_material.set_shader_parameter("waves", PackedVector4Array(WAVES))
	material_override = water_material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 1.0

func advance(time: float) -> void:
	clock = time
	water_material.set_shader_parameter("wave_time", clock)

func show_wake(deck: Transform3D, speed: float) -> void:
	var bow := -deck.basis.z
	if speed < 0:
		bow = -bow
	var direction := Vector2(bow.x, bow.z).normalized()
	water_material.set_shader_parameter("vessel",
		Vector4(deck.origin.x, deck.origin.z, direction.x, direction.y))
	water_material.set_shader_parameter("wake_strength", minf(absf(speed) / 3.8, 1.0))

func height_at(point: Vector3) -> float:
	var level := 0.0
	for wave: Vector4 in WAVES:
		level += wave.z * sin(wave.x * point.x + wave.y * point.z + wave.w * clock)
	return level
