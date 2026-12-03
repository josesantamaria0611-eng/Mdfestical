extends Node3D

const MARINER := preload("res://assets/models/mariner_r02.glb")
var animator: AnimationPlayer
var previous := Vector3.ZERO
var primed := false
var motion := 0.0
var active := &""
var gesture := 0.0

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

func present(delta: float, feet: Vector3, water_level: float, pilot: bool, rise: float) -> void:
	var displacement := feet - previous if primed else Vector3.ZERO
	previous = feet
	primed = true
	var instant := minf(Vector2(displacement.x, displacement.z).length() / maxf(delta, .001), 9.0)
	motion = lerpf(motion, instant, minf(delta * 10.0, 1.0))
	var submerged := feet.y + .8 < water_level
	rotation.x = lerpf(rotation.x, -.84 if submerged and not pilot else 0.0, minf(delta * 5.0, 1.0))
	gesture = maxf(0, gesture - delta)
	if pilot:
		play(&"helm")
	elif submerged:
		play(&"dive" if rise < -.1 else &"swim")
	elif gesture > 0:
		play(&"interact")
	elif displacement.y > .035 and motion > .3:
		play(&"jump")
	elif motion > 4.9:
		play(&"run")
	elif motion > .45:
		play(&"walk")
	else:
		play(&"idle")
