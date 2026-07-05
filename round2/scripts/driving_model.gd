extends RefCounted

const FINISH_DISTANCE := 9600.0
const OFF_TRACK_LIMIT := 1.22
const START_SPEED := 88.0
const MAX_SPEED := 285.0
const MAX_STEER_ANGLE := 0.55
const STEER_TURN_RATE := 4.2
const STEER_RETURN_RATE := 3.0
const HEADING_RECENTER_RATE := 0.34
const LATERAL_RESPONSE := 3.4
const GHOST_SAMPLE_SPACING := 150.0

var distance := 0.0
var speed := START_SPEED
var car_x := 0.0
var lateral_velocity := 0.0
var steer_angle := 0.0
var heading_angle := 0.0
var ghost_samples: Array[Dictionary] = []
var next_ghost_distance := 0.0
var crashed := false
var finished := false
var ending_time := 0.0


func reset() -> void:
	distance = 0.0
	speed = START_SPEED
	car_x = 0.0
	lateral_velocity = 0.0
	steer_angle = 0.0
	heading_angle = 0.0
	ghost_samples.clear()
	next_ghost_distance = 0.0
	crashed = false
	finished = false
	ending_time = 0.0
	_record_ghost_samples()


func tick(delta: float, steer_input: float) -> void:
	if crashed:
		return
	if finished:
		ending_time += delta
		return

	var progress = get_progress()
	var target_speed = lerpf(START_SPEED, MAX_SPEED, smoothstep(0.0, 1.0, progress))
	var offset = get_lateral_offset()
	var line_quality = 1.0 - clampf(absf(offset) / OFF_TRACK_LIMIT, 0.0, 1.0) * 0.36
	speed = move_toward(speed, target_speed * line_quality, delta * 120.0)
	var input = clampf(steer_input, -1.0, 1.0)
	var target_steer = input * MAX_STEER_ANGLE
	if absf(steer_input) < 0.05:
		steer_angle = move_toward(steer_angle, 0.0, STEER_RETURN_RATE * delta)
	else:
		steer_angle = move_toward(steer_angle, target_steer, STEER_TURN_RATE * delta)
	var speed_ratio = clampf(speed / MAX_SPEED, 0.0, 1.0)
	heading_angle += steer_angle * (0.9 + speed_ratio * 1.25) * delta
	if absf(steer_angle) < 0.04:
		heading_angle = move_toward(heading_angle, 0.0, HEADING_RECENTER_RATE * delta)
	heading_angle = clampf(heading_angle, -0.72, 0.72)
	lateral_velocity = sin(heading_angle) * LATERAL_RESPONSE * (0.52 + speed_ratio * 0.75)
	car_x += lateral_velocity * delta
	distance += speed * delta
	_record_ghost_samples()

	if absf(get_lateral_offset()) > OFF_TRACK_LIMIT:
		crashed = true
		speed = 0.0
		return
	if distance >= FINISH_DISTANCE:
		distance = FINISH_DISTANCE
		finished = true
		speed = 0.0


func get_progress() -> float:
	return clampf(distance / FINISH_DISTANCE, 0.0, 1.0)


func get_lateral_offset() -> float:
	return car_x - get_road_center_at(distance)


func get_road_center_at(sample_distance: float) -> float:
	var p = clampf(sample_distance / FINISH_DISTANCE, 0.0, 1.0)
	var complexity = get_road_complexity_at_progress(p)
	var stadium = smoothstep(0.54, 0.72, p)
	var final = smoothstep(0.78, 0.94, p)
	var wilderness = sin(sample_distance / 2100.0) * 0.035
	var tangled = sin(sample_distance / 620.0) * 0.44 + sin(sample_distance / 250.0 + 1.7) * 0.18
	var track = sin(sample_distance / 980.0 + 0.6) * 0.24
	return wilderness + tangled * complexity + track * stadium * (1.0 - final * 0.65)


func get_star_brightness() -> float:
	return _star_brightness_for_progress(get_progress())


func get_camera_focus() -> float:
	return smoothstep(0.08, 0.86, get_progress())


func get_camera_distance() -> float:
	return lerpf(1.0, 0.22, get_camera_focus())


func get_road_complexity_at_progress(progress: float) -> float:
	var opens = smoothstep(0.18, 0.36, progress)
	var resolves = smoothstep(0.48, 0.62, progress)
	return clampf(opens * (1.0 - resolves), 0.0, 1.0)


func get_stage_profile_at_progress(progress: float) -> Dictionary:
	var p = clampf(progress, 0.0, 1.0)
	if p < 0.24:
		return {
			"environment": "wilderness",
			"branch_count": 1,
			"camera_distance": lerpf(1.0, 0.22, smoothstep(0.08, 0.86, p)),
			"color_saturation": 0.08,
		}
	if p < 0.52:
		return {
			"environment": "wilderness_forks",
			"branch_count": 5,
			"camera_distance": lerpf(1.0, 0.22, smoothstep(0.08, 0.86, p)),
			"color_saturation": 0.28,
		}
	if p < 0.78:
		return {
			"environment": "stadium",
			"branch_count": 1,
			"camera_distance": lerpf(1.0, 0.22, smoothstep(0.08, 0.86, p)),
			"color_saturation": 0.52,
		}
	return {
		"environment": "final",
		"branch_count": 1,
		"camera_distance": lerpf(1.0, 0.22, smoothstep(0.08, 0.86, p)),
		"color_saturation": 0.82,
	}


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
			"car_x": 0.0,
			"heading_angle": 0.0,
		}
	var source_distance = clampf(distance * 0.42, 0.0, maxf(0.0, distance - GHOST_SAMPLE_SPACING))
	var sample = _ghost_sample_at(source_distance)
	return {
		"visible": true,
		"opacity": opacity,
		"source_distance": sample.distance,
		"car_x": sample.car_x,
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
	return clampf(absf(get_lateral_offset()) / OFF_TRACK_LIMIT, 0.0, 1.0)


func sample_at_progress(progress: float) -> Dictionary:
	var p = clampf(progress, 0.0, 1.0)
	return {
		"star_brightness": _star_brightness_for_progress(p),
		"camera_focus": smoothstep(0.08, 0.86, p),
		"camera_distance": lerpf(1.0, 0.22, smoothstep(0.08, 0.86, p)),
		"road_complexity": get_road_complexity_at_progress(p),
		"stage_profile": get_stage_profile_at_progress(p),
		"stage_index": _stage_index_for_progress(p),
	}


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


func _star_brightness_for_progress(progress: float) -> float:
	return clampf(0.015 + 0.985 * pow(clampf(progress, 0.0, 1.0), 1.2), 0.015, 1.0)


func _record_ghost_samples() -> void:
	while distance >= next_ghost_distance:
		ghost_samples.append({
			"distance": next_ghost_distance,
			"car_x": car_x,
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
