extends Node2D

const DrivingModel = preload("res://scripts/driving_model.gd")
const ENDING_LINE := "不要忘记你从哪里来\n不要忘记你要到哪里去"

var model = DrivingModel.new()
var time_alive := 0.0
var enable_audio := true
var audio_player: AudioStreamPlayer
var audio_playback: AudioStreamGeneratorPlayback
var finish_sound_played := false
var crash_sound_played := false
var engine_phase := 0.0
var rumble_phase := 0.0
var camera_heading := 0.0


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
		camera_heading = 0.0

	var steer = Input.get_action_strength("steer_right") - Input.get_action_strength("steer_left")
	model.tick(delta, steer)
	camera_heading = lerpf(camera_heading, model.heading_angle, 1.0 - exp(-delta * 2.6))
	time_alive += delta

	if model.is_crashed() and not crash_sound_played:
		crash_sound_played = true
		_play_tone(140.0, 0.45, 0.24)
	if model.is_finished() and not finish_sound_played:
		finish_sound_played = true
		_play_flatline()

	_push_engine_audio(delta)
	queue_redraw()


func _draw() -> void:
	var size = get_viewport_rect().size
	var progress = model.get_progress()
	var focus = model.get_camera_focus()
	var camera_distance = model.get_camera_distance()
	_draw_world(size, progress, focus)
	_draw_star(size, progress, focus)
	_draw_road(size, progress, focus, camera_distance)
	_draw_origin_shadow(size, focus)
	_draw_finish_gate(size, progress, focus)
	_draw_car(size, focus)
	_draw_state_overlay(size)


func _draw_world(size: Vector2, progress: float, focus: float) -> void:
	var sky_start = Color(0.028, 0.028, 0.03)
	var sky_mid = Color(0.12, 0.15, 0.14)
	var sky_final = Color(0.026, 0.028, 0.038)
	var sky = sky_start.lerp(sky_mid, smoothstep(0.05, 0.5, progress)).lerp(sky_final, smoothstep(0.72, 1.0, progress))
	draw_rect(Rect2(Vector2.ZERO, size), sky)

	var horizon = _horizon_y(size, focus)
	var ground = Color(0.075, 0.075, 0.072).lerp(Color(0.12, 0.16, 0.10), smoothstep(0.1, 0.5, progress))
	draw_rect(Rect2(Vector2(0, horizon), Vector2(size.x, size.y - horizon)), ground)

	var complexity = model.get_road_complexity_at_progress(progress)
	if complexity > 0.02:
		_draw_branch_noise(size, horizon, complexity)
	elif progress < 0.18:
		_draw_old_wilderness_paths(size, horizon, 1.0 - smoothstep(0.08, 0.18, progress))

	if progress > 0.5:
		var stadium_alpha = smoothstep(0.5, 0.78, progress)
		var stand_color = Color(0.2, 0.2, 0.22, stadium_alpha)
		draw_rect(Rect2(Vector2(0, horizon - 28), Vector2(size.x, 56)), stand_color)
		draw_line(Vector2(0, horizon + 12), Vector2(size.x, horizon + 12), Color(0.65, 0.62, 0.52, stadium_alpha * 0.55), 3.0)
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


func _draw_road(size: Vector2, progress: float, focus: float, camera_distance: float) -> void:
	var horizon = _horizon_y(size, focus)
	var segments = 42
	var prev_left := Vector2.ZERO
	var prev_right := Vector2.ZERO
	var prev_center := Vector2.ZERO
	for i in range(segments, -1, -1):
		var t = float(i) / float(segments)
		var near = 1.0 - t
		var d = model.distance + t * 2450.0
		var y = horizon + pow(near, lerpf(1.82, 1.38, focus)) * (size.y - horizon + 150.0)
		var near_width = size.x * lerpf(0.78, 1.12, 1.0 - camera_distance)
		var road_width = lerpf(38.0, near_width, pow(near, lerpf(1.2, 0.92, focus)))
		var heading_push = -camera_heading * road_width * (0.28 + near * 1.15)
		var center_offset = (model.get_road_center_at(d) - model.car_x) * road_width * (0.55 + near * 0.55) + heading_push
		var center = Vector2(size.x * 0.5 + center_offset, y)
		var left = center + Vector2(-road_width * 0.5, 0)
		var right = center + Vector2(road_width * 0.5, 0)

		if i < segments:
			var stripe = int((d / 180.0)) % 2 == 0
			var road_color = Color(0.105, 0.105, 0.102).lerp(Color(0.18, 0.17, 0.15), smoothstep(0.16, 0.72, progress))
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
	var third_person_alpha = 1.0 - smoothstep(0.42, 0.72, focus)
	if third_person_alpha > 0.02:
		var base = Vector2(size.x * 0.5, size.y - lerpf(88.0, 122.0, focus))
		var car_w = lerpf(96.0, 122.0, focus)
		var car_h = lerpf(58.0, 70.0, focus)
		var angle = clampf((model.heading_angle - camera_heading) * 2.4 + camera_heading * 0.25, -0.52, 0.52)
		var body = Color(0.075, 0.072, 0.066, third_person_alpha)
		var edge = Color(0.9, 0.84, 0.58, third_person_alpha * 0.85)
		_draw_rotated_polygon(base, [
			Vector2(-car_w * 0.5, car_h * 0.22),
			Vector2(-car_w * 0.27, -car_h * 0.46),
			Vector2(car_w * 0.27, -car_h * 0.46),
			Vector2(car_w * 0.5, car_h * 0.22),
			Vector2(car_w * 0.34, car_h * 0.5),
			Vector2(-car_w * 0.34, car_h * 0.5),
		], angle, body)
		_draw_rotated_line(base, Vector2(-car_w * 0.42, car_h * 0.25), Vector2(car_w * 0.42, car_h * 0.25), angle, edge, 2.0)
		var wheel_color = Color(0.18, 0.17, 0.14, third_person_alpha)
		var front_turn = clampf(model.steer_angle * 1.4, -0.48, 0.48)
		_draw_wheel(base, Vector2(-car_w * 0.38, -car_h * 0.2), angle + front_turn, wheel_color, car_w * 0.13, car_h * 0.28)
		_draw_wheel(base, Vector2(car_w * 0.38, -car_h * 0.2), angle + front_turn, wheel_color, car_w * 0.13, car_h * 0.28)
		_draw_wheel(base, Vector2(-car_w * 0.4, car_h * 0.28), angle, wheel_color, car_w * 0.14, car_h * 0.3)
		_draw_wheel(base, Vector2(car_w * 0.4, car_h * 0.28), angle, wheel_color, car_w * 0.14, car_h * 0.3)
		_draw_tire_traces(base, car_w, car_h, angle, third_person_alpha)

	var hood_alpha = smoothstep(0.36, 0.76, focus)
	if hood_alpha > 0.02:
		var yaw = clampf(camera_heading * 135.0, -100.0, 100.0)
		var hood_h = lerpf(96.0, 170.0, hood_alpha)
		var hood_w = lerpf(size.x * 0.56, size.x * 0.94, hood_alpha)
		var y = size.y - hood_h * 0.62
		draw_colored_polygon(PackedVector2Array([
			Vector2(size.x * 0.5 - hood_w * 0.5 + yaw, size.y),
			Vector2(size.x * 0.5 - hood_w * 0.2 + yaw * 0.28, y),
			Vector2(size.x * 0.5 + hood_w * 0.2 + yaw * 0.28, y),
			Vector2(size.x * 0.5 + hood_w * 0.5 + yaw, size.y),
		]), Color(0.035, 0.034, 0.032, hood_alpha * 0.92))
		draw_line(Vector2(size.x * 0.5 + yaw * 0.28, y + 12.0), Vector2(size.x * 0.5 + yaw, size.y), Color(0.8, 0.76, 0.58, hood_alpha * 0.32), 2.0)
		draw_arc(Vector2(size.x * 0.5 + yaw * 0.25, size.y - 42.0), 48.0, PI, TAU, 18, Color(0.78, 0.74, 0.58, hood_alpha * 0.55), 4.0)
		var steer_mark = clampf(model.steer_angle * 120.0, -60.0, 60.0)
		draw_line(Vector2(size.x * 0.5 + yaw * 0.25, size.y - 42.0), Vector2(size.x * 0.5 + yaw * 0.25 + steer_mark, size.y - 72.0), Color(0.78, 0.74, 0.58, hood_alpha * 0.48), 3.0)


func _draw_origin_shadow(size: Vector2, focus: float) -> void:
	var shadow = model.get_shadow_state()
	if not bool(shadow.visible):
		return
	var alpha = float(shadow.opacity)
	var base_y = lerpf(size.y * 0.71, size.y * 0.58, focus)
	var lateral = (float(shadow.car_x) - model.car_x) * size.x * 0.22 + lerpf(90.0, 190.0, alpha)
	var base = Vector2(size.x * 0.5 + lateral, base_y)
	var scale = lerpf(0.78, 0.56, focus)
	var angle = clampf(float(shadow.heading_angle) * 1.2, -0.32, 0.32)
	var body = Color(0.0, 0.0, 0.0, alpha * 0.58)
	var edge = Color(0.95, 0.9, 0.65, alpha * 0.58)
	var w = 86.0 * scale
	var h = 50.0 * scale
	_draw_rotated_polygon(base, [
		Vector2(-w * 0.5, h * 0.2),
		Vector2(-w * 0.25, -h * 0.45),
		Vector2(w * 0.25, -h * 0.45),
		Vector2(w * 0.5, h * 0.2),
		Vector2(w * 0.32, h * 0.5),
		Vector2(-w * 0.32, h * 0.5),
	], angle, body)
	_draw_rotated_line(base, Vector2(-w * 0.42, h * 0.25), Vector2(w * 0.42, h * 0.25), angle, edge, 1.5)
	draw_line(base + Vector2(0, h * 0.5), Vector2(size.x * 0.5, size.y * 0.94), Color(0.0, 0.0, 0.0, alpha * 0.2), 4.0)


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
	return lerpf(size.y * 0.42, size.y * 0.38, focus)


func _draw_branch_noise(size: Vector2, horizon: float, complexity: float) -> void:
	for side in [-1.0, 1.0]:
		for i in range(4):
			var start_x = size.x * 0.5 + side * (40.0 + float(i) * 24.0)
			var end_x = size.x * 0.5 + side * (size.x * (0.28 + float(i) * 0.12))
			var y0 = horizon + 28.0 + float(i) * 20.0
			var y1 = horizon + 220.0 + float(i) * 64.0
			var width = 26.0 + float(i) * 18.0
			var branch_alpha = complexity * (0.2 - float(i) * 0.032)
			draw_line(Vector2(start_x, y0), Vector2(end_x, y1), Color(0.12, 0.12, 0.115, branch_alpha), width)
			draw_line(Vector2(start_x, y0), Vector2(end_x, y1), Color(0.72, 0.68, 0.52, complexity * 0.16), 2.0)


func _draw_old_wilderness_paths(size: Vector2, horizon: float, alpha: float) -> void:
	for side in [-1.0, 1.0]:
		for i in range(2):
			var x0 = size.x * 0.5 + side * (80.0 + float(i) * 76.0)
			var x1 = size.x * 0.5 + side * (size.x * (0.24 + float(i) * 0.16))
			draw_line(Vector2(x0, horizon + 18.0), Vector2(x1, size.y), Color(0.64, 0.61, 0.47, alpha * 0.11), 3.0)


func _draw_finish_gate(size: Vector2, progress: float, focus: float) -> void:
	if progress < 0.82 or model.is_finished():
		return
	var a = smoothstep(0.82, 0.98, progress)
	var horizon = _horizon_y(size, focus)
	var y = lerpf(horizon + 86.0, size.y * 0.78, a)
	var w = lerpf(size.x * 0.12, size.x * 0.95, a)
	var c = Color(1.0, 0.96, 0.74, a)
	for i in range(16):
		var x = size.x * 0.5 - w * 0.5 + w * float(i) / 15.0
		var h = 12.0 + float(i % 2) * 12.0
		draw_rect(Rect2(Vector2(x, y - h * 0.5), Vector2(w / 18.0, h)), c)
	draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.96, 0.74, smoothstep(0.94, 1.0, progress) * 0.18))


func _draw_rotated_polygon(center: Vector2, local_points: Array[Vector2], angle: float, color: Color) -> void:
	var points := PackedVector2Array()
	for point in local_points:
		points.append(center + point.rotated(angle))
	draw_colored_polygon(points, color)


func _draw_rotated_line(center: Vector2, a: Vector2, b: Vector2, angle: float, color: Color, width: float) -> void:
	draw_line(center + a.rotated(angle), center + b.rotated(angle), color, width)


func _draw_wheel(center: Vector2, local_pos: Vector2, angle: float, color: Color, wheel_w: float, wheel_h: float) -> void:
	var body_angle = clampf((model.heading_angle - camera_heading) * 2.4 + camera_heading * 0.25, -0.52, 0.52)
	var pos = center + local_pos.rotated(body_angle)
	_draw_rotated_polygon(pos, [
		Vector2(-wheel_w * 0.5, -wheel_h * 0.5),
		Vector2(wheel_w * 0.5, -wheel_h * 0.5),
		Vector2(wheel_w * 0.5, wheel_h * 0.5),
		Vector2(-wheel_w * 0.5, wheel_h * 0.5),
	], angle, color)
	_draw_rotated_line(pos, Vector2(0.0, -wheel_h * 0.42), Vector2(0.0, wheel_h * 0.42), angle, Color(0.92, 0.86, 0.58, color.a * 0.5), 1.2)


func _draw_tire_traces(base: Vector2, car_w: float, car_h: float, angle: float, alpha: float) -> void:
	var trace_alpha = clampf(absf(model.lateral_velocity) * 0.22 + absf(model.steer_angle) * 0.18, 0.0, 0.35) * alpha
	if trace_alpha <= 0.01:
		return
	var rear_left = base + Vector2(-car_w * 0.38, car_h * 0.46).rotated(angle)
	var rear_right = base + Vector2(car_w * 0.38, car_h * 0.46).rotated(angle)
	var backward = Vector2(0.0, 1.0).rotated(angle) * (42.0 + absf(model.lateral_velocity) * 16.0)
	var c = Color(0.02, 0.018, 0.014, trace_alpha)
	draw_line(rear_left, rear_left + backward, c, 3.0)
	draw_line(rear_right, rear_right + backward, c, 3.0)


func _setup_audio() -> void:
	if not enable_audio or DisplayServer.get_name() == "headless":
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


func _push_engine_audio(delta: float) -> void:
	if audio_playback == null:
		return
	var frames_needed = audio_playback.get_frames_available()
	if frames_needed <= 0:
		return
	var rate = 22050.0
	var progress = model.get_progress()
	var speed_ratio = clampf(model.speed / model.MAX_SPEED, 0.0, 1.0)
	var danger = model.get_danger()
	var volume = 0.015 + speed_ratio * 0.045
	if model.is_crashed() or model.is_finished():
		volume *= 0.16
	for i in range(min(frames_needed, int(rate * delta) + 512)):
		engine_phase = fmod(engine_phase + (52.0 + speed_ratio * 95.0) / rate, 1.0)
		rumble_phase = fmod(rumble_phase + (9.0 + speed_ratio * 22.0) / rate, 1.0)
		var engine = sin(TAU * engine_phase) * volume
		var rumble = sin(TAU * rumble_phase) * volume * 0.55
		var crowd = sin(TAU * (engine_phase * 3.7 + progress * 0.2)) * smoothstep(0.55, 0.9, progress) * 0.018
		var warning = sin(TAU * engine_phase * 5.0) * danger * danger * 0.02
		var sample = engine + rumble + crowd + warning
		audio_playback.push_frame(Vector2(sample, sample))
