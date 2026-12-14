extends CanvasLayer
# Mini-map, day/night cycle and generated sound effects.

var main
var radar: Control
var engine: AudioStreamPlayer
var siren: AudioStreamPlayer
var shot: AudioStreamPlayer
var clock = 0.25
var was_firing = false

func _ready() -> void:
	main = get_parent()
	radar = Control.new()
	radar.size = Vector2(220, 220)
	radar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	radar.draw.connect(_draw_map)
	add_child(radar)
	engine = _sound(0.25, true, func(t): return (fmod(t * 60.0, 1.0) - 0.5) * 0.25)
	siren = _sound(1.0, true, func(t): return sin(TAU * t * (600.0 if t < 0.5 else 800.0)) * 0.15)
	shot = _sound(0.15, false, func(t): return randf_range(-0.5, 0.5) * (1.0 - t / 0.15))

func _sound(length: float, loop: bool, wave: Callable) -> AudioStreamPlayer:
	var rate = 22050
	var data = PackedByteArray()
	data.resize(int(rate * length) * 2)
	for i in int(rate * length):
		data.encode_s16(i * 2, int(wave.call(float(i) / rate) * 32000))
	var s = AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = rate
	s.data = data
	if loop:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = int(rate * length)
	var p = AudioStreamPlayer.new()
	p.stream = s
	add_child(p)
	return p

func _process(delta: float) -> void:
	radar.position = Vector2(get_viewport().get_visible_rect().size.x - 420, 20)
	radar.queue_redraw()
	# One full day lasts four minutes.
	clock = fmod(clock + delta / 240.0, 1.0)
	var light = clampf(sin(clock * TAU) * 0.8 + 0.6, 0.15, 1.0)
	main.sun.light_energy = light
	for child in main.get_children():
		if child is WorldEnvironment:
			child.environment.background_color = Color(0.04, 0.05, 0.14).lerp(Color(0.95, 0.6, 0.45), light)
	if main.driving:
		engine.pitch_scale = 1.0 + absf(main.driving.speed) / 15.0
		if not engine.playing:
			engine.play()
	else:
		engine.stop()
	if main.wanted > 0 and not siren.playing:
		siren.play()
	elif main.wanted == 0:
		siren.stop()
	var firing = "FIRE" in main.hud.held.values() or Input.is_key_pressed(KEY_F)
	if firing and not was_firing and not main.driving:
		shot.play()
	was_firing = firing

func _draw_map() -> void:
	radar.draw_circle(Vector2(110, 110), 110, Color(0, 0, 0, 0.55))
	_dot(main.marker.global_position, Color.YELLOW, true)
	for c in main.cops:
		_dot(c.global_position, Color.RED, false)
	for g in main.gang:
		_dot(g.global_position, Color.GREEN, false)
	for c in main.cars:
		_dot(c.global_position, Color.DEEP_SKY_BLUE, false)
	radar.draw_circle(Vector2(110, 110), 7, Color.WHITE)

# Up on the map is the way the camera faces.
func _dot(at: Vector3, color: Color, edge: bool) -> void:
	var rel = at - main._body().global_position
	var v = Vector2(rel.x, rel.z).rotated(main.cam_yaw) * 1.2
	if v.length() > 100.0:
		if not edge:
			return
		v = v.limit_length(100.0)
	radar.draw_circle(Vector2(110, 110) + v, 6, color)
