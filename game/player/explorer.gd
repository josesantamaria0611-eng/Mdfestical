extends CharacterBody3D

const AvatarVisual := preload("res://player/avatar_visual.gd")
var oxygen := 100.0
var health := 100.0
var inventory := {"wood": 3, "pearl": 0, "relic": 0}
var wish := Vector2.ZERO
var yaw := 0.0
var rise := 0.0
var message := ""
var model: AvatarVisual
var swimming := false
var airborne := false

func _ready() -> void:
	floor_snap_length = .35
	floor_max_angle = deg_to_rad(53)
	var capsule := CapsuleShape3D.new()
	capsule.radius = .34
	capsule.height = 1.72
	var collider := CollisionShape3D.new()
	collider.shape = capsule
	collider.position.y = .86
	add_child(collider)
	model = AvatarVisual.new()
	add_child(model)

func travel(delta: float, water_level: float, spawn: Vector3) -> void:
	swimming = position.y + .65 < water_level and not is_on_floor()
	if position.y + .65 < water_level - .3:
		swimming = true
	var direction := Vector3(wish.x, 0, wish.y).rotated(Vector3.UP, yaw)
	var movement_speed := 4.7 if swimming else 5.6
	velocity.x = direction.x * movement_speed
	velocity.z = direction.z * movement_speed
	if direction.length_squared() > .02:
		model.rotation.y = atan2(-direction.x, -direction.z)
	if swimming:
		var auto_float := clampf((water_level - .7 - position.y) * 2.75, -1.2, 1.2)
		if position.y < water_level - 1.45:
			auto_float = 0.0
		velocity.y = rise * 4.0 if absf(rise) > .1 else auto_float
	elif is_on_floor() and rise > .1:
		velocity.y = 5.4
	else:
		velocity.y -= 17.0 * delta
	move_and_slide()
	airborne = not swimming and not is_on_floor()
	var submerged := position.y + 1.35 < water_level
	oxygen = move_toward(oxygen, 0.0 if submerged else 100.0, delta * (3.5 if submerged else 30.0))
	if oxygen <= 0:
		health = move_toward(health, 0, delta * 14.0)
	if health <= 0 or position.y < -28.0 or Vector2(position.x, position.z).length() > 150.0:
		position = spawn
		velocity = Vector3.ZERO
		oxygen = 100.0
		health = 100.0
		message = "Has vuelto al campamento."
