class_name Car
extends CharacterBody3D

var color = Color.DARK_TURQUOISE
var speed = 0.0
var stolen = false

func _ready() -> void:
	Build.mesh(self, Vector3(2.4, 0.8, 4.6), color, Vector3(0, 0.8, 0))
	Build.mesh(self, Vector3(2.1, 0.7, 2.2), Color(0.1, 0.15, 0.2), Vector3(0, 1.55, 0.3))
	for x in [-1.2, 1.2]:
		for z in [-1.5, 1.5]:
			Build.mesh(self, Vector3(0.4, 0.8, 0.9), Color.BLACK, Vector3(x, 0.4, z))
	Build.shape(self, Vector3(2.5, 1.8, 4.6), Vector3(0, 0.95, 0))

# throttle and steer are -1..1. A parked car gets zeros.
func drive(delta: float, throttle: float, steer: float, top: float = 28.0) -> void:
	var rate = 14.0 if throttle * speed >= 0.0 else 40.0
	speed = move_toward(speed, throttle * (top if throttle >= 0.0 else 10.0), rate * delta)
	rotation.y -= steer * 2.0 * delta * clampf(speed / 10.0, -1.0, 1.0)
	var fwd = -global_transform.basis.z
	velocity.x = fwd.x * speed
	velocity.z = fwd.z * speed
	velocity.y = 0.0 if is_on_floor() else velocity.y - 22.0 * delta
	move_and_slide()
	if get_slide_collision_count() > 0:
		var real = get_real_velocity().dot(fwd)
		if absf(real) < absf(speed) * 0.5:
			speed = real
