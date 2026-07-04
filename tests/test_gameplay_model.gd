extends SceneTree

const GameplayModel = preload("res://scripts/gameplay_model.gd")

var _failures := 0

func _initialize() -> void:
	_run_tests()
	if _failures == 0:
		print("All gameplay model tests passed.")
	quit(_failures)


func _run_tests() -> void:
	_test_childhood_hit_has_anchoring_weight_and_drifts_ring()
	_test_whiff_locks_input_and_applies_stun()
	_test_input_lock_state_and_durations()
	_test_locked_parry_attempt_does_not_record_signal_or_whiff()
	_test_hit_grants_invulnerability()
	_test_centering_moves_ring_toward_true_center()
	_test_centering_blocks_parry_input()
	_test_perfect_parry_repairs_direction_level()
	_test_accepting_warm_voice_repairs_drift()
	_test_warm_voice_uses_shifted_core_for_acceptance()
	_test_parrying_warm_voice_rejects_it()
	_test_objective_attack_timeline_records_spawns()
	_test_childhood_voice_is_muffled()
	_test_childhood_voice_is_garbled_not_readable()
	_test_stage_changes_direction_voice_content()
	_test_direction_symbols_are_semantic_not_raw_axes()
	_test_approach_audio_gets_stronger_and_higher_near_core()
	_test_old_age_attacks_feel_slower_than_youth()
	_test_age_clarity_rises_then_falls()
	_test_age_baselines_do_not_jump_at_stage_boundary()
	_test_age_audio_clarity_blends_across_stage_boundary()
	_test_spawn_intervals_are_not_constant()
	_test_attack_motion_has_fast_slow_tempo()
	_test_down_pressure_gets_heavier_when_responsibility_is_damaged()
	_test_game_over_boundary_exposes_warning_and_failure_radius()
	_test_drift_warning_reports_dominant_direction()
	_test_childhood_hits_warn_before_game_over()
	_test_childhood_allows_longer_low_information_onboarding()
	_test_childhood_repeated_hits_eventually_game_over()
	_test_excessive_drift_causes_game_over()
	_test_shifted_core_receives_hits_at_shifted_position()
	_test_shifted_track_moves_with_whole_self()
	_test_event_timeline_records_life_signal_events()
	_test_life_signal_bins_dense_events()
	_test_direction_summary_language_is_concrete()
	_test_game_over_during_attack_update_does_not_double_remove()
	_test_visible_feedback_collapses_perfect_into_blocked()
	_test_attack_forms_are_semantic_not_round_orbs()
	_test_left_thought_pressure_requires_a_short_hold()
	_test_shifted_attack_offset_is_public_for_visuals()
	_test_voice_asset_slots_exist_for_stage_direction_lines()
	_test_parry_timing_readiness_explains_when_to_press()
	_test_voice_generation_pipeline_prefers_gpt_sovits_assets()


func _test_childhood_hit_has_anchoring_weight_and_drifts_ring() -> void:
	var model = GameplayModel.new()
	model.set_stage_index(0)

	model.apply_hit(GameplayModel.DIR_UP)

	_expect_equal(model.parameter_levels[GameplayModel.DIR_UP], 2, "childhood hit should add two Up levels")
	_expect_true(model.ring_drift_offset.y < 0.0, "Up hit should pull the ring upward")
	_expect_equal(model.stats.hits[GameplayModel.DIR_UP], 1, "hit stat should record Up hit")


func _test_whiff_locks_input_and_applies_stun() -> void:
	var model = GameplayModel.new()

	var result = model.attempt_parry(GameplayModel.DIR_LEFT)

	_expect_equal(result.kind, "whiff", "wrong or early input without active target should whiff")
	_expect_approx(model.whiff_lock_timer, GameplayModel.WHIFF_LOCK_DURATION, 0.001, "whiff should lock input")
	_expect_approx(model.hit_stun_timer, GameplayModel.WHIFF_STUN_DURATION, 0.001, "whiff should create a readable hard punish")


func _test_input_lock_state_and_durations() -> void:
	var model = GameplayModel.new()
	_expect_true(model.has_method("is_parry_input_locked"), "model should expose a single input-lock gate for UI")
	if not model.has_method("is_parry_input_locked"):
		return

	_expect_approx(GameplayModel.WHIFF_LOCK_DURATION, 0.28, 0.001, "whiff lock should be long enough to feel like a punishment")
	_expect_approx(GameplayModel.WHIFF_STUN_DURATION, 0.34, 0.001, "whiff stun should be long enough to forbid mash recovery")

	_expect_true(not model.call("is_parry_input_locked"), "fresh model should accept parry input")
	model.attempt_parry(GameplayModel.DIR_LEFT)
	_expect_true(model.call("is_parry_input_locked"), "whiff should lock parry input")

	model.reset()
	model.apply_hit(GameplayModel.DIR_RIGHT)
	_expect_true(model.call("is_parry_input_locked"), "hit stun should lock parry input")

	model.reset()
	model.completed = true
	_expect_true(model.call("is_parry_input_locked"), "completed run should lock parry input")


func _test_locked_parry_attempt_does_not_record_signal_or_whiff() -> void:
	var model = GameplayModel.new()
	model.attempt_parry(GameplayModel.DIR_LEFT)
	var whiffs_before: int = model.stats["whiffs"]
	var timeline_before: int = model.event_timeline.size()

	model.attempt_parry(GameplayModel.DIR_RIGHT)

	_expect_equal(model.stats["whiffs"], whiffs_before, "locked input should not count as another whiff")
	_expect_equal(model.event_timeline.size(), timeline_before, "locked input should not add another life-signal event")


func _test_hit_grants_invulnerability() -> void:
	var model = GameplayModel.new()

	model.apply_hit(GameplayModel.DIR_RIGHT)

	_expect_approx(model.invulnerable_timer, GameplayModel.HIT_INVULNERABILITY, 0.001, "hit should grant i-frame timer")
	_expect_true(model.hit_stun_timer > 0.0, "hit should apply hit stun")


func _test_centering_moves_ring_toward_true_center() -> void:
	var model = GameplayModel.new()
	model.ring_drift_offset = Vector2(80.0, 0.0)
	model.self_meter = 5.0

	model.tick(0.5, true)

	_expect_true(model.ring_drift_offset.x < 80.0, "centering should reduce drift distance")
	_expect_true(model.self_meter < 5.0, "centering should spend Self Meter")


func _test_centering_blocks_parry_input() -> void:
	var model = GameplayModel.new()
	model.ring_drift_offset = Vector2(80.0, 0.0)
	model.self_meter = 5.0
	model.spawn_attack(GameplayModel.DIR_RIGHT, GameplayModel.RING_RADIUS)

	model.tick(0.05, true)
	var result = model.attempt_parry(GameplayModel.DIR_RIGHT)

	_expect_equal(result.kind, "centering", "centering should prevent parrying during the recalibration action")
	_expect_equal(model.attacks.size(), 1, "centering parry input should not remove the incoming attack")


func _test_perfect_parry_repairs_direction_level() -> void:
	var model = GameplayModel.new()
	model.parameter_levels[GameplayModel.DIR_LEFT] = 2
	model.spawn_attack(GameplayModel.DIR_LEFT, GameplayModel.RING_RADIUS)

	var result = model.attempt_parry(GameplayModel.DIR_LEFT)

	_expect_equal(result.kind, "perfect", "attack exactly on ring radius should be perfect")
	_expect_equal(model.parameter_levels[GameplayModel.DIR_LEFT], 1, "perfect parry should repair linked direction")
	_expect_equal(model.stats.perfects[GameplayModel.DIR_LEFT], 1, "perfect stat should record Left perfect")


func _test_accepting_warm_voice_repairs_drift() -> void:
	var model = GameplayModel.new()
	model.ring_drift_offset = Vector2(80.0, 0.0)
	model.self_meter = 1.0
	model.parameter_levels[GameplayModel.DIR_RIGHT] = 2
	model.spawn_attack(GameplayModel.DIR_RIGHT, GameplayModel.CORE_RADIUS - 1.0, GameplayModel.ATTACK_WARM)

	model.tick(0.01, false)

	_expect_equal(model.last_event.kind, "warm", "warm voice should be accepted when it reaches the core")
	_expect_true(model.ring_drift_offset.x < 80.0, "accepted warm voice should repair drift")
	_expect_true(model.self_meter > 1.0, "accepted warm voice should restore Self Meter")
	_expect_equal(model.parameter_levels[GameplayModel.DIR_RIGHT], 1, "accepted warm voice should repair the strongest parameter")
	_expect_equal(model.stats.warm_accepted, 1, "accepted warm stat should increment")


func _test_warm_voice_uses_shifted_core_for_acceptance() -> void:
	var model = GameplayModel.new()
	model.ring_drift_offset = Vector2.RIGHT * 80.0
	model.spawn_attack(GameplayModel.DIR_RIGHT, GameplayModel.CORE_RADIUS - 1.0, GameplayModel.ATTACK_WARM)

	model.tick(0.01, false)

	_expect_equal(model.last_event.kind, "warm", "warm voices should enter the shifted self/core, not the original center")
	_expect_equal(model.attacks.size(), 0, "accepted warm voice should be removed at shifted core")


func _test_parrying_warm_voice_rejects_it() -> void:
	var model = GameplayModel.new()
	model.self_meter = 2.0
	model.spawn_attack(GameplayModel.DIR_LEFT, GameplayModel.RING_RADIUS, GameplayModel.ATTACK_WARM)

	var result = model.attempt_parry(GameplayModel.DIR_LEFT)

	_expect_equal(result.kind, "rejected", "parrying warm voice should reject it")
	_expect_equal(model.attacks.size(), 0, "rejected warm voice should be removed")
	_expect_true(model.self_meter < 2.0, "rejecting warm voice should cost Self Meter")
	_expect_equal(model.stats.warm_rejected, 1, "rejected warm stat should increment")


func _test_objective_attack_timeline_records_spawns() -> void:
	var model = GameplayModel.new()
	model.elapsed_time = 123.0
	model.set_stage_index(2)

	var attack = model.spawn_attack(GameplayModel.DIR_DOWN, GameplayModel.SPAWN_DISTANCE, GameplayModel.ATTACK_WARM)
	var timeline = model.get("attack_timeline")

	_expect_true(timeline is Array, "model should expose an objective attack timeline array")
	if not timeline is Array:
		return
	_expect_equal(timeline.size(), 1, "spawned attacks should be recorded for the objective reveal timeline")
	_expect_equal(timeline[0].id, attack.id, "timeline should reference the attack id")
	_expect_equal(timeline[0].time, 123.0, "timeline should record objective spawn time")
	_expect_equal(timeline[0].stage, 2, "timeline should record stage at spawn")
	_expect_equal(timeline[0].direction, GameplayModel.DIR_DOWN, "timeline should record objective direction")
	_expect_equal(timeline[0].kind, GameplayModel.ATTACK_WARM, "timeline should record pressure or warm kind")


func _test_childhood_voice_is_muffled() -> void:
	var model = GameplayModel.new()
	model.set_stage_index(0)

	var attack = model.spawn_attack(GameplayModel.DIR_UP)

	_expect_equal(attack.kind, GameplayModel.ATTACK_PRESSURE, "childhood pressure should still be a pressure attack")
	_expect_true(model.is_muffled_voice(attack.voice), "childhood voices should be muffled instead of readable social text")


func _test_childhood_voice_is_garbled_not_readable() -> void:
	var model = GameplayModel.new()
	model.set_stage_index(0)

	var attack = model.spawn_attack(GameplayModel.DIR_UP)

	_expect_true(model.is_garbled_voice(attack.voice), "childhood visible voice should be garbled marks")
	_expect_true(not attack.voice.contains("听"), "childhood visible voice should not contain readable Chinese instruction text")
	_expect_true(not attack.voice.contains("嗯"), "childhood visible voice should not be a readable onomatopoeia")


func _test_stage_changes_direction_voice_content() -> void:
	var model = GameplayModel.new()
	model.set_stage_index(1)
	var adolescent_attack = model.spawn_attack(GameplayModel.DIR_RIGHT)
	model.set_stage_index(2)
	var adult_attack = model.spawn_attack(GameplayModel.DIR_RIGHT)

	_expect_true(adolescent_attack.voice != adult_attack.voice, "the same direction should use different words in different stages")
	_expect_true(not model.is_muffled_voice(adult_attack.voice), "adult direction voice should be readable")


func _test_direction_symbols_are_semantic_not_raw_axes() -> void:
	var model = GameplayModel.new()

	_expect_equal(model.get_direction_symbol(GameplayModel.DIR_UP), "规训 / 权威", "Up should be represented as discipline or authority")
	_expect_equal(model.get_direction_symbol(GameplayModel.DIR_DOWN), "责任 / 牵挂", "Down should be represented as responsibility or care")
	_expect_equal(model.get_direction_symbol(GameplayModel.DIR_LEFT), "审慎 / 退缩", "Left should be represented as caution or withdrawal")
	_expect_equal(model.get_direction_symbol(GameplayModel.DIR_RIGHT), "冲动 / 机会", "Right should be represented as impulse or opportunity")
	_expect_true(not model.get_direction_symbol(GameplayModel.DIR_UP).contains("上"), "direction symbol should not collapse into raw axis naming")


func _test_approach_audio_gets_stronger_and_higher_near_core() -> void:
	var model = GameplayModel.new()
	var far_distance := GameplayModel.SPAWN_DISTANCE
	var near_distance := GameplayModel.CORE_RADIUS + 12.0

	_expect_true(model.get_approach_intensity(near_distance) > model.get_approach_intensity(far_distance), "approach audio should grow louder near the core")
	_expect_true(model.get_approach_pitch_scale(near_distance) > model.get_approach_pitch_scale(far_distance), "approach audio should rise in pitch near the core")


func _test_old_age_attacks_feel_slower_than_youth() -> void:
	var model = GameplayModel.new()
	model.set_stage_index(2)
	var youth_speed := model.get_attack_speed()
	model.set_stage_index(3)
	var old_age_speed := model.get_attack_speed()

	_expect_true(old_age_speed < youth_speed, "old age should make incoming attacks feel slower than youth")


func _test_age_clarity_rises_then_falls() -> void:
	var model = GameplayModel.new()
	_expect_true(model.has_method("get_age_clarity"), "model should expose continuous age clarity")
	if not model.has_method("get_age_clarity"):
		return

	model.elapsed_time = 0.0
	var infant_clarity: float = model.call("get_age_clarity")
	model.elapsed_time = GameplayModel.STAGE_DURATION * 2.0
	var youth_clarity: float = model.call("get_age_clarity")
	model.elapsed_time = GameplayModel.TOTAL_DURATION - 1.0
	var old_clarity: float = model.call("get_age_clarity")

	_expect_true(infant_clarity < youth_clarity, "clarity should rise from infancy into youth")
	_expect_true(old_clarity < youth_clarity, "clarity should fall again in old age")


func _test_age_baselines_do_not_jump_at_stage_boundary() -> void:
	var model = GameplayModel.new()
	_expect_true(model.has_method("get_age_parry_width_multiplier"), "model should expose continuous age baselines")
	if not model.has_method("get_age_parry_width_multiplier"):
		return

	model.elapsed_time = GameplayModel.STAGE_DURATION - 0.1
	var before_boundary: float = model.call("get_age_parry_width_multiplier")
	model.elapsed_time = GameplayModel.STAGE_DURATION + 0.1
	var after_boundary: float = model.call("get_age_parry_width_multiplier")

	_expect_true(absf(before_boundary - after_boundary) < 0.08, "age baseline should blend smoothly across life-stage boundaries")


func _test_age_audio_clarity_blends_across_stage_boundary() -> void:
	var model = GameplayModel.new()
	_expect_true(model.has_method("get_age_audio_clarity"), "model should expose continuous audio clarity")
	if not model.has_method("get_age_audio_clarity"):
		return

	model.elapsed_time = GameplayModel.STAGE_DURATION - 0.1
	var before_boundary: float = model.call("get_age_audio_clarity")
	model.elapsed_time = GameplayModel.STAGE_DURATION + 0.1
	var after_boundary: float = model.call("get_age_audio_clarity")

	_expect_true(absf(before_boundary - after_boundary) < 0.08, "audio clarity should not jump when stage label changes")


func _test_spawn_intervals_are_not_constant() -> void:
	var model = GameplayModel.new()
	model.set_stage_index(2)
	model.set("_spawn_count", 0)
	var first_interval: float = model.call("_spawn_interval")
	model.set("_spawn_count", 1)
	var second_interval: float = model.call("_spawn_interval")

	_expect_true(absf(first_interval - second_interval) > 0.01, "spawn intervals should vary so timing is not fully linear")


func _test_attack_motion_has_fast_slow_tempo() -> void:
	var model = GameplayModel.new()
	_expect_true(model.has_method("get_attack_motion_scale"), "model should expose attack motion scale for fast/slow tempo")
	if not model.has_method("get_attack_motion_scale"):
		return

	var attack = model.spawn_attack(GameplayModel.DIR_RIGHT, GameplayModel.SPAWN_DISTANCE)
	_expect_true(attack.has("tempo"), "spawned attacks should carry a tempo profile")
	if not attack.has("tempo"):
		return

	attack["tempo"] = "slow_fast"
	attack["distance"] = GameplayModel.SPAWN_DISTANCE
	var far_scale: float = model.call("get_attack_motion_scale", attack)
	attack["distance"] = GameplayModel.CORE_RADIUS + 8.0
	var near_scale: float = model.call("get_attack_motion_scale", attack)

	_expect_true(near_scale > far_scale + 0.2, "slow-fast attacks should speed up near the core")


func _test_down_pressure_gets_heavier_when_responsibility_is_damaged() -> void:
	var model = GameplayModel.new()
	model.set_stage_index(2)
	model.parameter_levels[GameplayModel.DIR_DOWN] = 2
	model.spawn_attack(GameplayModel.DIR_DOWN, GameplayModel.RING_RADIUS)

	var first_result = model.attempt_parry(GameplayModel.DIR_DOWN)
	_expect_equal(first_result.kind, "burden", "damaged responsibility should make Down pressure require an extra response")
	_expect_equal(model.attacks.size(), 1, "first response should weaken but not remove a heavy responsibility attack")

	var second_result = model.attempt_parry(GameplayModel.DIR_DOWN)
	_expect_true(second_result.kind == "parry" or second_result.kind == "perfect", "second response should finally block the heavy responsibility attack")
	_expect_equal(model.attacks.size(), 0, "second response should remove the heavy responsibility attack")


func _test_game_over_boundary_exposes_warning_and_failure_radius() -> void:
	var model = GameplayModel.new()
	_expect_true(model.has_method("get_game_over_boundary_radius"), "model should expose visible failure boundary radius")
	if not model.has_method("get_game_over_boundary_radius"):
		return

	model.set_stage_index(2)
	var boundary: float = model.call("get_game_over_boundary_radius")
	_expect_approx(boundary, GameplayModel.GAME_OVER_DRIFT, 0.001, "adult visible boundary should match game-over drift threshold")

	model.ring_drift_offset = Vector2.UP * (boundary - 1.0)
	_expect_equal(model.game_over, false, "being just inside the visible boundary should still be playable")
	model.apply_hit(GameplayModel.DIR_UP)
	_expect_equal(model.game_over, true, "crossing the visible boundary should trigger game over")


func _test_drift_warning_reports_dominant_direction() -> void:
	var model = GameplayModel.new()
	model.set_stage_index(2)
	model.apply_hit(GameplayModel.DIR_LEFT)
	model.apply_hit(GameplayModel.DIR_LEFT)
	model.apply_hit(GameplayModel.DIR_LEFT)
	model.apply_hit(GameplayModel.DIR_LEFT)

	var warning = model.get_drift_warning()

	_expect_equal(warning.direction, GameplayModel.DIR_LEFT, "warning should report the dominant dragged direction")
	_expect_true(warning.intensity > 0.0, "warning should include non-zero intensity")
	_expect_equal(model.game_over, false, "warning should appear before game over")


func _test_childhood_hits_warn_before_game_over() -> void:
	var model = GameplayModel.new()
	model.set_stage_index(0)

	model.apply_hit(GameplayModel.DIR_UP)
	model.apply_hit(GameplayModel.DIR_UP)
	model.apply_hit(GameplayModel.DIR_UP)

	var warning = model.get_drift_warning()

	_expect_equal(warning.direction, GameplayModel.DIR_UP, "childhood should warn before hard failure")
	_expect_true(warning.intensity > 0.0, "childhood warning should show visible urgency")
	_expect_equal(model.game_over, false, "childhood should not game over after only three low-information misses")


func _test_childhood_allows_longer_low_information_onboarding() -> void:
	var model = GameplayModel.new()
	model.set_stage_index(0)

	for _index in range(6):
		model.apply_hit(GameplayModel.DIR_UP)

	var warning = model.get_drift_warning()

	_expect_equal(warning.direction, GameplayModel.DIR_UP, "childhood should still surface the dragging direction")
	_expect_true(warning.intensity > 0.35, "six childhood misses should make the warning hard to ignore")
	_expect_equal(model.game_over, false, "childhood should still be playable after six low-information misses")


func _test_childhood_repeated_hits_eventually_game_over() -> void:
	var model = GameplayModel.new()
	model.set_stage_index(0)

	for _index in range(10):
		model.apply_hit(GameplayModel.DIR_UP)

	_expect_equal(model.game_over, true, "being dragged too far should cause game over")
	_expect_equal(model.completed, true, "game over should stop the run")
	_expect_equal(model.failure_direction, GameplayModel.DIR_UP, "game over should remember the dragging direction")


func _test_excessive_drift_causes_game_over() -> void:
	var model = GameplayModel.new()
	model.set_stage_index(2)
	model.ring_drift_offset = Vector2.UP * (GameplayModel.GAME_OVER_DRIFT - 5.0)

	model.apply_hit(GameplayModel.DIR_UP)

	_expect_equal(model.game_over, true, "later-life excessive drift should cause game over")
	_expect_equal(model.completed, true, "game over should stop the run")
	_expect_equal(model.failure_direction, GameplayModel.DIR_UP, "game over should remember the dragging direction")


func _test_shifted_core_receives_hits_at_shifted_position() -> void:
	var model = GameplayModel.new()
	model.set_stage_index(2)
	model.ring_drift_offset = Vector2.RIGHT * 80.0
	model.spawn_attack(GameplayModel.DIR_RIGHT, GameplayModel.CORE_RADIUS - 1.0)

	model.tick(0.01, false)

	_expect_equal(model.last_event.kind, "hit", "pressure attacks should hit the shifted self/core, not the original center")
	_expect_equal(model.stats.hits[GameplayModel.DIR_RIGHT], 1, "shifted core hit should count as a Right hit")
	_expect_equal(model.attacks.size(), 0, "attack should be removed after hitting shifted core")


func _test_shifted_track_moves_with_whole_self() -> void:
	var model = GameplayModel.new()
	model.set_stage_index(2)
	model.ring_drift_offset = Vector2.UP * 80.0
	model.spawn_attack(GameplayModel.DIR_RIGHT, GameplayModel.CORE_RADIUS - 1.0)

	model.tick(0.01, false)

	_expect_equal(model.last_event.kind, "hit", "side attacks should travel on the shifted self's track, not the original center line")
	_expect_equal(model.stats.hits[GameplayModel.DIR_RIGHT], 1, "shifted track hit should count by incoming direction")


func _test_event_timeline_records_life_signal_events() -> void:
	var model = GameplayModel.new()
	_expect_true(model.get("event_timeline") is Array, "model should expose event timeline for the life-signal ending")
	if not model.get("event_timeline") is Array:
		return

	model.spawn_attack(GameplayModel.DIR_LEFT, GameplayModel.RING_RADIUS)
	model.attempt_parry(GameplayModel.DIR_LEFT)
	var timeline: Array = model.get("event_timeline")

	_expect_true(timeline.size() > 0, "parry should add a life-signal event")
	if timeline.is_empty():
		return
	_expect_equal(timeline[-1].kind, "perfect", "perfect parry should record a positive signal event")
	_expect_true(float(timeline[-1].signal) > 0.0, "perfect parry signal should rise above the baseline")

	model.apply_hit(GameplayModel.DIR_RIGHT)
	timeline = model.get("event_timeline")
	_expect_equal(timeline[-1].kind, "hit", "hit should record a negative signal event")
	_expect_true(float(timeline[-1].signal) < 0.0, "hit signal should fall below the baseline")


func _test_life_signal_bins_dense_events() -> void:
	var model = GameplayModel.new()
	_expect_true(model.has_method("get_life_signal_events"), "model should expose display-ready life-signal events")
	if not model.has_method("get_life_signal_events"):
		return

	for index in range(48):
		model.event_timeline.append({
			"time": float(index) * 4.0,
			"stage": index % 4,
			"kind": "hit" if index % 2 == 0 else "perfect",
			"direction": GameplayModel.DIRECTIONS[index % GameplayModel.DIRECTIONS.size()],
			"signal": -0.85 if index % 2 == 0 else 1.0,
			"drift": Vector2.ZERO,
		})

	var display_events: Array = model.call("get_life_signal_events", 24)
	_expect_true(display_events.size() <= 24, "dense ending chart should be binned to a readable number of events")
	_expect_true(display_events.size() >= 12, "binned ending chart should keep enough shape to read the life signal")


func _test_direction_summary_language_is_concrete() -> void:
	var model = GameplayModel.new()
	_expect_true(model.has_method("get_direction_summary"), "model should expose concrete ending language per direction")
	_expect_true(model.has_method("get_dominant_bias_sentence"), "model should expose a concrete dominant-bias sentence")
	if not model.has_method("get_direction_summary") or not model.has_method("get_dominant_bias_sentence"):
		return

	var up_summary: Dictionary = model.call("get_direction_summary", GameplayModel.DIR_UP)
	_expect_equal(up_summary.positive, "反抗规则", "Up positive ending language should be concrete")
	_expect_equal(up_summary.negative, "被规训压低", "Up negative ending language should be concrete")

	model.apply_hit(GameplayModel.DIR_DOWN)
	model.apply_hit(GameplayModel.DIR_DOWN)
	var sentence: String = model.call("get_dominant_bias_sentence")
	_expect_true(sentence.contains("责任") and sentence.contains("压"), "dominant bias sentence should name the concrete force that shaped the player")


func _test_game_over_during_attack_update_does_not_double_remove() -> void:
	var model = GameplayModel.new()
	model.elapsed_time = GameplayModel.STAGE_DURATION * 2.0
	model.set_stage_index(2)
	model.ring_drift_offset = Vector2.LEFT * (GameplayModel.GAME_OVER_DRIFT - 5.0)
	model.spawn_attack(GameplayModel.DIR_LEFT, GameplayModel.CORE_RADIUS - 1.0)

	model.tick(0.01, false)

	_expect_equal(model.game_over, true, "attack update should be able to trigger game over")
	_expect_equal(model.attacks.size(), 0, "game over should leave no active attacks")


func _test_visible_feedback_collapses_perfect_into_blocked() -> void:
	var model = GameplayModel.new()
	_expect_true(model.has_method("get_visible_event_kind"), "model should expose visible two-state event mapping")
	if not model.has_method("get_visible_event_kind"):
		return

	_expect_equal(model.call("get_visible_event_kind", "perfect"), "parry", "perfect should be hidden from player-visible feedback")
	_expect_equal(model.call("get_visible_event_kind", "parry"), "parry", "normal parry should remain a blocked state")
	_expect_equal(model.call("get_visible_event_kind", "burden"), "parry", "heavy responsibility progress should still read as blocked")
	_expect_equal(model.call("get_visible_event_kind", "hit"), "miss", "hit should collapse into the not-blocked state")
	_expect_equal(model.call("get_visible_event_kind", "whiff"), "miss", "whiff should collapse into the not-blocked state")


func _test_attack_forms_are_semantic_not_round_orbs() -> void:
	var model = GameplayModel.new()
	_expect_true(model.has_method("get_attack_form"), "model should expose semantic attack forms for drawing")
	if not model.has_method("get_attack_form"):
		return

	_expect_equal(model.call("get_attack_form", GameplayModel.DIR_UP), "rigid_gate", "Up/discipline should draw as a rigid press, not a generic orb")
	_expect_equal(model.call("get_attack_form", GameplayModel.DIR_DOWN), "burden_weight", "Down/responsibility should draw as a heavy burden")
	_expect_equal(model.call("get_attack_form", GameplayModel.DIR_LEFT), "thought_thread", "Left/thought should draw as a winding thread")
	_expect_equal(model.call("get_attack_form", GameplayModel.DIR_RIGHT), "impulse_dart", "Right/impulse should draw as a fast dart")


func _test_left_thought_pressure_requires_a_short_hold() -> void:
	var model = GameplayModel.new()
	_expect_true(model.has_method("process_hold_parry"), "model should support hold-parry for thought pressure")
	if not model.has_method("process_hold_parry"):
		return

	model.set_stage_index(2)
	model.spawn_attack(GameplayModel.DIR_LEFT, GameplayModel.RING_RADIUS)
	var expected_hold_duration := 0.36
	var first = model.call("process_hold_parry", GameplayModel.DIR_LEFT, expected_hold_duration * 0.45)
	_expect_equal(first.kind, "holding", "first hold slice should wind down thought pressure without clearing it")
	_expect_equal(model.attacks.size(), 1, "thought pressure should remain until the hold completes")

	var second = model.call("process_hold_parry", GameplayModel.DIR_LEFT, expected_hold_duration * 0.65)
	_expect_true(second.kind == "parry" or second.kind == "perfect", "completed hold should block the thought pressure")
	_expect_equal(model.attacks.size(), 0, "completed hold should remove the thought pressure")


func _test_shifted_attack_offset_is_public_for_visuals() -> void:
	var model = GameplayModel.new()
	_expect_true(model.has_method("get_attack_offset"), "visual layer should not reimplement shifted attack targeting")
	if not model.has_method("get_attack_offset"):
		return

	model.ring_drift_offset = Vector2(80.0, -20.0)
	var attack = model.spawn_attack(GameplayModel.DIR_DOWN, 90.0)
	var offset: Vector2 = model.call("get_attack_offset", attack)
	_expect_equal(offset, Vector2(80.0, 70.0), "attack offset should include the shifted self center plus direction distance")


func _test_voice_asset_slots_exist_for_stage_direction_lines() -> void:
	var model = GameplayModel.new()
	_expect_true(model.has_method("get_voice_asset_path"), "model should declare replaceable voice asset slots")
	if not model.has_method("get_voice_asset_path"):
		return

	for stage in range(GameplayModel.STAGE_NAMES.size()):
		for direction in GameplayModel.DIRECTIONS:
			var path: String = model.call("get_voice_asset_path", stage, direction)
			_expect_true(path.begins_with("res://assets/voices/"), "voice assets should live under assets/voices")
			_expect_true(path.ends_with(".wav"), "voice asset slots should be WAV files")
			_expect_true(path.contains("/gptsovits/"), "default voice slots should target replaceable GPT-SoVITS assets")


func _test_parry_timing_readiness_explains_when_to_press() -> void:
	var model = GameplayModel.new()
	_expect_true(model.has_method("get_parry_readiness"), "model should expose timing readability for visual/audio cues")
	if not model.has_method("get_parry_readiness"):
		return

	var too_early: Dictionary = model.call("get_parry_readiness", GameplayModel.RING_RADIUS + model.get_parry_width())
	var ready: Dictionary = model.call("get_parry_readiness", GameplayModel.RING_RADIUS)
	var too_late: Dictionary = model.call("get_parry_readiness", GameplayModel.CORE_RADIUS + 2.0)

	_expect_equal(too_early.state, "early", "far pressure should read as too early")
	_expect_equal(ready.state, "ready", "pressure at the parry band should clearly read as ready")
	_expect_true(float(ready.intensity) > 0.95, "ready cue should be visually strong")
	_expect_equal(too_late.state, "late", "pressure inside the parry band should read as too late")


func _test_voice_generation_pipeline_prefers_gpt_sovits_assets() -> void:
	var model = GameplayModel.new()
	_expect_true(model.has_method("get_voice_generation_backend"), "model should expose the intended offline voice asset pipeline")
	if not model.has_method("get_voice_generation_backend"):
		return

	_expect_equal(model.call("get_voice_generation_backend"), "gpt_sovits_assets", "voice generation should target GPT-SoVITS replacement assets, not macOS say")
	_expect_true(FileAccess.file_exists("res://tools/generate_voice_assets_gptsovits.py"), "GPT-SoVITS asset-generation helper should exist")


func _expect_equal(actual, expected, message: String) -> void:
	if actual != expected:
		_fail(message + " | expected=%s actual=%s" % [str(expected), str(actual)])


func _expect_true(value: bool, message: String) -> void:
	if not value:
		_fail(message)


func _expect_approx(actual: float, expected: float, tolerance: float, message: String) -> void:
	if absf(actual - expected) > tolerance:
		_fail(message + " | expected=%s actual=%s" % [str(expected), str(actual)])


func _fail(message: String) -> void:
	_failures += 1
	push_error(message)
