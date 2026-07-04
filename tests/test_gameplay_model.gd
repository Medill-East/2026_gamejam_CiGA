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
	_test_whiff_locks_input()
	_test_hit_grants_invulnerability()
	_test_centering_moves_ring_toward_true_center()
	_test_perfect_parry_repairs_direction_level()
	_test_accepting_warm_voice_repairs_drift()
	_test_parrying_warm_voice_rejects_it()


func _test_childhood_hit_has_anchoring_weight_and_drifts_ring() -> void:
	var model = GameplayModel.new()
	model.set_stage_index(0)

	model.apply_hit(GameplayModel.DIR_UP)

	_expect_equal(model.parameter_levels[GameplayModel.DIR_UP], 2, "childhood hit should add two Up levels")
	_expect_true(model.ring_drift_offset.y < 0.0, "Up hit should pull the ring upward")
	_expect_equal(model.stats.hits[GameplayModel.DIR_UP], 1, "hit stat should record Up hit")


func _test_whiff_locks_input() -> void:
	var model = GameplayModel.new()

	var result = model.attempt_parry(GameplayModel.DIR_LEFT)

	_expect_equal(result.kind, "whiff", "wrong or early input without active target should whiff")
	_expect_approx(model.whiff_lock_timer, GameplayModel.WHIFF_LOCK_DURATION, 0.001, "whiff should lock input")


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
	model.spawn_attack(GameplayModel.DIR_RIGHT, GameplayModel.CORE_RADIUS + 1.0, GameplayModel.ATTACK_WARM)

	model.tick(0.01, false)

	_expect_equal(model.last_event.kind, "warm", "warm voice should be accepted when it reaches the core")
	_expect_true(model.ring_drift_offset.x < 80.0, "accepted warm voice should repair drift")
	_expect_true(model.self_meter > 1.0, "accepted warm voice should restore Self Meter")
	_expect_equal(model.parameter_levels[GameplayModel.DIR_RIGHT], 1, "accepted warm voice should repair the strongest parameter")
	_expect_equal(model.stats.warm_accepted, 1, "accepted warm stat should increment")


func _test_parrying_warm_voice_rejects_it() -> void:
	var model = GameplayModel.new()
	model.self_meter = 2.0
	model.spawn_attack(GameplayModel.DIR_LEFT, GameplayModel.RING_RADIUS, GameplayModel.ATTACK_WARM)

	var result = model.attempt_parry(GameplayModel.DIR_LEFT)

	_expect_equal(result.kind, "rejected", "parrying warm voice should reject it")
	_expect_equal(model.attacks.size(), 0, "rejected warm voice should be removed")
	_expect_true(model.self_meter < 2.0, "rejecting warm voice should cost Self Meter")
	_expect_equal(model.stats.warm_rejected, 1, "rejected warm stat should increment")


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
