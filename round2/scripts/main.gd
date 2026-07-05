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
var heartbeat_phase := 0.0
var camera_angle := 0.0
var camera_pos := Vector2.ZERO


func _ready() -> void:
	model.reset()
	camera_angle = model.heading_angle
	camera_pos = model.car_pos
	_setup_audio()
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	if Input.is_action_just_pressed("restart"):
		model.reset()
		time_alive = 0.0
		finish_sound_played = false
		crash_sound_played = false
		camera_angle = model.heading_angle
		camera_pos = model.car_pos

	var steer = Input.get_action_strength("steer_right") - Input.get_action_strength("steer_left")
	var throttle = 0.86
	var brake = 0.0
	if InputMap.has_action("accelerate"):
		throttle = maxf(throttle, Input.get_action_strength("accelerate"))
	if InputMap.has_action("brake"):
		brake = Input.get_action_strength("brake")
	model.tick(delta, steer, throttle, brake)
	_update_camera(delta)
	time_alive += delta

	if model.is_crashed() and not crash_sound_played:
		crash_sound_played = true
		_play_tone(132.0, 0.42, 0.24)
	if model.is_finished() and not finish_sound_played:
		finish_sound_played = true
		_play_flatline()

	_push_engine_audio(delta)
	queue_redraw()


func _update_camera(delta: float) -> void:
	var focus = model.get_camera_focus()
	var camera_follow_rate = lerpf(0.95, 5.2, focus)
	camera_angle = lerp_angle(camera_angle, model.heading_angle, 1.0 - exp(-delta * camera_follow_rate))
	var lateral_follow_rate = lerpf(1.15, 6.4, focus)
	var turn_bias = clampf(model.steer_angle / DrivingModel.MAX_STEER_ANGLE, -1.0, 1.0) * lerpf(96.0, 34.0, focus)
	camera_pos.x = lerpf(camera_pos.x, model.car_pos.x - turn_bias, 1.0 - exp(-delta * lateral_follow_rate))
	camera_pos.y = model.car_pos.y


func _draw() -> void:
	var size = get_viewport_rect().size
	var progress = model.get_progress()
	var focus = model.get_camera_focus()
	var zoom = _world_zoom(focus)
	_draw_world(size, progress, focus, zoom)
	_draw_star(size, progress, focus, zoom)
	_draw_roads(size, progress, focus, zoom)
	_draw_origin_shadow(size, focus, zoom)
	_draw_finish_gate(size, progress, focus, zoom)
	_draw_car(size, focus)
	_draw_focus_pressure(size, progress, focus)
	_draw_state_overlay(size)


func _draw_world(size: Vector2, progress: float, focus: float, zoom: float) -> void:
	var sky = Color(0.026, 0.026, 0.028).lerp(Color(0.115, 0.15, 0.11), smoothstep(0.08, 0.42, progress))
	sky = sky.lerp(Color(0.028, 0.032, 0.044), smoothstep(0.74, 1.0, progress))
	draw_rect(Rect2(Vector2.ZERO, size), sky)
	var horizon = _horizon_y(size, focus)
	var topdown = _topdown_blend(focus)
	var ground_top = lerpf(horizon, 0.0, topdown)
	draw_rect(Rect2(Vector2(0, ground_top), Vector2(size.x, size.y - ground_top)), Color(0.045, 0.058, 0.04).lerp(Color(0.07, 0.09, 0.06), smoothstep(0.08, 0.5, progress)))

	var grid_alpha = (1.0 - smoothstep(0.42, 0.64, progress)) * lerpf(0.11, 0.025, focus)
	for i in range(-8, 9):
		var x0 = float(i) * 260.0
		_draw_world_line(Vector2(x0, model.car_pos.y - 900.0), Vector2(x0, model.car_pos.y + 1300.0), size, zoom, Color(0.72, 0.68, 0.48, grid_alpha), 1.0)
	for j in range(-4, 9):
		var y = floor(model.car_pos.y / 260.0) * 260.0 + float(j) * 260.0
		_draw_world_line(Vector2(-1600.0, y), Vector2(1600.0, y), size, zoom, Color(0.52, 0.58, 0.42, grid_alpha * 0.7), 1.0)

	if progress < 0.52:
		_draw_wilderness_marks(size, progress, focus, zoom)

	if progress > 0.5:
		_draw_stadium_marks(size, progress, zoom)


func _draw_wilderness_marks(size: Vector2, progress: float, focus: float, zoom: float) -> void:
	var alpha = (1.0 - smoothstep(0.42, 0.55, progress)) * lerpf(0.24, 0.08, focus)
	for i in range(34):
		var side = -1.0 if i % 2 == 0 else 1.0
		var x = side * (360.0 + float(i % 7) * 135.0)
		var y = model.car_pos.y + fmod(float(i) * 187.0 - model.distance * 0.18, 1700.0) - 520.0
		var p0 = Vector2(x, y)
		var p1 = Vector2(x + side * 18.0, y + 52.0)
		_draw_world_line(p0, p1, size, zoom, Color(0.64, 0.66, 0.42, alpha), 2.0)
	for side in [-1.0, 1.0]:
		for i in range(3):
			var x0 = side * (260.0 + float(i) * 185.0)
			var x1 = side * (540.0 + float(i) * 155.0)
			var y0 = model.car_pos.y - 420.0 + float(i) * 270.0
			var y1 = y0 + 860.0
			_draw_world_line(Vector2(x0, y0), Vector2(x1, y1), size, zoom, Color(0.52, 0.48, 0.34, alpha * 0.48), 3.0)


func _draw_stadium_marks(size: Vector2, progress: float, zoom: float) -> void:
	var a = smoothstep(0.5, 0.78, progress)
	for side in [-1.0, 1.0]:
		_draw_world_line(Vector2(side * 520.0, model.car_pos.y - 420.0), Vector2(side * 520.0, model.car_pos.y + 1420.0), size, zoom, Color(0.74, 0.68, 0.48, a * 0.52), 4.0)
		_draw_world_line(Vector2(side * 760.0, model.car_pos.y - 520.0), Vector2(side * 760.0, model.car_pos.y + 1380.0), size, zoom, Color(0.42, 0.42, 0.43, a * 0.38), 7.0)
	for i in range(36):
		var side = -1.0 if i % 2 == 0 else 1.0
		var y = model.car_pos.y + fmod(float(i) * 96.0 + model.distance * 0.55, 1600.0) - 460.0
		var p = _world_to_screen(Vector2(side * (830.0 + float(i % 4) * 52.0), y), size, zoom)
		var w = 18.0 + float(i % 3) * 8.0
		draw_rect(Rect2(p - Vector2(w * 0.5, 3.0), Vector2(w, 6.0)), Color(0.8, 0.74, 0.55, a * 0.42))
	var gate_alpha = smoothstep(0.48, 0.62, progress) * (1.0 - smoothstep(0.72, 0.86, progress))
	if gate_alpha > 0.01:
		var y_front = model.car_pos.y + lerpf(820.0, 1320.0, smoothstep(0.5, 0.7, progress))
		var left_bottom = _world_to_screen(Vector2(-640.0, y_front), size, zoom)
		var right_bottom = _world_to_screen(Vector2(640.0, y_front), size, zoom)
		var left_top = _world_to_screen(Vector2(-380.0, y_front + 420.0), size, zoom)
		var right_top = _world_to_screen(Vector2(380.0, y_front + 420.0), size, zoom)
		var c = Color(0.82, 0.76, 0.56, gate_alpha * 0.52)
		draw_line(left_bottom, left_top, c, 8.0, true)
		draw_line(right_bottom, right_top, c, 8.0, true)
		draw_line(left_top, right_top, c, 7.0, true)


func _draw_star(size: Vector2, progress: float, focus: float, zoom: float) -> void:
	var brightness = model.get_star_brightness()
	var pos = _world_to_screen(model.get_star_world_position(), size, zoom)
	pos.y = clampf(pos.y - 86.0, 42.0, _horizon_y(size, focus) - 22.0)
	pos.x = clampf(pos.x, 70.0, size.x - 70.0)
	# A warm distant light you steer toward — not a targeting reticle.
	var warm = Color(1.0, 0.93, 0.66)
	var glow = 24.0 + 120.0 * brightness
	draw_circle(pos, glow * 1.6, Color(warm.r, warm.g, warm.b, brightness * 0.05))
	draw_circle(pos, glow, Color(warm.r, warm.g, warm.b, brightness * 0.10))
	draw_circle(pos, glow * 0.45, Color(warm.r, warm.g, warm.b, brightness * 0.20))
	# faint diagonal twinkle (an X, so it reads as a star sparkle, never a crosshair)
	var ray = (10.0 + 40.0 * brightness) * 0.7
	var tw = Color(warm.r, warm.g, warm.b, brightness * 0.22)
	draw_line(pos + Vector2(-ray, -ray), pos + Vector2(ray, ray), tw, 1.5)
	draw_line(pos + Vector2(-ray, ray), pos + Vector2(ray, -ray), tw, 1.5)
	# hot core
	draw_circle(pos, 3.0 + 8.0 * brightness, Color(1.0, 0.99, 0.9, brightness))
	if progress < 0.22:
		draw_circle(pos, glow * 1.8, Color(warm.r, warm.g, warm.b, brightness * 0.03))


func _draw_roads(size: Vector2, progress: float, focus: float, zoom: float) -> void:
	var paths = model.get_road_paths()
	for path in paths:
		if int(path.id) == 0:
			continue
		var points := _visual_road_points(path.points)
		var body = _road_color(progress, int(path.id))
		var edge = Color(0.72, 0.66, 0.47, 0.64)
		_draw_road_ribbon(points, float(path.width), size, zoom, body, edge)
		_draw_road_caps(points, float(path.width), size, zoom, body)
	for path in paths:
		if int(path.id) != 0:
			continue
		var points := _visual_road_points(path.points)
		var body = _road_color(progress, int(path.id))
		var edge = Color(0.72, 0.66, 0.47, 0.64)
		_draw_road_ribbon(points, float(path.width), size, zoom, body, edge)
		_draw_road_caps(points, float(path.width), size, zoom, body)
	for path in paths:
		_draw_center_dashes(_visual_road_points(path.points), size, zoom, progress)


func _visual_road_points(points: PackedVector2Array) -> PackedVector2Array:
	if points.size() < 3:
		return points
	var closed = points[0].distance_to(points[points.size() - 1]) < 1.0
	var segment_count = points.size() - 1
	var result := PackedVector2Array()
	for i in range(segment_count):
		var p0 = _road_control_point(points, i - 1, closed)
		var p1 = _road_control_point(points, i, closed)
		var p2 = _road_control_point(points, i + 1, closed)
		var p3 = _road_control_point(points, i + 2, closed)
		var steps = maxi(3, int(ceil(p1.distance_to(p2) / 95.0)))
		for step in range(steps):
			if i > 0 and step == 0:
				continue
			var t = float(step) / float(steps)
			result.append(_catmull_rom(p0, p1, p2, p3, t))
	if closed:
		result.append(result[0])
	else:
		result.append(points[points.size() - 1])
	return result


func _road_control_point(points: PackedVector2Array, index: int, closed: bool) -> Vector2:
	if closed:
		var count = points.size() - 1
		return points[posmod(index, count)]
	return points[clampi(index, 0, points.size() - 1)]


func _catmull_rom(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, t: float) -> Vector2:
	var t2 = t * t
	var t3 = t2 * t
	return (p1 * 2.0 + (p2 - p0) * t + (p0 * 2.0 - p1 * 5.0 + p2 * 4.0 - p3) * t2 + (-p0 + p1 * 3.0 - p2 * 3.0 + p3) * t3) * 0.5


func _draw_road_caps(points: PackedVector2Array, half_width: float, size: Vector2, zoom: float, body: Color) -> void:
	for point in points:
		var local = _camera_space(point)
		if local.y < 80.0 or local.y > 2600.0:
			continue
		var radius = clampf(_road_width_at_depth(local.y, half_width, zoom) * 0.3, 4.0, 92.0)
		var cap = body
		cap.a *= 0.82
		draw_circle(_world_to_screen(point, size, zoom), radius, cap)


func _draw_road_ribbon(points: PackedVector2Array, half_width: float, size: Vector2, zoom: float, body: Color, edge: Color) -> void:
	var samples: Array[Dictionary] = []
	for i in range(points.size() - 1):
		var a = points[i]
		var b = points[i + 1]
		var segment = b - a
		var length = segment.length()
		if length <= 1.0:
			continue
		var tangent = segment / length
		var right = Vector2(tangent.y, -tangent.x).normalized()
		var steps = maxi(1, int(ceil(length / 120.0)))
		for step in range(steps + 1):
			if i > 0 and step == 0:
				continue
			var t = float(step) / float(steps)
			var center = a.lerp(b, t)
			var local = _camera_space(center)
			if local.y < 35.0 or local.y > 2600.0:
				continue
			var left = _world_to_screen(center - right * half_width, size, zoom)
			var right_point = _world_to_screen(center + right * half_width, size, zoom)
			var center_screen = _world_to_screen(center, size, zoom)
			samples.append({
				"left": left,
				"right": right_point,
				"center": center_screen,
				"depth": local.y,
			})
	for i in range(samples.size() - 2, -1, -1):
		var near = samples[i]
		var far = samples[i + 1]
		var road_width = clampf(_road_width_at_depth((float(near.depth) + float(far.depth)) * 0.5, half_width, zoom), 5.0, 420.0)
		draw_line(near.center, far.center, body, road_width, true)
		var edge_width = clampf(_depth_width(float(near.depth), zoom) * 0.032, 1.0, 4.0)
		draw_line(near.left, far.left, edge, edge_width, true)
		draw_line(near.right, far.right, edge, edge_width, true)


func _draw_center_dashes(points: PackedVector2Array, size: Vector2, zoom: float, progress: float) -> void:
	for i in range(points.size() - 1):
		var a = points[i]
		var b = points[i + 1]
		var segment = b - a
		var length = segment.length()
		if length <= 1.0:
			continue
		var direction = segment / length
		var d = 0.0
		while d < length:
			var p0 = a + direction * d
			var p1 = a + direction * minf(d + 58.0, length)
			var local = _camera_space((p0 + p1) * 0.5)
			if local.y > 55.0 and local.y < 2400.0:
				_draw_world_line(p0, p1, size, zoom, Color(0.94, 0.9, 0.68, 0.46 + smoothstep(0.52, 0.95, progress) * 0.14), clampf(_depth_width(local.y, zoom) * 0.018, 1.1, 4.0))
			d += 150.0


func _draw_origin_shadow(size: Vector2, focus: float, zoom: float) -> void:
	var shadow = model.get_shadow_state()
	if not bool(shadow.visible):
		return
	var alpha = float(shadow.opacity)
	var pos = _world_to_screen(Vector2(shadow.car_pos), size, zoom)
	var angle = float(shadow.heading_angle) - camera_angle
	_draw_car_body(pos, angle, model.steer_angle * 0.2, Color(0.0, 0.0, 0.0, alpha * 0.38), Color(0.95, 0.9, 0.65, alpha * 0.45), 0.82)


func _draw_finish_gate(size: Vector2, progress: float, focus: float, zoom: float) -> void:
	if progress < 0.76 or model.is_finished():
		return
	var a = smoothstep(0.76, 0.98, progress)
	var left = _world_to_screen(Vector2(-260.0, model.FINISH_DISTANCE), size, zoom)
	var right = _world_to_screen(Vector2(260.0, model.FINISH_DISTANCE), size, zoom)
	var c = Color(1.0, 0.96, 0.74, a)
	draw_line(left, right, c, 8.0, true)
	for i in range(10):
		var t = float(i) / 9.0
		var p = left.lerp(right, t)
		draw_rect(Rect2(p - Vector2(7.0, 16.0), Vector2(14.0, 32.0)), c)
	draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.96, 0.74, smoothstep(0.94, 1.0, progress) * 0.16))


func _draw_car(size: Vector2, focus: float) -> void:
	var pos = _world_to_screen(model.car_pos, size, _world_zoom(focus))
	var angle = wrapf(model.heading_angle - camera_angle, -PI, PI)
	var topdown = _topdown_blend(focus)
	var third_person_alpha = maxf(topdown * 0.96, 1.0 - smoothstep(0.7, 0.92, focus))
	if third_person_alpha > 0.02:
		var body_scale = lerpf(0.82, 1.2, 1.0 - topdown * 0.45)
		var visual_angle = angle + model.steer_angle * lerpf(0.18, 0.05, focus)
		_draw_tire_traces(pos, visual_angle, body_scale, third_person_alpha)
		_draw_car_body(pos, visual_angle, model.steer_angle, Color(0.07, 0.064, 0.056, third_person_alpha), Color(0.96, 0.88, 0.54, third_person_alpha * 0.92), body_scale)
	_draw_hood(size, focus)

	var speed_alpha = clampf(model.speed / model.MAX_SPEED, 0.0, 1.0)
	for i in range(9):
		var offset = (float(i) - 4.0) * 46.0
		var y = size.y * 0.78 + fmod(time_alive * (260.0 + model.speed * 1.1) + float(i) * 61.0, 180.0)
		draw_line(Vector2(size.x * 0.5 + offset, y), Vector2(size.x * 0.5 + offset * 1.15, y + 78.0), Color(0.96, 0.9, 0.62, 0.07 * speed_alpha), 2.0)


func _draw_focus_pressure(size: Vector2, progress: float, focus: float) -> void:
	var vignette = _focus_vignette_alpha(focus)
	if vignette > 0.01:
		for i in range(7):
			var t = float(i) / 6.0
			var band = lerpf(0.035, 0.24, t) * size.x * focus
			var alpha = vignette * (1.0 - t * 0.72)
			draw_rect(Rect2(Vector2.ZERO, Vector2(band, size.y)), Color(0.0, 0.0, 0.0, alpha))
			draw_rect(Rect2(Vector2(size.x - band, 0.0), Vector2(band, size.y)), Color(0.0, 0.0, 0.0, alpha))
		var top_alpha = vignette * smoothstep(0.45, 0.95, focus) * 0.55
		draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, size.y * 0.1)), Color(0.0, 0.0, 0.0, top_alpha))
	var pressure = _speed_pressure_alpha(progress, clampf(model.speed / DrivingModel.MAX_SPEED, 0.0, 1.0))
	if pressure <= 0.01:
		return
	for i in range(14):
		var side = -1.0 if i % 2 == 0 else 1.0
		var lane = float(i / 2) / 7.0
		var x0 = size.x * 0.5 + side * lerpf(size.x * 0.18, size.x * 0.48, lane)
		var y0 = fmod(time_alive * lerpf(560.0, 980.0, pressure) + float(i) * 79.0, size.y + 220.0) - 130.0
		var x1 = x0 + side * lerpf(26.0, 96.0, focus)
		var y1 = y0 + lerpf(80.0, 170.0, focus)
		draw_line(Vector2(x0, y0), Vector2(x1, y1), Color(0.95, 0.9, 0.62, pressure * 0.16), 2.2, true)


func _focus_vignette_alpha(focus: float) -> float:
	return smoothstep(0.22, 0.92, focus) * 0.24


func _speed_pressure_alpha(progress: float, speed_ratio: float) -> float:
	return smoothstep(0.52, 1.0, progress) * smoothstep(0.42, 0.98, speed_ratio) * 0.42


func _draw_hood(size: Vector2, focus: float) -> void:
	var hood_alpha = smoothstep(0.56, 0.9, focus)
	if hood_alpha <= 0.02:
		return
	var yaw = clampf((model.heading_angle - camera_angle) * 120.0, -80.0, 80.0)
	var hood_h = lerpf(90.0, 185.0, hood_alpha)
	var hood_w = lerpf(size.x * 0.48, size.x * 0.94, hood_alpha)
	var y = size.y - hood_h * 0.58
	draw_colored_polygon(PackedVector2Array([
		Vector2(size.x * 0.5 - hood_w * 0.5 + yaw, size.y),
		Vector2(size.x * 0.5 - hood_w * 0.22 + yaw * 0.28, y),
		Vector2(size.x * 0.5 + hood_w * 0.22 + yaw * 0.28, y),
		Vector2(size.x * 0.5 + hood_w * 0.5 + yaw, size.y),
	]), Color(0.035, 0.033, 0.03, hood_alpha * 0.88))
	var steer_mark = clampf(model.steer_angle * 115.0, -64.0, 64.0)
	draw_arc(Vector2(size.x * 0.5 + yaw * 0.25, size.y - 42.0), 48.0, PI, TAU, 18, Color(0.78, 0.74, 0.58, hood_alpha * 0.48), 4.0)
	draw_line(Vector2(size.x * 0.5 + yaw * 0.25, size.y - 42.0), Vector2(size.x * 0.5 + yaw * 0.25 + steer_mark, size.y - 72.0), Color(0.78, 0.74, 0.58, hood_alpha * 0.46), 3.0)


func _draw_tire_traces(pos: Vector2, angle: float, scale: float, alpha: float) -> void:
	var slip = clampf(absf(wrapf(model.heading_angle - camera_angle, -PI, PI)) + absf(model.steer_angle) * 0.45, 0.0, 0.8)
	if slip <= 0.04:
		return
	var w = 72.0 * scale
	var h = 116.0 * scale
	var trace_alpha = clampf(slip * 0.32, 0.0, 0.22) * alpha
	var rear_left = pos + Vector2(-w * 0.42, h * 0.42).rotated(angle)
	var rear_right = pos + Vector2(w * 0.42, h * 0.42).rotated(angle)
	var backward = Vector2(0.0, 1.0).rotated(angle) * (54.0 + slip * 68.0)
	var c = Color(0.0, 0.0, 0.0, trace_alpha)
	draw_line(rear_left, rear_left + backward, c, 4.0, true)
	draw_line(rear_right, rear_right + backward, c, 4.0, true)


func _draw_car_body(pos: Vector2, angle: float, steer: float, body: Color, edge: Color, scale: float) -> void:
	var w = 72.0 * scale
	var h = 116.0 * scale
	_draw_rotated_ellipse(pos + Vector2(0.0, h * 0.08).rotated(angle), angle, Vector2(w * 0.86, h * 0.64), Color(0.0, 0.0, 0.0, body.a * 0.28))
	var body_points: Array[Vector2] = [
		Vector2(-w * 0.44, h * 0.36),
		Vector2(-w * 0.52, -h * 0.08),
		Vector2(-w * 0.24, -h * 0.48),
		Vector2(0.0, -h * 0.58),
		Vector2(w * 0.24, -h * 0.48),
		Vector2(w * 0.52, -h * 0.08),
		Vector2(w * 0.44, h * 0.36),
		Vector2(0.0, h * 0.48),
	]
	var outline_points: Array[Vector2] = []
	for point in body_points:
		outline_points.append(point * 1.08)
	_draw_rotated_polygon(pos, outline_points, angle, Color(0.0, 0.0, 0.0, body.a * 0.85))
	_draw_rotated_polygon(pos, body_points, angle, body)
	_draw_rotated_line(pos, Vector2(-w * 0.36, h * 0.18), Vector2(w * 0.36, h * 0.18), angle, edge, 2.8)
	_draw_rotated_line(pos, Vector2(-w * 0.2, -h * 0.33), Vector2(w * 0.2, -h * 0.33), angle, edge, 2.4)
	_draw_rotated_line(pos, Vector2(0.0, h * 0.42), Vector2(0.0, -h * 0.52), angle, Color(0.0, 0.0, 0.0, body.a * 0.4), 1.8)
	_draw_rotated_polygon(pos, [
		Vector2(-w * 0.26, -h * 0.13),
		Vector2(-w * 0.16, -h * 0.36),
		Vector2(w * 0.16, -h * 0.36),
		Vector2(w * 0.26, -h * 0.13),
	], angle, Color(0.12, 0.13, 0.11, body.a * 0.92))
	var wheel = Color(0.015, 0.014, 0.012, body.a)
	var wheel_edge = Color(0.92, 0.82, 0.48, body.a * 0.66)
	_draw_wheel(pos, Vector2(-w * 0.55, -h * 0.26), angle + steer * 0.7, wheel, wheel_edge, 15.0 * scale, 34.0 * scale)
	_draw_wheel(pos, Vector2(w * 0.55, -h * 0.26), angle + steer * 0.7, wheel, wheel_edge, 15.0 * scale, 34.0 * scale)
	_draw_wheel(pos, Vector2(-w * 0.52, h * 0.26), angle, wheel, wheel_edge, 16.0 * scale, 36.0 * scale)
	_draw_wheel(pos, Vector2(w * 0.52, h * 0.26), angle, wheel, wheel_edge, 16.0 * scale, 36.0 * scale)
	var head = Color(1.0, 0.88, 0.46, body.a * 0.92)
	var tail = Color(0.75, 0.08, 0.05, body.a * 0.72)
	_draw_rotated_line(pos, Vector2(-w * 0.15, -h * 0.51), Vector2(-w * 0.04, -h * 0.55), angle, head, 3.0)
	_draw_rotated_line(pos, Vector2(w * 0.15, -h * 0.51), Vector2(w * 0.04, -h * 0.55), angle, head, 3.0)
	_draw_rotated_line(pos, Vector2(-w * 0.2, h * 0.39), Vector2(-w * 0.06, h * 0.43), angle, tail, 2.4)
	_draw_rotated_line(pos, Vector2(w * 0.2, h * 0.39), Vector2(w * 0.06, h * 0.43), angle, tail, 2.4)


func _draw_state_overlay(size: Vector2) -> void:
	if model.is_crashed():
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.13, 0.0, 0.0, 0.62))
		_draw_center_text(size, "冲出了路\n按 R 重新开始", Color(0.96, 0.88, 0.82), 42)
		return

	if model.is_finished():
		var white = maxf(0.18, smoothstep(0.0, 4.2, model.ending_time))
		draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.99, 0.95, white))
		if model.ending_time > 3.2:
			_draw_center_text(size, ENDING_LINE, Color(0.02, 0.02, 0.02, white), 34)
		return

	var danger = model.get_danger()
	if danger > 0.72:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.8, 0.02, 0.01, (danger - 0.72) * 0.35))
	var finish_white = smoothstep(0.9, 1.0, model.get_progress())
	if finish_white > 0.01:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 1.0, 1.0, finish_white * 0.24))


func _draw_center_text(size: Vector2, text: String, color: Color, font_size: int) -> void:
	var lines = text.split("\n")
	var y = size.y * 0.5 - float(lines.size() - 1) * font_size * 0.65
	for line in lines:
		var width = ThemeDB.fallback_font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
		draw_string(ThemeDB.fallback_font, Vector2(size.x * 0.5 - width * 0.5, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, color)
		y += font_size * 1.35


func _world_to_screen(world: Vector2, size: Vector2, zoom: float) -> Vector2:
	var local = _camera_space(world)
	var focus = model.get_camera_focus()
	var topdown = _topdown_blend(focus)
	var top_screen = Vector2(size.x * 0.5 + local.x * zoom * 0.92, size.y * 0.66 - local.y * zoom * 0.92)
	var horizon = _horizon_y(size, focus)
	var ground_span = size.y - horizon - 78.0
	var depth = lerpf(430.0, 245.0, focus)
	var z = maxf(local.y + depth, 26.0)
	var x = size.x * 0.5 + local.x * depth * zoom / z
	var y = horizon + ground_span * depth / z
	return top_screen.lerp(Vector2(x, y), 1.0 - topdown)


func _camera_space(world: Vector2) -> Vector2:
	var rel = world - camera_pos
	var forward = Vector2(sin(camera_angle), cos(camera_angle)).normalized()
	var right = Vector2(forward.y, -forward.x).normalized()
	return Vector2(rel.dot(right), rel.dot(forward))


func _draw_world_line(a_world: Vector2, b_world: Vector2, size: Vector2, zoom: float, color: Color, width: float) -> void:
	draw_line(_world_to_screen(a_world, size, zoom), _world_to_screen(b_world, size, zoom), color, width, true)


func _world_zoom(focus: float) -> float:
	return lerpf(0.55, 1.35, focus)


func _horizon_y(size: Vector2, focus: float) -> float:
	return lerpf(size.y * 0.43, size.y * 0.31, focus)


func _topdown_blend(focus: float) -> float:
	return 1.0 - smoothstep(0.08, 0.46, focus)


func _depth_width(local_y: float, zoom: float) -> float:
	return _road_width_at_depth(local_y, DrivingModel.ROAD_HALF_WIDTH, zoom)


func _road_width_at_depth(local_y: float, half_width: float, zoom: float) -> float:
	var focus = model.get_camera_focus()
	var depth = lerpf(430.0, 245.0, focus)
	var perspective_width = half_width * 2.0 * depth * zoom / maxf(local_y + depth, 26.0)
	var topdown_width = half_width * 2.0 * zoom * 0.92
	return lerpf(perspective_width, topdown_width, _topdown_blend(focus))


func _road_color(progress: float, road_id: int) -> Color:
	var wilderness = Color(0.115, 0.108, 0.092, 1.0)
	var track = Color(0.135, 0.135, 0.132, 1.0)
	var final = Color(0.17, 0.162, 0.14, 1.0)
	var c = wilderness.lerp(track, smoothstep(0.48, 0.72, progress)).lerp(final, smoothstep(0.78, 1.0, progress))
	if road_id == 2:
		c = c.lightened(0.08)
	return c


func _draw_rotated_polygon(center: Vector2, local_points: Array[Vector2], angle: float, color: Color) -> void:
	var points := PackedVector2Array()
	for point in local_points:
		points.append(center + point.rotated(angle))
	draw_colored_polygon(points, color)


func _draw_rotated_ellipse(center: Vector2, angle: float, radius: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in range(18):
		var t = TAU * float(i) / 18.0
		points.append(center + Vector2(cos(t) * radius.x, sin(t) * radius.y).rotated(angle))
	draw_colored_polygon(points, color)


func _draw_rotated_line(center: Vector2, a: Vector2, b: Vector2, angle: float, color: Color, width: float) -> void:
	draw_line(center + a.rotated(angle), center + b.rotated(angle), color, width, true)


func _draw_wheel(center: Vector2, local_pos: Vector2, angle: float, color: Color, edge: Color, wheel_w: float, wheel_h: float) -> void:
	var pos = center + local_pos.rotated(angle)
	var points: Array[Vector2] = [
		Vector2(-wheel_w * 0.5, -wheel_h * 0.5),
		Vector2(wheel_w * 0.5, -wheel_h * 0.5),
		Vector2(wheel_w * 0.5, wheel_h * 0.5),
		Vector2(-wheel_w * 0.5, wheel_h * 0.5),
	]
	var outline: Array[Vector2] = []
	for point in points:
		outline.append(point * 1.18)
	_draw_rotated_polygon(pos, outline, angle, Color(0.0, 0.0, 0.0, color.a))
	_draw_rotated_polygon(pos, points, angle, color)
	_draw_rotated_line(pos, Vector2(0.0, -wheel_h * 0.34), Vector2(0.0, wheel_h * 0.34), angle, edge, 1.4)
	_draw_rotated_line(pos, Vector2(-wheel_w * 0.28, -wheel_h * 0.22), Vector2(-wheel_w * 0.28, wheel_h * 0.22), angle, Color(0.0, 0.0, 0.0, color.a * 0.55), 1.0)
	_draw_rotated_line(pos, Vector2(wheel_w * 0.28, -wheel_h * 0.22), Vector2(wheel_w * 0.28, wheel_h * 0.22), angle, Color(0.0, 0.0, 0.0, color.a * 0.55), 1.0)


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
	var final_intensity = smoothstep(0.68, 1.0, progress)
	var volume = 0.018 + speed_ratio * 0.058
	if model.is_crashed() or model.is_finished():
		volume *= 0.16
	for i in range(min(frames_needed, int(rate * delta) + 512)):
		engine_phase = fmod(engine_phase + (46.0 + speed_ratio * 118.0) / rate, 1.0)
		rumble_phase = fmod(rumble_phase + (8.0 + speed_ratio * 25.0) / rate, 1.0)
		var heartbeat_rate = lerpf(1.15, 3.9, final_intensity)
		heartbeat_phase = fmod(heartbeat_phase + heartbeat_rate / rate, 1.0)
		var engine = sin(TAU * engine_phase) * volume
		var rumble = sin(TAU * rumble_phase) * volume * 0.62
		var crowd_noise = sin(TAU * (engine_phase * 5.7 + rumble_phase * 0.31)) + sin(TAU * (engine_phase * 9.3 + 0.17))
		var crowd = crowd_noise * smoothstep(0.56, 1.0, progress) * 0.026
		var heartbeat = 0.0
		if final_intensity > 0.01 and not model.is_finished() and not model.is_crashed():
			var beat = maxf(0.0, 1.0 - heartbeat_phase / 0.075)
			var second_beat = maxf(0.0, 1.0 - absf(heartbeat_phase - 0.15) / 0.05) * 0.48
			heartbeat = (beat + second_beat) * final_intensity * 0.09
		var warning = sin(TAU * engine_phase * 5.0) * danger * danger * 0.022
		var sample = engine + rumble + crowd + heartbeat + warning
		audio_playback.push_frame(Vector2(sample, sample))
