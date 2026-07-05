extends RefCounted

const FINISH_DISTANCE := 17000.0
const START_SPEED := 120.0
const MAX_SPEED := 345.0
const ROAD_HALF_WIDTH := 128.0
const CRASH_MARGIN := 40.0
const MAX_STEER_ANGLE := 0.58
const STEER_RATE := 2.65
const STEER_RETURN_RATE := 3.2
const WHEELBASE := 310.0
const ACCELERATION := 62.0
const BRAKE_FORCE := 270.0
const ROAD_ALIGN_RATE := 0.16
const GHOST_SAMPLE_SPACING := 260.0

var distance := 0.0
var speed := START_SPEED
var car_pos := Vector2.ZERO
var car_x := 0.0
var heading_angle := 0.0
var steer_angle := 0.0
var current_road_id := 0
var offroad_amount := 0.0
var ghost_samples: Array[Dictionary] = []
var next_ghost_distance := 0.0
var crashed := false
var finished := false
var ending_time := 0.0


func reset() -> void:
	distance = 0.0
	speed = START_SPEED
	car_pos = Vector2(0.0, 0.0)
	car_x = car_pos.x
	heading_angle = 0.0
	steer_angle = 0.0
	current_road_id = 0
	offroad_amount = 0.0
	ghost_samples.clear()
	next_ghost_distance = 0.0
	crashed = false
	finished = false
	ending_time = 0.0
	_record_ghost_samples()


func tick(delta: float, steer_input: float, throttle_input: float = 1.0, brake_input: float = 0.0) -> void:
	if crashed:
		return
	if finished:
		ending_time += delta
		return

	var input = clampf(steer_input, -1.0, 1.0)
	var target_steer = input * MAX_STEER_ANGLE
	var rate = STEER_RATE if absf(input) > 0.04 else STEER_RETURN_RATE
	steer_angle = move_toward(steer_angle, target_steer, rate * delta)

	var progress = get_progress()
	var target_speed = lerpf(START_SPEED, MAX_SPEED, smoothstep(0.0, 1.0, progress))
	var throttle = clampf(throttle_input, 0.0, 1.0)
	var brake = clampf(brake_input, 0.0, 1.0)
	var desired_speed = target_speed * lerpf(0.42, 1.0, throttle)
	speed = move_toward(speed, desired_speed, ACCELERATION * delta)
	if brake > 0.01:
		speed = move_toward(speed, START_SPEED * 0.28, BRAKE_FORCE * brake * delta)
	if offroad_amount > 0.01:
		speed = move_toward(speed, target_speed * 0.42, ACCELERATION * offroad_amount * delta)

	var road_info = get_nearest_road_info(car_pos)
	var road_heading = _heading_from_tangent(Vector2(road_info.tangent))
	var steering_commitment = clampf(absf(steer_angle) / MAX_STEER_ANGLE, 0.0, 1.0)
	if float(road_info.distance) < ROAD_HALF_WIDTH:
		heading_angle = lerp_angle(heading_angle, road_heading, ROAD_ALIGN_RATE * (1.0 - steering_commitment) * delta)

	var yaw_rate = tan(steer_angle) * speed / WHEELBASE
	heading_angle = wrapf(heading_angle + yaw_rate * delta, -PI, PI)
	car_pos += _forward_vector() * speed * delta
	car_x = car_pos.x
	distance = maxf(distance, car_pos.y)

	road_info = get_nearest_road_info(car_pos)
	current_road_id = int(road_info.id)
	offroad_amount = clampf(float(road_info.distance) / ROAD_HALF_WIDTH, 0.0, 1.0)
	_record_ghost_samples()

	if float(road_info.distance) > ROAD_HALF_WIDTH + CRASH_MARGIN:
		crashed = true
		speed = 0.0
		return

	if car_pos.y >= FINISH_DISTANCE:
		car_pos.y = FINISH_DISTANCE
		distance = FINISH_DISTANCE
		finished = true
		speed = 0.0


func place_on_primary_path(progress: float, lateral_offset: float = 0.0) -> void:
	var y = FINISH_DISTANCE * clampf(progress, 0.0, 1.0)
	var center = get_primary_point_at_distance(y)
	var tangent = get_primary_tangent_at_distance(y)
	var right = Vector2(tangent.y, -tangent.x).normalized()
	car_pos = center + right * lateral_offset
	car_x = car_pos.x
	distance = y
	heading_angle = _heading_from_tangent(tangent)
	steer_angle = 0.0
	current_road_id = 0
	offroad_amount = 0.0


func get_progress() -> float:
	return clampf(distance / FINISH_DISTANCE, 0.0, 1.0)


func get_lateral_offset() -> float:
	return float(get_nearest_road_info(car_pos).signed_distance)


func get_road_center_at(sample_distance: float, road_id: int = 0) -> float:
	var path = _path_for_id(road_id)
	return _sample_path_x_at_y(path.points, sample_distance)


func get_primary_point_at_distance(sample_distance: float) -> Vector2:
	return Vector2(get_road_center_at(sample_distance, 0), clampf(sample_distance, -600.0, FINISH_DISTANCE))


func get_primary_tangent_at_distance(sample_distance: float) -> Vector2:
	var a = get_primary_point_at_distance(sample_distance - 28.0)
	var b = get_primary_point_at_distance(sample_distance + 28.0)
	return (b - a).normalized()


func get_guidance_target(lookahead: float = 520.0) -> Vector2:
	return get_primary_point_at_distance(minf(FINISH_DISTANCE, distance + lookahead))


func get_star_world_position() -> Vector2:
	return Vector2(0.0, FINISH_DISTANCE + 420.0)


func get_star_brightness() -> float:
	return _star_brightness_for_progress(get_progress())


func get_camera_focus() -> float:
	return smoothstep(0.08, 0.86, get_progress())


func get_camera_distance() -> float:
	return lerpf(1.0, 0.24, get_camera_focus())


func get_road_complexity_at_progress(progress: float) -> float:
	var opens = smoothstep(0.16, 0.32, progress)
	var resolves = smoothstep(0.48, 0.62, progress)
	return clampf(opens * (1.0 - resolves), 0.0, 1.0)


func get_stage_profile_at_progress(progress: float) -> Dictionary:
	var p = clampf(progress, 0.0, 1.0)
	if p < 0.24:
		return {
			"environment": "wilderness",
			"branch_count": 1,
			"camera_distance": _camera_distance_for_progress(p),
			"color_saturation": 0.08,
		}
	if p < 0.52:
		return {
			"environment": "wilderness_roads",
			"branch_count": 4,
			"camera_distance": _camera_distance_for_progress(p),
			"color_saturation": 0.28,
		}
	if p < 0.78:
		return {
			"environment": "stadium",
			"branch_count": 1,
			"camera_distance": _camera_distance_for_progress(p),
			"color_saturation": 0.52,
		}
	return {
		"environment": "final",
		"branch_count": 1,
		"camera_distance": _camera_distance_for_progress(p),
		"color_saturation": 0.82,
	}


func get_road_paths() -> Array[Dictionary]:
	var f = FINISH_DISTANCE
	return [
		{
			"id": 0,
			"width": ROAD_HALF_WIDTH,
			"points": PackedVector2Array([
				Vector2(0.0, -900.0),
				Vector2(0.0, f * 0.17),
				Vector2(-90.0, f * 0.25),
				Vector2(160.0, f * 0.34),
				Vector2(-140.0, f * 0.45),
				Vector2(0.0, f * 0.56),
				Vector2(-210.0, f * 0.66),
				Vector2(190.0, f * 0.76),
				Vector2(0.0, f * 0.84),
				Vector2(0.0, f),
			]),
		},
		{
			"id": -1,
			"width": 112.0,
			"points": PackedVector2Array([
				Vector2(0.0, f * 0.18),
				Vector2(-520.0, f * 0.24),
				Vector2(-920.0, f * 0.33),
				Vector2(-780.0, f * 0.45),
				Vector2(-360.0, f * 0.52),
				Vector2(0.0, f * 0.60),
			]),
		},
		{
			"id": 1,
			"width": 112.0,
			"points": PackedVector2Array([
				Vector2(0.0, f * 0.19),
				Vector2(520.0, f * 0.26),
				Vector2(940.0, f * 0.35),
				Vector2(760.0, f * 0.45),
				Vector2(300.0, f * 0.53),
				Vector2(0.0, f * 0.60),
			]),
		},
		{
			"id": 2,
			"width": 94.0,
			"points": PackedVector2Array([
				Vector2(-470.0, f * 0.35),
				Vector2(-720.0, f * 0.28),
				Vector2(-360.0, f * 0.22),
				Vector2(250.0, f * 0.25),
				Vector2(640.0, f * 0.36),
				Vector2(360.0, f * 0.48),
				Vector2(-230.0, f * 0.49),
				Vector2(-470.0, f * 0.35),
			]),
		},
		{
			"id": 4,
			"width": 94.0,
			"points": PackedVector2Array([
				Vector2(360.0, f * 0.48),
				Vector2(220.0, f * 0.53),
				Vector2(0.0, f * 0.60),
			]),
		},
		{
			"id": -2,
			"width": 100.0,
			"points": PackedVector2Array([
				Vector2(-360.0, f * 0.30),
				Vector2(-1180.0, f * 0.39),
				Vector2(-1280.0, f * 0.49),
				Vector2(-640.0, f * 0.55),
				Vector2(0.0, f * 0.60),
			]),
		},
		{
			"id": 3,
			"width": 100.0,
			"points": PackedVector2Array([
				Vector2(330.0, f * 0.31),
				Vector2(1160.0, f * 0.39),
				Vector2(1200.0, f * 0.48),
				Vector2(590.0, f * 0.55),
				Vector2(0.0, f * 0.60),
			]),
		},
	]


func get_nearest_road_info(pos: Vector2) -> Dictionary:
	var best = {
		"id": 0,
		"distance": INF,
		"signed_distance": 0.0,
		"point": Vector2.ZERO,
		"tangent": Vector2(0.0, 1.0),
		"width": ROAD_HALF_WIDTH,
	}
	for path in get_road_paths():
		var points: PackedVector2Array = path.points
		for i in range(points.size() - 1):
			var a = points[i]
			var b = points[i + 1]
			var ab = b - a
			var length_sq = ab.length_squared()
			if length_sq <= 0.001:
				continue
			var t = clampf((pos - a).dot(ab) / length_sq, 0.0, 1.0)
			var nearest = a + ab * t
			var delta = pos - nearest
			var dist = delta.length()
			if dist < float(best.distance):
				var tangent = ab.normalized()
				var right = Vector2(tangent.y, -tangent.x).normalized()
				best = {
					"id": int(path.id),
					"distance": dist,
					"signed_distance": delta.dot(right),
					"point": nearest,
					"tangent": tangent,
					"width": float(path.width),
				}
	return best


func get_ghost_samples() -> Array[Dictionary]:
	return ghost_samples.duplicate(true)


func get_shadow_state() -> Dictionary:
	var p = get_progress()
	var opacity = smoothstep(0.78, 0.93, p)
	if opacity <= 0.01 or ghost_samples.is_empty():
		return {
			"visible": false,
			"opacity": 0.0,
			"source_distance": 0.0,
			"car_pos": Vector2.ZERO,
			"heading_angle": 0.0,
		}
	var source_distance = clampf(distance * 0.45, 0.0, maxf(0.0, distance - GHOST_SAMPLE_SPACING))
	var sample = _ghost_sample_at(source_distance)
	return {
		"visible": true,
		"opacity": opacity,
		"source_distance": sample.distance,
		"car_pos": sample.car_pos,
		"heading_angle": sample.heading_angle,
	}


func get_stage_index() -> int:
	var p = get_progress()
	if finished:
		return 4
	if p < 0.24:
		return 0
	if p < 0.52:
		return 1
	if p < 0.78:
		return 2
	return 3


func get_stage_name() -> String:
	match get_stage_index():
		0:
			return "起步"
		1:
			return "成长"
		2:
			return "训练赛"
		3:
			return "大奖赛"
		_:
			return "通关"


func is_crashed() -> bool:
	return crashed


func is_finished() -> bool:
	return finished


func get_danger() -> float:
	return offroad_amount


func sample_at_progress(progress: float) -> Dictionary:
	var p = clampf(progress, 0.0, 1.0)
	return {
		"star_brightness": _star_brightness_for_progress(p),
		"camera_focus": smoothstep(0.08, 0.86, p),
		"camera_distance": _camera_distance_for_progress(p),
		"road_complexity": get_road_complexity_at_progress(p),
		"stage_profile": get_stage_profile_at_progress(p),
		"stage_index": _stage_index_for_progress(p),
	}


func _record_ghost_samples() -> void:
	while distance >= next_ghost_distance:
		ghost_samples.append({
			"distance": next_ghost_distance,
			"car_pos": car_pos,
			"heading_angle": heading_angle,
		})
		next_ghost_distance += GHOST_SAMPLE_SPACING


func _ghost_sample_at(sample_distance: float) -> Dictionary:
	var best = ghost_samples[0]
	var best_delta = absf(float(best.distance) - sample_distance)
	for sample in ghost_samples:
		var delta = absf(float(sample.distance) - sample_distance)
		if delta < best_delta:
			best = sample
			best_delta = delta
	return best


func _path_for_id(road_id: int) -> Dictionary:
	for path in get_road_paths():
		if int(path.id) == road_id:
			return path
	return get_road_paths()[0]


func _sample_path_x_at_y(points: PackedVector2Array, y: float) -> float:
	var fallback = points[0]
	var fallback_delta = absf(points[0].y - y)
	for i in range(points.size() - 1):
		var a = points[i]
		var b = points[i + 1]
		var min_y = minf(a.y, b.y)
		var max_y = maxf(a.y, b.y)
		if y >= min_y and y <= max_y and absf(b.y - a.y) > 0.001:
			var t = (y - a.y) / (b.y - a.y)
			return lerpf(a.x, b.x, t)
		var delta_a = absf(a.y - y)
		if delta_a < fallback_delta:
			fallback = a
			fallback_delta = delta_a
	var last = points[points.size() - 1]
	if absf(last.y - y) < fallback_delta:
		fallback = last
	return fallback.x


func _heading_from_tangent(tangent: Vector2) -> float:
	var t = tangent.normalized()
	return atan2(t.x, t.y)


func _forward_vector() -> Vector2:
	return Vector2(sin(heading_angle), cos(heading_angle))


func _star_brightness_for_progress(progress: float) -> float:
	return clampf(0.015 + 0.985 * clampf(progress, 0.0, 1.0), 0.015, 1.0)


func _camera_distance_for_progress(progress: float) -> float:
	return lerpf(1.0, 0.24, smoothstep(0.08, 0.86, progress))


func _stage_index_for_progress(progress: float) -> int:
	if progress >= 1.0:
		return 4
	if progress < 0.24:
		return 0
	if progress < 0.52:
		return 1
	if progress < 0.78:
		return 2
	return 3
