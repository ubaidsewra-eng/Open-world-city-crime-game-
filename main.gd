extends Node3D

const SAVE = "user://save.cfg"

var player: Player
var driving: Car = null  # only ever the car being driven right now
var cars: Array[Car] = []
var cops: Array[Car] = []
var hud: Hud
var cam: Camera3D
var marker: MeshInstance3D
var cam_yaw = 0.0
var money = 0
var jobs = 0
var carrying = false
var wanted = 0
var escape_time = 0.0
var bust_time = 0.0
var sun: DirectionalLight3D
var menu: Menu
var health = 100.0
var peds: Array[Npc] = []
var gang: Array[Npc] = []
var traffic: Array[Car] = []
var save_time = 0.0

func _ready() -> void:
	_build_city()
	hud = Hud.new()
	add_child(hud)
	player = Player.new()
	player.position = Vector3(0, 0.1, 0)
	add_child(player)
	for i in 8:
		var c = Car.new()
		c.color = [Color.DARK_TURQUOISE, Color.GOLD, Color.WHITE, Color.CRIMSON][i % 4]
		c.position = Vector3(4, 0.1, -8) if i == 0 else _road_point()
		add_child(c)
		cars.append(c)
	cam = Camera3D.new()
	cam.far = 250.0
	add_child(cam)
	marker = Build.mesh(self, Vector3(3, 40, 3), Color(1, 0.9, 0, 0.35), Vector3.ZERO)
	marker.mesh.material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for i in 16:
		peds.append(_spawn_npc(_road_point(), false))
	for i in 6:
		var t = Car.new()
		t.color = Color.LIGHT_STEEL_BLUE
		var lane = (i - 3) * 40.0 + 3.0
		t.position = Vector3(lane, 0.1, randf_range(-130, 130))
		add_child(t)
		traffic.append(t)
	_load()
	_new_target()
	menu = Menu.new()
	menu.new_game.connect(_restart)
	add_child(menu)

func _restart() -> void:
	DirAccess.remove_absolute(SAVE)
	player = null
	get_tree().reload_current_scene()

func _spawn_npc(at: Vector3, hostile: bool) -> Npc:
	var n = Npc.new()
	n.hostile = hostile
	n.position = at
	add_child(n)
	return n

func _gang_job() -> bool:
	return jobs % 2 == 1

func _build_city() -> void:
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	add_child(sun)
	var env = WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.95, 0.6, 0.45)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.55, 0.7)
	add_child(env)
	Build.solid(self, Vector3(340, 2, 340), Color(0.2, 0.2, 0.23), Vector3(0, -1, 0))
	var colors = [Color.SLATE_BLUE, Color.TEAL, Color.INDIAN_RED, Color.BURLYWOOD]
	for i in range(-4, 4):
		for j in range(-4, 4):
			var at = Vector3(i * 40 + 20, 0, j * 40 + 20)
			Build.mesh(self, Vector3(28, 0.1, 28), Color(0.65, 0.62, 0.65), at + Vector3(0, 0.05, 0))
			var h = randf_range(8, 28)
			Build.solid(self, Vector3(22, h, 22), colors[randi() % 4], at + Vector3(0, h / 2, 0))
	for x in [-165, 165]:
		Build.solid(self, Vector3(2, 4, 332), Color.DIM_GRAY, Vector3(x, 2, 0))
		Build.solid(self, Vector3(332, 4, 2), Color.DIM_GRAY, Vector3(0, 2, x))

func _road_point() -> Vector3:
	var a = randi_range(-3, 3) * 40.0
	var b = randf_range(-140, 140)
	return Vector3(a, 0.1, b) if randf() < 0.5 else Vector3(b, 0.1, a)

func _new_target() -> void:
	var p = _road_point()
	marker.position = Vector3(p.x, 20, p.z)
	for n in gang:
		n.queue_free()
	gang.clear()
	if _gang_job():
		for i in 4:
			var offset = Vector3(i * 1.5 - 2, 0, 0) if p.x == roundf(p.x / 40.0) * 40.0 else Vector3(0, 0, i * 1.5 - 2)
			gang.append(_spawn_npc(p + offset, true))

func _body() -> Node3D:
	return driving if driving else player

func _toggle_car() -> void:
	if driving:
		var side = driving.global_transform.basis.x
		var out = driving.global_position - side * 2.4
		var ray = PhysicsRayQueryParameters3D.create(driving.global_position + Vector3.UP, out + Vector3.UP, 1, [driving.get_rid()])
		if get_world_3d().direct_space_state.intersect_ray(ray):
			out = driving.global_position + side * 2.4
		driving.speed = 0.0
		driving.velocity = Vector3.ZERO
		driving = null
		player.global_position = out
		player.velocity = Vector3.ZERO
		player.visible = true
		player.process_mode = Node.PROCESS_MODE_INHERIT
		return
	for c in cars + traffic:
		if c.global_position.distance_to(player.global_position) < 5.0:
			driving = c
			traffic.erase(c)
			if not c in cars:
				cars.append(c)
			player.visible = false
			player.process_mode = Node.PROCESS_MODE_DISABLED
			if not c.stolen:
				c.stolen = true
				wanted = mini(wanted + 1, 5)
				escape_time = 0.0
			return

func _physics_process(delta: float) -> void:
	if hud.take("CAR"):
		_toggle_car()
	var input = hud.move_input()
	cam_yaw -= hud.look * 0.005
	hud.look = 0.0
	var jump = hud.take("JUMP")
	if driving:
		driving.drive(delta, input.y, input.x)
		cam_yaw = lerp_angle(cam_yaw, driving.rotation.y, minf(1.0, delta * 3.0))
	else:
		player.step(delta, input, cam_yaw, hud.is_held("SPRINT"), jump)
	for c in cars:
		if c != driving:
			c.drive(delta, 0.0, 0.0)
	if hud.take("MENU"):
		_save()
		menu.open()
	if hud.take("FIRE") and not driving:
		_shoot()
	_people(delta)
	_traffic(delta)
	_police(delta)
	_job()
	_camera()
	save_time += delta
	if save_time > 5.0:
		save_time = 0.0
		_save()
	hud.label.text = "Cash $%d   Jobs %d   Wanted %s\n%s" % [money, jobs, "*".repeat(wanted) if wanted else "none", "Gang left: %d (use FIRE)" % gang.size() if _gang_job() else ("Deliver the package" if carrying else "Pick up the package")]
	hud.label.text += "\nHealth %d" % int(health)

func _camera() -> void:
	var focus = _body().global_position + Vector3(0, 2, 0)
	var want = focus + Basis(Vector3.UP, cam_yaw) * Vector3(0, 3.5, 11 if driving else 7)
	var q = PhysicsRayQueryParameters3D.create(focus, want, 1, [_body().get_rid()])
	var hit = get_world_3d().direct_space_state.intersect_ray(q)
	if hit:
		want = hit.position.lerp(focus, 0.1)
	cam.global_position = want
	cam.look_at(focus)

func _job() -> void:
	if _gang_job():
		if gang.is_empty():
			_reward(500)
		return
	var p = _body().global_position
	if Vector2(p.x - marker.position.x, p.z - marker.position.z).length() > 4.0:
		return
	if carrying:
		carrying = false
		_reward(300)
		return
	carrying = true
	_new_target()

func _reward(pay: int) -> void:
	money += pay
	jobs += 1
	_new_target()
	_save()

func _shoot() -> void:
	var best: Npc = null
	var reach = 30.0
	for n in gang + peds:
		# Gang members take priority over bystanders.
		var d = n.global_position.distance_to(player.global_position)
		if d < reach and (best == null or n.hostile or not best.hostile):
			best = n
			reach = d
	for n in peds:
		n.flee = 5.0
	if best == null:
		return
	if not best.hostile:
		wanted = mini(wanted + 1, 5)
		escape_time = 0.0
	best.hp -= 1
	if best.hp <= 0:
		_remove_npc(best)

func _remove_npc(n: Npc) -> void:
	gang.erase(n)
	peds.erase(n)
	n.queue_free()

func _people(delta: float) -> void:
	var at = _body().global_position
	for n in peds + gang:
		health -= n.step(delta, at) * (0.3 if driving else 1.0)
		if driving and absf(driving.speed) > 8.0 and n.global_position.distance_to(at) < 3.0:
			if not n.hostile:
				wanted = mini(wanted + 1, 5)
			_remove_npc(n)
	while peds.size() < 16:
		var p = _road_point()
		if p.distance_to(at) < 30.0:
			break
		peds.append(_spawn_npc(p, false))
	if wanted == 0:
		health = minf(100.0, health + delta * 2.0)
	if health <= 0.0:
		_send_home()

# Traffic drives along its road, waits for obstacles and turns round at the ends.
func _traffic(delta: float) -> void:
	for t in traffic:
		var fwd = -t.global_transform.basis.z
		var to = _body().global_position - t.global_position
		var blocked = to.length() < 9.0 and to.normalized().dot(fwd) > 0.7
		t.drive(delta, 0.0 if blocked else 0.4, 0.0)
		if t.global_position.z * fwd.z > 145.0:
			t.rotation.y += PI
			t.global_position.x += 6.0 if fwd.z < 0.0 else -6.0

func _send_home() -> void:
	_clear_wanted()
	health = 100.0
	money = maxi(0, money - 100)
	carrying = false
	if driving:
		_toggle_car()
	player.global_position = Vector3(0, 0.1, 0)
	_new_target()
	_save()

# Cops follow the road grid toward the player.
func _police(delta: float) -> void:
	var target = _body().global_position
	while cops.size() < wanted:
		var p = _road_point()
		if p.distance_to(target) < 60.0:
			return
		var c = Car.new()
		c.color = Color.MIDNIGHT_BLUE
		c.position = p
		add_child(c)
		cops.append(c)
	var near = false
	var caught = false
	for c in cops:
		var pos = c.global_position
		var rx = roundf(pos.x / 40.0) * 40.0
		var rz = roundf(pos.z / 40.0) * 40.0
		var on_x = absf(pos.z - rz) < 5.0
		var on_z = absf(pos.x - rx) < 5.0
		var aim = target
		if on_x and on_z:
			if absf(target.x - pos.x) > absf(target.z - pos.z):
				aim.z = rz
			else:
				aim.x = rx
		elif on_x:
			aim.z = rz
			if absf(target.x - pos.x) < 4.0:
				aim.x = roundf(target.x / 40.0) * 40.0
		else:
			aim.x = rx
			if absf(target.z - pos.z) < 4.0:
				aim.z = roundf(target.z / 40.0) * 40.0
		var to = aim - pos
		var turn = angle_difference(c.rotation.y, atan2(-to.x, -to.z))
		c.rotation.y += clampf(turn, -3.0 * delta, 3.0 * delta)
		c.drive(delta, 1.0 if absf(turn) < 0.8 else 0.3, 0.0, 17.0 + wanted * 2.0)
		var d = pos.distance_to(target)
		near = near or d < 50.0
		caught = caught or d < 5.0
	escape_time = 0.0 if near or wanted == 0 else escape_time + delta
	bust_time = bust_time + delta if caught else 0.0
	if bust_time > 2.0:
		_send_home()
	elif escape_time > 8.0:
		_clear_wanted()

func _clear_wanted() -> void:
	wanted = 0
	bust_time = 0.0
	escape_time = 0.0
	for c in cops:
		c.queue_free()
	cops.clear()

func _save() -> void:
	var f = ConfigFile.new()
	f.set_value("game", "money", money)
	f.set_value("game", "jobs", jobs)
	f.set_value("game", "pos", _body().global_position)
	f.save(SAVE)

func _load() -> void:
	var f = ConfigFile.new()
	if f.load(SAVE) != OK:
		return
	money = int(f.get_value("game", "money", 0))
	jobs = int(f.get_value("game", "jobs", 0))
	var p = f.get_value("game", "pos", null)
	# Ignore missing, corrupt or out-of-map positions.
	if p is Vector3 and absf(p.x) < 160 and absf(p.z) < 160 and p.y > -1 and p.y < 5:
		player.position = p

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if player:
			_save()
