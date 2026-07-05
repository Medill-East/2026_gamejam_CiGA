extends Node2D

const DrivingModel = preload("res://scripts/driving_model.gd")
const ENDING_LINE := "不要忘记你从哪里来\n不要忘记你要到哪里去"

var model = DrivingModel.new()
var time_alive := 0.0
var audio_player: AudioStreamPlayer
var audio_playback: AudioStreamGeneratorPlayback
var finish_sound_played := false
var crash_sound_played := false


func _ready() -> void:
	model.reset()
	_setup_audio()
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	if Input.is_action_just_pressed("restart"):
		model.reset()
		time_alive = 0.0
		finish_sound_played = false
		crash_sound_played = false

	var steer = Input.get_action_strength("steer_right") - Input.get_action_strength("steer_left")
	model.tick(delta, steer)
	time_alive += delta

	if model.is_crashed() and not crash_sound_played:
		crash_sound_played = true
		_play_tone(140.0, 0.45, 0.24)
	if model.is_finished() and not finish_sound_played:
		finish_sound_played = true
		_play_flatline()

	queue_redraw()


func _draw() -> void:
	var size = get_viewport_rect().size
	var progress = model.get_progress()
	var focus = model.get_camera_focus()
	_draw_world(size, progress, focus)
	_draw_star(size, progress, focus)
	_draw_road(size, progress, focus)
	_draw_car(size, focus)
	_draw_state_overlay(size)


func _draw_world(size: Vector2, progress: float, focus: float) -> void:
	var sky_start = Color(0.035, 0.038, 0.042)
	var sky_mid = Color(0.13, 0.16, 0.17)
	var sky_final = Color(0.03, 0.035, 0.045)
	var sky = sky_start.lerp(sky_mid, smoothstep(0.05, 0.5, progress)).lerp(sky_final, smoothstep(0.72, 1.0, progress))
	draw_rect(Rect2(Vector2.ZERO, size), sky)

	var horizon = _horizon_y(size, focus)
	var ground = Color(0.08, 0.09, 0.08).lerp(Color(0.13, 0.17, 0.11), smoothstep(0.1, 0.5, progress))
	draw_rect(Rect2(Vector2(0, horizon), Vector2(size.x, size.y - horizon)), ground)

	if progress > 0.5:
		var stadium_alpha = smoothstep(0.5, 0.78, progress)
		var stand_color = Color(0.2, 0.2, 0.22, stadium_alpha)
		draw_rect(Rect2(Vector2(0, horizon - 28), Vector2(size.x, 56)), stand_color)
		for i in range(64):
			var x = fmod(float(i) * 37.0 + time_alive * 20.0, size.x)
			var c = Color(0.55, 0.5, 0.45, stadium_alpha * 0.55)
			draw_rect(Rect2(Vector2(x, horizon - 14 + (i % 4) * 7), Vector2(8, 3)), c)

	for i in range(24):
		var x = fmod(float(i) * 83.0 - model.distance * 0.035, size.x)
		var y = horizon + 28.0 + float(i % 5) * 62.0
		var a = 0.16 * (1.0 - focus) * (1.0 - smoothstep(0.55, 0.9, progress))
		draw_line(Vector2(x, y), Vector2(x + 18.0, y - 24.0), Color(0.75, 0.74, 0.68, a), 2.0)


func _draw_star(size: Vector2, progress: float, focus: float) -> void:
	var brightness = model.get_star_brightness()
	var horizon = _horizon_y(size, focus)
	var star_offset = (model.get_road_center_at(model.distance + 520.0) - model.car_x) * 120.0 * (1.0 - focus * 0.45)
	var pos = Vector2(size.x * 0.5 + star_offset, horizon - 72.0 - 18.0 * focus)
	var glow = 18.0 + 64.0 * brightness
	draw_circle(pos, glow, Color(1.0, 0.96, 0.68, brightness * 0.12))
	draw_circle(pos, 4.0 + 7.0 * brightness, Color(1.0, 0.98, 0.78, brightness))
	var arm = 8.0 + 20.0 * brightness
	draw_line(pos + Vector2(-arm, 0), pos + Vector2(arm, 0), Color(1.0, 0.98, 0.78, brightness), 2.0)
	draw_line(pos + Vector2(0, -arm), pos + Vector2(0, arm), Color(1.0, 0.98, 0.78, brightness), 2.0)


func _draw_road(size: Vector2, progress: float, focus: float) -> void:
	var horizon = _horizon_y(size, focus)
	var segments = 42
	var prev_left := Vector2.ZERO
	var prev_right := Vector2.ZERO
	var prev_center := Vector2.ZERO
	for i in range(segments, -1, -1):
		var t = float(i) / float(segments)
		var near = 1.0 - t
		var d = model.distance + t * 2450.0
		var y = horizon + pow(near, 1.72) * (size.y - horizon + 110.0)
		var road_width = lerpf(42.0, size.x * 0.78, pow(near, 1.18))
		var center_offset = (model.get_road_center_at(d) - model.car_x) * road_width * (0.55 + near * 0.55)
		var center = Vector2(size.x * 0.5 + center_offset, y)
		var left = center + Vector2(-road_width * 0.5, 0)
		var right = center + Vector2(road_width * 0.5, 0)

		if i < segments:
			var stripe = int((d / 180.0)) % 2 == 0
			var road_color = Color(0.11, 0.11, 0.11).lerp(Color(0.19, 0.18, 0.16), smoothstep(0.16, 0.72, progress))
			if stripe:
				road_color = road_color.lightened(0.035)
			draw_colored_polygon(PackedVector2Array([left, right, prev_right, prev_left]), road_color)
			draw_line(left, prev_left, Color(0.86, 0.82, 0.62, 0.55), maxf(1.0, near * 5.0))
			draw_line(right, prev_right, Color(0.86, 0.82, 0.62, 0.55), maxf(1.0, near * 5.0))
			if stripe:
				draw_line(center, prev_center, Color(0.92, 0.9, 0.76, 0.55), maxf(1.0, near * 4.0))
		prev_left = left
		prev_right = right
		prev_center = center


func _draw_car(size: Vector2, focus: float) -> void:
	var car_alpha = 1.0 - smoothstep(0.34, 0.9, focus)
	if car_alpha <= 0.02:
		return
	var base = Vector2(size.x * 0.5, size.y - 92.0)
	var car_w = lerpf(92.0, 34.0, focus)
	var car_h = lerpf(58.0, 18.0, focus)
	var body = Color(0.08, 0.08, 0.08, car_alpha)
	var edge = Color(0.82, 0.78, 0.62, car_alpha * 0.65)
	draw_colored_polygon(PackedVector2Array([
		base + Vector2(-car_w * 0.5, car_h * 0.2),
		base + Vector2(-car_w * 0.25, -car_h * 0.45),
		base + Vector2(car_w * 0.25, -car_h * 0.45),
		base + Vector2(car_w * 0.5, car_h * 0.2),
		base + Vector2(car_w * 0.32, car_h * 0.48),
		base + Vector2(-car_w * 0.32, car_h * 0.48),
	]), body)
	draw_line(base + Vector2(-car_w * 0.42, car_h * 0.25), base + Vector2(car_w * 0.42, car_h * 0.25), edge, 2.0)


func _draw_state_overlay(size: Vector2) -> void:
	if model.is_crashed():
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0.0, 0.0, 0.5))
		_draw_center_text(size, "偏离了路\n按 R 重新开始", Color(0.96, 0.88, 0.82), 42)
		return

	if model.is_finished():
		var white = smoothstep(0.0, 2.4, model.ending_time)
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, white))
		if model.ending_time > 1.0:
			_draw_center_text(size, ENDING_LINE, Color(0.02, 0.02, 0.02, white), 34)
		return

	var danger = model.get_danger()
	if danger > 0.72:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.8, 0.02, 0.01, (danger - 0.72) * 0.38))


func _draw_center_text(size: Vector2, text: String, color: Color, font_size: int) -> void:
	var lines = text.split("\n")
	var y = size.y * 0.5 - float(lines.size() - 1) * font_size * 0.65
	for line in lines:
		var width = ThemeDB.fallback_font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
		draw_string(ThemeDB.fallback_font, Vector2(size.x * 0.5 - width * 0.5, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, color)
		y += font_size * 1.35


func _horizon_y(size: Vector2, focus: float) -> float:
	return lerpf(size.y * 0.42, size.y * 0.34, focus)


func _setup_audio() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var stream = AudioStreamGenerator.new()
	stream.mix_rate = 22050.0
	stream.buffer_length = 0.5
	audio_player = AudioStreamPlayer.new()
	audio_player.stream = stream
	add_child(audio_player)
	audio_player.play()
	audio_playback = audio_player.get_stream_playback()


func _play_tone(freq: float, duration: float, volume: float) -> void:
	if audio_playback == null:
		return
	var rate = 22050
	var frames = int(duration * rate)
	for i in range(frames):
		var t = float(i) / float(rate)
		var env = 1.0 - clampf(t / duration, 0.0, 1.0)
		var sample = sin(TAU * freq * t) * volume * env
		audio_playback.push_frame(Vector2(sample, sample))


func _play_flatline() -> void:
	_play_tone(880.0, 1.8, 0.18)
