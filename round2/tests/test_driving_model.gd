extends SceneTree

const DrivingModel = preload("res://scripts/driving_model.gd")

var failures: Array[String] = []


func _init() -> void:
	_run()
	if failures.is_empty():
		print("All round2 driving model tests passed.")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)


func _run() -> void:
	_test_car_moves_forward_in_world_space()
	_test_steering_rotates_heading_before_large_lateral_motion()
	_test_releasing_steer_recenters_the_wheel()
	_test_road_network_has_drivable_forks_and_loop()
	_test_branch_roads_converge_before_stadium()
	_test_nearest_road_uses_side_branch()
	_test_run_lasts_at_least_one_minute()
	_test_stage_segments_have_breathing_room()
	_test_star_brightens_continuously_with_progress()
	_test_camera_moves_closer_with_progress()
	_test_stage_profiles_match_north_star_arc()
	_test_driving_records_origin_shadow_samples()
	_test_shadow_replay_appears_in_final_sprint()
	_test_off_track_crashes_and_freezes_progress()
	_test_autopilot_can_reach_finish_and_ending()


func _test_car_moves_forward_in_world_space() -> void:
	var model = DrivingModel.new()
	model.reset()
	var start_y = model.car_pos.y
	for i in range(30):
		model.tick(1.0 / 60.0, 0.0)
	_assert_true(model.car_pos.y > start_y + 55.0, "car should advance through world space, not only slide on screen")
	_assert_true(absf(model.car_pos.x) < 6.0, "straight driving should remain on the road center")


func _test_steering_rotates_heading_before_large_lateral_motion() -> void:
	var model = DrivingModel.new()
	model.reset()
	for i in range(10):
		model.tick(1.0 / 60.0, 1.0)
	_assert_true(model.steer_angle > 0.05, "steering input should turn the front wheels")
	_assert_true(model.heading_angle > 0.01, "front wheels should rotate vehicle heading")
	_assert_true(model.car_pos.x < 30.0, "early steering should not read as instant lateral teleport")


func _test_releasing_steer_recenters_the_wheel() -> void:
	var model = DrivingModel.new()
	model.reset()
	for i in range(36):
		model.tick(1.0 / 60.0, 1.0)
	var x_after_turn = model.car_pos.x
	for i in range(40):
		model.tick(1.0 / 60.0, 0.0)
	_assert_true(model.car_pos.x > x_after_turn, "release should keep a short arcing continuation")
	_assert_true(absf(model.steer_angle) < 0.08, "front wheels should visibly recenter after release")


func _test_road_network_has_drivable_forks_and_loop() -> void:
	var model = DrivingModel.new()
	var paths = model.get_road_paths()
	_assert_true(paths.size() >= 7, "growth stage should have several real road paths, not decorative fork lines")
	var has_loop = false
	for path in paths:
		var points: PackedVector2Array = path.points
		if points.size() > 2 and points[0].distance_to(points[points.size() - 1]) < 1.0:
			has_loop = true
	_assert_true(has_loop, "road network should include a drivable loop/intersection path")


func _test_branch_roads_converge_before_stadium() -> void:
	var model = DrivingModel.new()
	var merge_y = model.FINISH_DISTANCE * 0.60
	for path in model.get_road_paths():
		var id = int(path.id)
		if id == 2:
			continue
		var points: PackedVector2Array = path.points
		var end = points[points.size() - 1]
		if id == 0:
			_assert_true(end.y >= model.FINISH_DISTANCE, "main road should reach the finish")
		else:
			_assert_true(absf(end.x) < 1.0 and end.y >= merge_y - 1.0, "branch road %s should merge back before the stadium" % id)


func _test_nearest_road_uses_side_branch() -> void:
	var model = DrivingModel.new()
	var info = model.get_nearest_road_info(Vector2(-900.0, model.FINISH_DISTANCE * 0.34))
	_assert_true(int(info.id) == -1 or int(info.id) == 2, "a car on the left fork should be judged against that road, not the center road")
	_assert_true(float(info.distance) < model.ROAD_HALF_WIDTH, "side fork should be physically drivable")


func _test_run_lasts_at_least_one_minute() -> void:
	var model = DrivingModel.new()
	model.reset()
	var elapsed = _drive_autopilot(model, 120.0)
	_assert_true(model.is_finished(), "autopilot should finish the extended run")
	_assert_true(elapsed >= 60.0, "full run should last at least one minute at normal speed")


func _test_stage_segments_have_breathing_room() -> void:
	var model = DrivingModel.new()
	model.reset()
	var stage_times: Array[float] = [0.0, -1.0, -1.0, -1.0, -1.0]
	var frames = int(130.0 * 60.0)
	for i in range(frames):
		var target = model.get_guidance_target(560.0)
		var to_target = (target - model.car_pos).normalized()
		var desired_heading = atan2(to_target.x, to_target.y)
		var angle_error = wrapf(desired_heading - model.heading_angle, -PI, PI)
		var steer = clampf(angle_error * 2.2, -1.0, 1.0)
		model.tick(1.0 / 60.0, steer)
		var stage = model.get_stage_index()
		if stage_times[stage] < 0.0:
			stage_times[stage] = float(i + 1) / 60.0
		if model.is_finished() or model.is_crashed():
			break
	_assert_true(model.is_finished(), "autopilot should finish before checking stage pacing")
	for stage in range(4):
		var start = stage_times[stage]
		var end = stage_times[stage + 1]
		_assert_true(end > start, "stage %s should be reached in order" % stage)
		_assert_true(end - start >= 15.0, "stage %s should last long enough to be felt, not flash by" % stage)


func _test_star_brightens_continuously_with_progress() -> void:
	var model = DrivingModel.new()
	model.reset()
	var first = model.get_star_brightness()
	_drive_autopilot(model, 12.0)
	var mid = model.get_star_brightness()
	_assert_true(first < 0.08, "the North Star should be almost invisible at the start")
	_assert_true(mid > first + 0.05, "the North Star should brighten with distance")
	var before = model.sample_at_progress(0.249).star_brightness
	var after = model.sample_at_progress(0.251).star_brightness
	_assert_true(absf(after - before) < 0.015, "star brightness should not jump at stage boundaries")


func _test_camera_moves_closer_with_progress() -> void:
	var model = DrivingModel.new()
	model.reset()
	var early = model.sample_at_progress(0.1).camera_distance
	var late = model.sample_at_progress(0.86).camera_distance
	_assert_true(early > 0.78, "early camera should stay behind the car")
	_assert_true(late < 0.46, "late camera should move closer instead of farther away")


func _test_stage_profiles_match_north_star_arc() -> void:
	var model = DrivingModel.new()
	var origin = model.get_stage_profile_at_progress(0.08)
	var growth = model.get_stage_profile_at_progress(0.36)
	var stadium = model.get_stage_profile_at_progress(0.66)
	var final = model.get_stage_profile_at_progress(0.9)
	_assert_true(origin.environment == "wilderness", "origin should be wilderness")
	_assert_true(growth.branch_count >= 4, "growth should expose multiple road choices")
	_assert_true(stadium.environment == "stadium", "training race should be a stadium")
	_assert_true(final.environment == "final", "late race should read as the final sprint")
	_assert_true(final.camera_distance < origin.camera_distance, "camera should move forward over the run")


func _test_driving_records_origin_shadow_samples() -> void:
	var model = DrivingModel.new()
	model.reset()
	_drive_autopilot(model, 20.0)
	var samples = model.get_ghost_samples()
	_assert_true(samples.size() >= 8, "driving should record a replay trail for the origin shadow")
	_assert_true(samples[0].has("distance"), "ghost samples should include distance")
	_assert_true(samples[0].has("car_pos"), "ghost samples should include the player's world position")


func _test_shadow_replay_appears_in_final_sprint() -> void:
	var model = DrivingModel.new()
	model.reset()
	_drive_autopilot(model, 105.0)
	var shadow = model.get_shadow_state()
	_assert_true(model.get_progress() > 0.76, "autopilot should reach the final sprint for shadow test")
	_assert_true(shadow.visible, "origin shadow should become visible in the final sprint")
	_assert_true(shadow.opacity > 0.2, "origin shadow should be readable, not a hidden flag")
	_assert_true(Vector2(shadow.car_pos).y < model.car_pos.y, "origin shadow should come from the player's earlier line")


func _test_off_track_crashes_and_freezes_progress() -> void:
	var model = DrivingModel.new()
	model.reset()
	model.car_pos = Vector2(900.0, 600.0)
	model.tick(1.0 / 60.0, 0.0)
	_assert_true(model.is_crashed(), "driving far off every road should crash")
	var crashed_distance = model.distance
	model.tick(1.0, 0.0)
	_assert_close(model.distance, crashed_distance, 0.001, "crashed model should stop advancing")


func _test_autopilot_can_reach_finish_and_ending() -> void:
	var model = DrivingModel.new()
	model.reset()
	_drive_autopilot(model, 120.0)
	_assert_true(model.is_finished(), "a kept line should reach the finish")
	_assert_true(not model.is_crashed(), "a kept line should not crash")
	_assert_true(model.get_star_brightness() > 0.95, "the North Star should be bright at the finish")


func _drive_autopilot(model: RefCounted, seconds: float) -> float:
	var frames = int(seconds * 60.0)
	for i in range(frames):
		var target = model.get_guidance_target(560.0)
		var to_target = (target - model.car_pos).normalized()
		var desired_heading = atan2(to_target.x, to_target.y)
		var angle_error = wrapf(desired_heading - model.heading_angle, -PI, PI)
		var steer = clampf(angle_error * 2.2, -1.0, 1.0)
		model.tick(1.0 / 60.0, steer)
		if model.is_finished() or model.is_crashed():
			return float(i + 1) / 60.0
	return seconds


func _assert_true(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func _assert_close(actual: float, expected: float, tolerance: float, message: String) -> void:
	if absf(actual - expected) > tolerance:
		failures.append("%s (actual %.4f expected %.4f)" % [message, actual, expected])
