class_name Hud
extends CanvasLayer

var stick = Vector2.ZERO
var look = 0.0
var held = {}
var pressed = {}
var stick_id = -1
var look_id = -1
var stick_origin = Vector2.ZERO
var label: Label
var buttons = {}

func _ready() -> void:
	label = Label.new()
	label.position = Vector2(30, 20)
	label.add_theme_font_size_override("font_size", 28)
	add_child(label)
	for n in ["CAR", "JUMP", "SPRINT", "FIRE", "MENU"]:
		var b = Label.new()
		b.text = n
		b.size = Vector2(140, 140)
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		b.add_theme_font_size_override("font_size", 26)
		var box = StyleBoxFlat.new()
		box.bg_color = Color(0, 0, 0, 0.45)
		box.set_corner_radius_all(70)
		b.add_theme_stylebox_override("normal", box)
		add_child(b)
		buttons[n] = b

func _process(_d: float) -> void:
	var s = get_viewport().get_visible_rect().size
	buttons["FIRE"].position = s - Vector2(340, 330)
	buttons["MENU"].position = Vector2(s.x - 170, 20)
	buttons["CAR"].position = s - Vector2(170, 330)
	buttons["JUMP"].position = s - Vector2(170, 170)
	buttons["SPRINT"].position = s - Vector2(340, 170)

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			for n in buttons:
				if buttons[n].get_global_rect().has_point(e.position):
					held[e.index] = n
					pressed[n] = true
					return
			if e.position.x < get_viewport().get_visible_rect().size.x * 0.45:
				stick_id = e.index
				stick_origin = e.position
			else:
				look_id = e.index
		else:
			held.erase(e.index)
			if e.index == stick_id:
				stick_id = -1
				stick = Vector2.ZERO
			if e.index == look_id:
				look_id = -1
	elif e is InputEventScreenDrag:
		if e.index == stick_id:
			var v = (e.position - stick_origin) / 90.0
			stick = Vector2(v.x, -v.y).limit_length(1.0)
		elif e.index == look_id:
			look += e.relative.x
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_F:
			pressed["FIRE"] = true
		if e.keycode == KEY_ESCAPE:
			pressed["MENU"] = true
		if e.keycode == KEY_E:
			pressed["CAR"] = true
		if e.keycode == KEY_SPACE:
			pressed["JUMP"] = true

func move_input() -> Vector2:
	var k = Vector2(
		float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)),
		float(Input.is_key_pressed(KEY_W)) - float(Input.is_key_pressed(KEY_S)))
	return (stick + k).limit_length(1.0)

func is_held(n: String) -> bool:
	return n in held.values() or (n == "SPRINT" and Input.is_key_pressed(KEY_SHIFT))

func take(n: String) -> bool:
	return pressed.erase(n)
