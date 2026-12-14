class_name Player
extends CharacterBody3D

func _ready() -> void:
	Build.mesh(self, Vector3(0.8, 1.4, 0.5), Color.HOT_PINK, Vector3(0, 0.9, 0))
	Build.mesh(self, Vector3(0.5, 0.5, 0.5), Color.BISQUE, Vector3(0, 1.9, 0))
	Build.shape(self, Vector3(0.8, 2.1, 0.8), Vector3(0, 1.05, 0))

# input: x = right, y = forward. Movement is camera relative.
func step(delta: float, input: Vector2, cam_yaw: float, sprint: bool, jump: bool) -> void:
	var dir = Basis(Vector3.UP, cam_yaw) * Vector3(input.x, 0, -input.y)
	var speed = 11.0 if sprint else 6.0
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	if not is_on_floor():
		velocity.y -= 22.0 * delta
	elif jump:
		velocity.y = 8.0
	if dir.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), minf(1.0, delta * 12.0))
	move_and_slide()
