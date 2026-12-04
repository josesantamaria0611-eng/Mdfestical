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
	for clip: StringName in [&"idle", &"walk", &"jog", &"run", &"jump", &"swim", &"dive", &"crawl", &"tread",
			&"interact", &"climb", &"helm", &"combat"]:
		verify(avatar.animator != null and avatar.animator.has_animation(clip), "import animation " + str(clip))
	verify(rig[0].find_bone("hair_03_braid") >= 0 and rig[0].find_bone("ball_l") >= 0,
		"braid and toe joints drive secondary motion")
	verify(Avatar.gait_for(1.0) == &"walk" and Avatar.gait_for(2.4) == &"jog" and Avatar.gait_for(5.6) == &"run",
		"gait follows ground speed")
	verify(avatar.arm_ik.size() == 2 and avatar.arm_ik[0].influence == 0.0, "helm grip IK idles away from the wheel")
	verify(foot_glide(avatar, &"run") < .12 and foot_glide(avatar, &"walk") < .12,
		"planted foot holds still at nominal gait speed")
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
	var joined := Raft.new()
	root.add_child(joined)
	verify(joined.hull_joins[Vector2i.ZERO].size() == 4 and joined.hull_joins[Vector2i(0, 1)].size() == 4,
		"two-cell raft closes four convex corners and joins the shared side runs")
	joined.install(Vector2i(1, 0))
	verify(joined.hull_joins[Vector2i.ZERO].size() == 3 and joined.hull_joins[Vector2i(1, 0)].size() == 4,
		"L extension replaces a corner with straight runs")
	var Island := load("res://world/island.gd")
	var island: Node3D = Island.new()
	root.add_child(island)
	island.setup(41)
	var yard_bodies := 0
	for body: Node in island.find_children("*", "StaticBody3D", true, false):
		if Vector2(body.global_position.x, body.global_position.z).distance_to(Vector2(18.5, 10.0)) < 6.5:
			yard_bodies += 1
	verify(yard_bodies >= 5, "shipyard slipway, scaffold, bench, lumber and rigging are solid")
	quit(1 if failed else 0)

## Desplazamiento máximo (m) del pie de apoyo en el suelo durante el apoyo medio, a velocidad nominal.
func foot_glide(avatar: Node3D, clip: StringName) -> float:
	var animation: Animation = avatar.animator.get_animation(clip)
	var skeleton: Skeleton3D = avatar.skeleton
	var bone := skeleton.find_bone("foot_l")
	var speed: float = avatar.GAIT_SPEED[clip]
	avatar.animator.play(clip)
	avatar.animator.speed_scale = 1.0
	var marks: Array[float] = []
	for step in 9:
		var time := animation.length * (.06 + step * .015)
		avatar.animator.seek(time, true)
		var foot := skeleton.get_bone_global_pose(bone).origin
		# El cuerpo avanza hacia -Z del modelo; sumar el avance da la posición en el mundo.
		marks.append(foot.z + speed * time)
	print("  deslizamiento %s: %.3f m" % [clip, marks.max() - marks.min()])
	return marks.max() - marks.min()

