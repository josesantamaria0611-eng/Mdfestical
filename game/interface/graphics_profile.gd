extends RefCounted

const LABELS := ["Bajo", "Medio", "Alto", "Ultra"]
const VIEW_DISTANCE := [165.0, 235.0, 310.0, 410.0]
const OCEAN_GRID := [120, 164, 214, 268]
const SHADOW_DISTANCE := [27.0, 49.0, 83.0, 130.0]
const SUBMERGED_RANGE := [.078, .070, .062, .057]

static func advanced() -> bool:
	return RenderingServer.get_current_rendering_method() == "forward_plus"

static func apply(environment: Environment, sun: DirectionalLight3D, camera: Camera3D,
		viewport: Viewport, level: int, exposure: float) -> void:
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = SHADOW_DISTANCE[level]
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if level >= 2 		else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.light_angular_distance = 1.25 if level >= 2 else .55
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = exposure
	environment.adjustment_enabled = true
	environment.adjustment_saturation = 1.10
	environment.ssao_enabled = advanced() and level >= 2
	environment.volumetric_fog_enabled = advanced() and level == 3
	environment.volumetric_fog_density = .006
	environment.glow_enabled = advanced() and level >= 2
	if camera != null:
		camera.far = VIEW_DISTANCE[level]
	if viewport != null and RenderingServer.get_current_rendering_method() != "gl_compatibility":
		viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if level >= 1 else Viewport.SCREEN_SPACE_AA_DISABLED
