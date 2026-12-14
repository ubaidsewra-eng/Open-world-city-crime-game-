class_name Build
# Shared helpers for code-built meshes and collision.

static func mesh(parent: Node, size: Vector3, color: Color, pos: Vector3) -> MeshInstance3D:
	var m = MeshInstance3D.new()
	var b = BoxMesh.new()
	b.size = size
	var mat = StandardMaterial3D.new()
	mat.albedo_color = color
	b.material = mat
	m.mesh = b
	m.position = pos
	parent.add_child(m)
	return m

static func shape(parent: Node, size: Vector3, pos: Vector3) -> void:
	var c = CollisionShape3D.new()
	var s = BoxShape3D.new()
	s.size = size
	c.shape = s
	c.position = pos
	parent.add_child(c)

static func solid(parent: Node, size: Vector3, color: Color, pos: Vector3) -> StaticBody3D:
	var body = StaticBody3D.new()
	body.position = pos
	parent.add_child(body)
	mesh(body, size, color, Vector3.ZERO)
	shape(body, size, Vector3.ZERO)
	return body
