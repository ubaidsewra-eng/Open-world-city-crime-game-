class_name Menu
extends CanvasLayer

signal new_game

var box: VBoxContainer

func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	var center = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	box = VBoxContainer.new()
	center.add_child(box)
	_button("Play / Resume", close)
	_button("New Game", func():
		new_game.emit()
		close())
	_button("Shadows on/off", func():
		var sun = get_parent().sun
		sun.shadow_enabled = not sun.shadow_enabled)
	_button("Quit", func(): get_tree().quit())
	open()

func _button(text: String, action: Callable) -> void:
	var b = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(420, 90)
	b.add_theme_font_size_override("font_size", 32)
	b.pressed.connect(action)
	box.add_child(b)

func open() -> void:
	visible = true
	get_tree().paused = true

func close() -> void:
	visible = false
	get_tree().paused = false
