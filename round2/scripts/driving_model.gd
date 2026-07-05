extends RefCounted

const FINISH_DISTANCE := 9600.0
const OFF_TRACK_LIMIT := 1.22
const START_SPEED := 88.0
const MAX_SPEED := 285.0
const STEER_RATE := 2.35

var distance := 0.0
var speed := START_SPEED
var car_x := 0.0
var crashed := false
var finished := false
var ending_time := 0.0


func reset() -> void:
	distance = 0.0
	speed = START_SPEED
	car_x = 0.0
	crashed = false
	finished = false
	ending_time = 0.0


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
	car_x += clampf(steer_input, -1.0, 1.0) * STEER_RATE * delta
	distance += speed * delta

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
	var amp = smoothstep(0.14, 0.78, p) * 0.48
	var broad = sin(sample_distance / 860.0) * amp
	var small = sin(sample_distance / 360.0 + 0.8) * amp * 0.24
	return broad + small


func get_star_brightness() -> float:
	return _star_brightness_for_progress(get_progress())


func get_camera_focus() -> float:
	return smoothstep(0.08, 0.86, get_progress())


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
