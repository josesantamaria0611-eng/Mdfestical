extends Node3D

const MARINER := preload("res://assets/models/mariner_r02.glb")
var animator: AnimationPlayer
var previous := Vector3.ZERO
var primed := false
var motion := 0.0
var active := &""
var gesture := 0.0
var jump_time := 0.0

func _ready() -> void:
	var actor := MARINER.instantiate() as Node3D
	add_child(actor)
	actor.rotation.y = PI
	animator = actor.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if animator != null:
		for clip: StringName in [&"idle", &"walk", &"run", &"swim", &"dive", &"helm", &"climb"]:
			if animator.has_animation(clip):
				animator.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
		play(&"idle")

func play(clip: StringName) -> void:
	if animator != null and active != clip and animator.has_animation(clip):
		active = clip
		animator.play(clip, .18)

func present(delta: float, feet: Vector3, water_level: float, pilot: bool, rise: float, airborne: bool = false) -> void:
	var displacement := feet - previous if primed else Vector3.ZERO
	previous = feet
	primed = true
	var instant := minf(Vector2(displacement.x, displacement.z).length() / maxf(delta, .001), 9.0)
	if displacement.length_squared() > 2.25:
		instant = 0.0
	motion = lerpf(motion, instant, minf(delta * 9.0, 1.0))
	if animator != null:
		var playback := 1.0
		if active == &"walk":
			playback = clampf(motion / 2.4, .55, 1.65)
		elif active == &"run":
			playback = clampf(motion / 4.6, .85, 1.38)
		elif active == &"swim":
			playback = clampf(.55 + motion / 6.0, .52, 1.25)
		animator.speed_scale = lerpf(animator.speed_scale, playback, minf(delta * 8.0, 1.0))
	jump_time = minf(.85, jump_time + delta) if airborne else 0.0
	var submerged := feet.y + .8 < water_level
	rotation.x = lerpf(rotation.x, -.84 if submerged and not pilot else 0.0, minf(delta * 5.0, 1.0))
	gesture = maxf(0, gesture - delta)
	if pilot:
		play(&"helm")
	elif submerged:
		play(&"dive" if rise < -.1 else &"swim")
	elif gesture > 0:
		play(&"interact")
	elif airborne and jump_time < .82:
		play(&"jump")
	elif motion > 4.9:
		play(&"run")
	elif motion > .45:
		play(&"walk")
	else:
		play(&"idle")
