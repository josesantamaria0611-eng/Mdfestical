extends Node3D

const MARINER := preload("res://assets/models/mariner_r02.glb")
## Velocidad nominal de cada ciclo (m/s), calculada en humanoid.py a partir de la huella de apoyo.
## Con speed_scale = velocidad / nominal el pie de apoyo queda fijo en el suelo.
const GAIT_SPEED := {&"walk": 1.12, &"jog": 2.22, &"run": 4.78}
const LOOPS := [&"idle", &"walk", &"jog", &"run", &"swim", &"dive", &"crawl", &"tread", &"helm", &"climb"]
## Agarre a las 10 y las 2 sobre el aro de helm_wheel_r02 (radio 0,267 m).
const GRIP_SIDE := .231
const GRIP_HEIGHT := .134
var animator: AnimationPlayer
var actor: Node3D
var skeleton: Skeleton3D
var swim_pitch := 0.0
var float_offset := 0.0
var previous := Vector3.ZERO
var primed := false
var motion := 0.0
var active := &""
var gesture := 0.0
var jump_time := 0.0
var grips: Array[Node3D] = []
var arm_ik: Array[TwoBoneIK3D] = []
var grip_weight := 0.0

func _ready() -> void:
	actor = MARINER.instantiate() as Node3D
	add_child(actor)
	actor.rotation.y = PI
	animator = actor.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var rigs := actor.find_children("*", "Skeleton3D", true, false)
	skeleton = rigs[0] as Skeleton3D if not rigs.is_empty() else null
	if animator != null:
		for clip: StringName in LOOPS:
			if animator.has_animation(clip):
				animator.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
		play(&"idle")
	build_grip()

## Dos IK de brazo llevan las muñecas al aro del timón; los objetivos siguen el giro de la rueda.
func build_grip() -> void:
	if skeleton == null or skeleton.find_bone("upperarm_l") < 0:
		return
	for side: String in ["l", "r"]:
		var sign := 1.0 if side == "l" else -1.0
		var target := Node3D.new()
		target.name = "Agarre_" + side
		add_child(target)
		var pole := Node3D.new()
		pole.name = "Codo_" + side
		add_child(pole)
		pole.position = Vector3(-sign * .75, .75, .25)
		var ik := TwoBoneIK3D.new()
		ik.name = "IK_timon_" + side
		skeleton.add_child(ik)
		ik.setting_count = 1
		ik.set_root_bone_name(0, "upperarm_" + side)
		ik.set_middle_bone_name(0, "lowerarm_" + side)
		ik.set_end_bone_name(0, "hand_" + side)
		ik.set_target_node(0, ik.get_path_to(target))
		ik.set_pole_node(0, ik.get_path_to(pole))
		ik.influence = 0.0
		grips.append(target)
		arm_ik.append(ik)

func play(clip: StringName, blend: float = .18) -> void:
	if animator == null or active == clip or not animator.has_animation(clip):
		return
	var phase := -1.0
	if GAIT_SPEED.has(active) and GAIT_SPEED.has(clip) and animator.current_animation_length > 0:
		phase = animator.current_animation_position / animator.current_animation_length
	active = clip
	animator.play(clip, blend)
	# Entre marcha, trote y carrera se conserva la fase del paso para no cruzar los pies.
	if phase >= 0:
		animator.seek(phase * animator.current_animation_length, false)

static func gait_for(speed: float) -> StringName:
	if speed > 3.6:
		return &"run"
	if speed > 1.65:
		return &"jog"
	return &"walk"

func present(delta: float, feet: Vector3, water_level: float, pilot: bool, rise: float, airborne: bool = false) -> void:
	var displacement := feet - previous if primed else Vector3.ZERO
	previous = feet
	primed = true
	var instant := minf(Vector2(displacement.x, displacement.z).length() / maxf(delta, .001), 9.0)
	if displacement.length_squared() > 2.25:
		instant = 0.0
	motion = lerpf(motion, instant, minf(delta * 9.0, 1.0))
	var host := get_parent()
	var swimming: bool = host != null and host.get("swimming") == true
	var submerged := feet.y + .8 < water_level
	var surface := swimming and not submerged and not pilot
	jump_time = minf(.85, jump_time + delta) if airborne else 0.0
	gesture = maxf(0, gesture - delta)
	if pilot:
		play(&"helm")
	elif submerged:
		play(&"dive" if rise < -.1 else &"swim")
	elif surface:
		play(&"crawl" if motion > .6 else &"tread", .3)
	elif gesture > 0:
		play(&"interact")
	elif airborne and jump_time < .82:
		play(&"jump", .1)
	elif motion > .45:
		play(gait_for(motion))
	else:
		play(&"idle", .25)
	if animator != null:
		var playback := 1.0
		if GAIT_SPEED.has(active):
			playback = clampf(motion / GAIT_SPEED[active], .6, 1.45)
		elif active == &"swim" or active == &"crawl":
			playback = clampf(.55 + motion / 6.0, .52, 1.25)
		animator.speed_scale = lerpf(animator.speed_scale, playback, minf(delta * 8.0, 1.0))
	# Horizontal bajo el agua y en el crol, con el torso a ras de superficie; vertical al flotar.
	var target_pitch := 0.0
	var target_offset := 0.0
	if submerged and not pilot:
		target_pitch = -1.39 if rise >= -.1 else -1.90
	elif surface:
		if active == &"crawl":
			target_pitch = -1.45
			target_offset = clampf(water_level - .12 - (feet.y + .88), -1.2, 0.0)
		else:
			target_offset = clampf(water_level - 1.36 - feet.y, -.9, 0.0)
	var settle := 1.0 - exp(-delta * 5.1)
	swim_pitch = lerpf(swim_pitch, target_pitch, settle)
	float_offset = lerpf(float_offset, target_offset, settle)
	var tilt := Basis(Vector3.RIGHT, swim_pitch)
	var pivot := Vector3.UP * .88
	actor.position = pivot - tilt * pivot + Vector3.UP * float_offset
	actor.basis = tilt * Basis(Vector3.UP, PI)
	update_grip(delta, pilot)

func update_grip(delta: float, pilot: bool) -> void:
	if arm_ik.is_empty():
		return
	var wheel: Node3D = null
	if pilot and is_inside_tree():
		wheel = get_tree().get_first_node_in_group(&"helm_wheel") as Node3D
	grip_weight = move_toward(grip_weight, 1.0 if wheel != null else 0.0, delta * 4.0)
	for index in arm_ik.size():
		arm_ik[index].influence = grip_weight
		if wheel != null:
			var sign := 1.0 if index == 0 else -1.0
			# La muñeca queda junto al aro, del lado del piloto, para que la palma lo envuelva.
			grips[index].global_position = wheel.to_global(Vector3(-sign * GRIP_SIDE, GRIP_HEIGHT - .035, .065))
