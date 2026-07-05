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
	_test_steering_changes_lateral_position()
	_test_steering_has_weight_and_momentum()
	_test_turning_uses_steering_angle_and_heading()
	_test_star_brightens_continuously_with_progress()
	_test_camera_moves_closer_with_progress()
	_test_road_complexity_expands_then_resolves()
	_test_stage_profiles_match_north_star_arc()
	_test_driving_records_origin_shadow_samples()
	_test_shadow_replay_appears_in_final_sprint()
	_test_off_track_crashes_and_freezes_progress()
	_test_autopilot_can_reach_finish_and_ending()


func _test_steering_changes_lateral_position() -> void:
	var model = DrivingModel.new()
	model.reset()
	var start_x = model.car_x
	for i in range(20):
		model.tick(1.0 / 60.0, 1.0)
	_assert_true(model.car_x > start_x + 0.04, "right steering should move the car right")


func _test_steering_has_weight_and_momentum() -> void:
	var model = DrivingModel.new()
	model.reset()
	for i in range(6):
		model.tick(1.0 / 60.0, 1.0)
	_assert_true(model.car_x < 0.08, "heavy steering should not instantly translate the car")
	var before_release = model.car_x
	for i in range(36):
		model.tick(1.0 / 60.0, 1.0)
	_assert_true(model.car_x > before_release + 0.18, "sustained steering should build lateral motion")
	var before_coast = model.car_x
	for i in range(8):
		model.tick(1.0 / 60.0, 0.0)
	_assert_true(model.car_x > before_coast + 0.015, "release should keep a short lateral drift")


func _test_turning_uses_steering_angle_and_heading() -> void:
	var model = DrivingModel.new()
	model.reset()
	for i in range(10):
		model.tick(1.0 / 60.0, 1.0)
	_assert_true(model.steer_angle > 0.04, "steering input should first turn the front wheels")
	_assert_true(model.heading_angle > 0.005, "wheel angle should rotate the car heading")
	_assert_true(model.car_x < 0.12, "early steering should not feel like immediate sideways translation")
	var heading_after_turn = model.heading_angle
	for i in range(12):
		model.tick(1.0 / 60.0, 0.0)
	_assert_true(model.steer_angle < 0.08, "front wheels should recenter after release")
	_assert_true(model.heading_angle > heading_after_turn * 0.55, "car heading should retain turning momentum briefly")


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


func _test_road_complexity_expands_then_resolves() -> void:
	var model = DrivingModel.new()
	model.reset()
	_assert_true(model.get_road_complexity_at_progress(0.08) < 0.1, "origin road should be plain")
	_assert_true(model.get_road_complexity_at_progress(0.36) > 0.7, "growth should expose tangled forks")
	_assert_true(model.get_road_complexity_at_progress(0.68) < 0.35, "stadium road should resolve back into one track")


func _test_stage_profiles_match_north_star_arc() -> void:
	var model = DrivingModel.new()
	var origin = model.get_stage_profile_at_progress(0.08)
	var growth = model.get_stage_profile_at_progress(0.36)
	var stadium = model.get_stage_profile_at_progress(0.66)
	var final = model.get_stage_profile_at_progress(0.9)
	_assert_true(origin.environment == "wilderness", "origin should be wilderness")
	_assert_true(growth.branch_count >= 3, "growth should show multiple road branches")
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
	_assert_true(samples[0].has("car_x"), "ghost samples should include the player's line")


func _test_shadow_replay_appears_in_final_sprint() -> void:
	var model = DrivingModel.new()
	model.reset()
	_drive_autopilot(model, 80.0)
	var shadow = model.get_shadow_state()
	_assert_true(model.get_progress() > 0.78, "autopilot should reach the final sprint for shadow test")
	_assert_true(shadow.visible, "origin shadow should become visible in the final sprint")
	_assert_true(shadow.opacity > 0.2, "origin shadow should be readable, not a hidden flag")
	_assert_true(shadow.source_distance < model.distance, "origin shadow should come from the player's earlier line")


func _test_off_track_crashes_and_freezes_progress() -> void:
	var model = DrivingModel.new()
	model.reset()
	for i in range(240):
		model.tick(1.0 / 60.0, 1.0)
		if model.is_crashed():
			break
	_assert_true(model.is_crashed(), "driving too far off track should crash")
	var crashed_distance = model.distance
	model.tick(1.0, 0.0)
	_assert_close(model.distance, crashed_distance, 0.001, "crashed model should stop advancing")


func _test_autopilot_can_reach_finish_and_ending() -> void:
	var model = DrivingModel.new()
	model.reset()
	_drive_autopilot(model, 90.0)
	_assert_true(model.is_finished(), "a kept line should reach the finish")
	_assert_true(not model.is_crashed(), "a kept line should not crash")
	_assert_true(model.get_star_brightness() > 0.95, "the North Star should be bright at the finish")


func _drive_autopilot(model: RefCounted, seconds: float) -> void:
	var frames = int(seconds * 60.0)
	for i in range(frames):
		var target = model.get_road_center_at(model.distance + 190.0)
		var steer = clampf((target - model.car_x) * 2.0, -1.0, 1.0)
		model.tick(1.0 / 60.0, steer)
		if model.is_finished() or model.is_crashed():
			return


func _assert_true(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func _assert_close(actual: float, expected: float, tolerance: float, message: String) -> void:
	if absf(actual - expected) > tolerance:
		failures.append("%s (actual %.4f expected %.4f)" % [message, actual, expected])
