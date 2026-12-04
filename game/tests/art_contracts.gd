extends SceneTree

const Avatar := preload("res://player/avatar_visual.gd")
const Ocean := preload("res://ocean/ocean.gd")
const Raft := preload("res://sailing/raft.gd")
const Ship := preload("res://assets/models/naval/galleon_r02.glb")
var failed := false

func _initialize() -> void:
	run.call_deferred()

func verify(condition: bool, text: String) -> void:
	if condition:
		print("PASS ", text)
	else:
		printerr("FAIL ", text)
		failed = true

func run() -> void:
	var avatar := Avatar.new()
	root.add_child(avatar)
	var rig := avatar.find_children("*", "Skeleton3D", true, false)
	verify(rig.size() == 1 and rig[0].get_bone_count() >= 50, "anatomical skin uses humanoid skeleton")
	for clip: StringName in [&"idle", &"walk", &"run", &"jump", &"swim", &"dive", &"interact", &"climb", &"helm", &"combat"]:
		verify(avatar.animator != null and avatar.animator.has_animation(clip), "import animation " + str(clip))
	avatar.present(.1, Vector3(0,-2,0), 0, false, -1.0)
	verify(avatar.active == &"dive", "dive animation enters from game state")
	avatar.present(.1, Vector3.ZERO, 0, true, 0.0)
	verify(avatar.active == &"helm", "helm animation enters from pilot state")
	var water := Ocean.new()
	root.add_child(water)
	water.advance(6.21)
	var shader_waves: PackedVector4Array = water.water_material.get_shader_parameter("waves")
	var point := Vector3(7.2, 0, -12.0)
	var rendered_height := 0.0
	for wave: Vector4 in shader_waves:
		rendered_height += wave.z * sin(wave.x*point.x+wave.y*point.z+wave.w*6.21)
	verify(is_equal_approx(water.height_at(point), rendered_height), "water and buoyancy use the same spectral sample")
	var hull := Ship.instantiate()
	root.add_child(hull)
	verify(hull.find_children("*", "CollisionShape3D", true, false).size() >= 4,
		"hull reference imports deck and hold colliders")
	var finish := Raft.new()
	root.add_child(finish)
	verify(not finish.hull_trim[Vector2i.ZERO].has(Vector2i.DOWN),
		"shared raft seams omit visual hull trim")
	verify(finish.remove(Vector2i.DOWN) and finish.hull_trim[Vector2i.ZERO].has(Vector2i.DOWN),
		"removing a module restores the exposed hull trim")
	verify(not finish.canvas_finishes.is_empty(), "live sail uses animated cloth material")
	finish.install(Vector2i.UP)
	verify(finish.prow_cell == Vector2i.UP and finish.prow.position == finish.local_cell(Vector2i.UP),
		"custom bow follows the extended centerline")
	verify(finish.remove(Vector2i.UP) and finish.prow_cell == Vector2i.ZERO,
		"removing the forward module brings the bow back to the keel")
	quit(1 if failed else 0)
