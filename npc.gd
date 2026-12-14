class_name Npc
extends CharacterBody3D

var hostile = false
var hp = 2
var cooldown = 1.5
var flee = 0.0

func _ready() -> void:
	Build.mesh(self, Vector3(0.8, 1.4, 0.5), Color.FOREST_GREEN if hostile else Color.from_hsv(randf(), 0.5, 0.8), Vector3(0, 0.9, 0))
	Build.mesh(self, Vector3(0.5, 0.5, 0.5), Color.BISQUE, Vector3(0, 1.9, 0))
	Build.shape(self, Vector3(0.8, 2.1, 0.8), Vector3(0, 1.05, 0))
	rotation.y = randi_range(0, 3) * PI / 2

# Returns damage dealt to the player this frame.
func step(delta: float, target: Vector3) -> int:
	var to = target - global_position
	to.y = 0
	var speed = 2.0
	var damage = 0
	flee -= delta
	if hostile and to.length() < 30.0:
		rotation.y = atan2(-to.x, -to.z)
		speed = 3.0 if to.length() > 10.0 else 0.0
		cooldown -= delta
		if cooldown <= 0.0 and to.length() < 20.0:
			cooldown = 1.5
			damage = 6
	elif flee > 0.0:
		rotation.y = atan2(to.x, to.z)
		speed = 6.0
	elif is_on_wall():
		rotation.y += PI / 2
	var fwd = -global_transform.basis.z
	velocity = Vector3(fwd.x * speed, 0.0 if is_on_floor() else velocity.y - 22.0 * delta, fwd.z * speed)
	move_and_slide()
	return damage
