extends RefCounted

const DIR_UP := "up"
const DIR_DOWN := "down"
const DIR_LEFT := "left"
const DIR_RIGHT := "right"
const DIRECTIONS := [DIR_UP, DIR_DOWN, DIR_LEFT, DIR_RIGHT]
const ATTACK_PRESSURE := "pressure"
const ATTACK_WARM := "warm"
const ATTACK_FORM_RIGID_GATE := "rigid_gate"
const ATTACK_FORM_BURDEN_WEIGHT := "burden_weight"
const ATTACK_FORM_THOUGHT_THREAD := "thought_thread"
const ATTACK_FORM_IMPULSE_DART := "impulse_dart"
const DIRECTION_VECTORS := {
	DIR_UP: Vector2.UP,
	DIR_DOWN: Vector2.DOWN,
	DIR_LEFT: Vector2.LEFT,
	DIR_RIGHT: Vector2.RIGHT,
}
const ATTACK_FORMS := {
	DIR_UP: ATTACK_FORM_RIGID_GATE,
	DIR_DOWN: ATTACK_FORM_BURDEN_WEIGHT,
	DIR_LEFT: ATTACK_FORM_THOUGHT_THREAD,
	DIR_RIGHT: ATTACK_FORM_IMPULSE_DART,
}
const DIRECTION_SYMBOLS := {
	DIR_UP: "规训 / 权威",
	DIR_DOWN: "责任 / 牵挂",
	DIR_LEFT: "审慎 / 退缩",
	DIR_RIGHT: "冲动 / 机会",
}

const STAGE_NAMES := ["幼年", "少年", "青年", "老年"]
const STAGE_DURATION := 60.0
const TOTAL_DURATION := STAGE_DURATION * 4.0
const STAGE_DIRECTIONS := [
	[DIR_UP],
	[DIR_UP, DIR_LEFT, DIR_RIGHT],
	[DIR_UP, DIR_LEFT, DIR_RIGHT, DIR_DOWN],
	[DIR_UP, DIR_LEFT, DIR_RIGHT, DIR_DOWN],
]

const CORE_RADIUS := 32.0
const RING_RADIUS := 120.0
const BASE_RING_WIDTH := 48.0
const PERFECT_BAND := 14.0
const SPAWN_DISTANCE := 520.0
const BASE_ATTACK_SPEED := 185.0
const WHIFF_LOCK_DURATION := 0.28
const WHIFF_STUN_DURATION := 0.34
const LEFT_HOLD_DURATION := 0.36
const HIT_INVULNERABILITY := 0.65
const DRIFT_PER_HIT := 28.0
const DRIFT_REPAIR_ON_PERFECT := 18.0
const WARNING_DRIFT := 84.0
const GAME_OVER_DRIFT := 150.0
const MAX_DRIFT := 170.0
const CHILDHOOD_WARNING_DRIFT := 70.0
const CHILDHOOD_GAME_OVER_DRIFT := 280.0
const CHILDHOOD_MAX_DRIFT := 300.0
const CHILDHOOD_DRIFT_MULTIPLIER := 0.5
const SELF_METER_MAX := 5.0
const CENTER_COST_PER_SECOND := 1.2
const CENTER_SPEED := 105.0

const HIT_STUN_LEVELS := [0.10, 0.20, 0.35, 0.50]
const CENTERING_MULTIPLIERS := [1.0, 0.8, 0.6, 0.4]
const RING_WIDTH_MULTIPLIERS := [1.0, 0.85, 0.70, 0.55]
const SPEED_MULTIPLIERS := [1.0, 1.15, 1.30, 1.50]
const STAGE_SPEED_MULTIPLIERS := [0.92, 1.08, 1.0, 0.78]
const TEMPO_STEADY := "steady"
const TEMPO_SLOW_FAST := "slow_fast"
const TEMPO_FAST_SLOW := "fast_slow"
const TEMPO_PROFILES := [TEMPO_STEADY, TEMPO_SLOW_FAST, TEMPO_FAST_SLOW, TEMPO_STEADY, TEMPO_FAST_SLOW, TEMPO_SLOW_FAST]
const SPAWN_INTERVAL_OFFSETS := [0.0, 0.18, -0.10, 0.08, -0.16, 0.12]
const DIRECTION_SUMMARIES := {
	DIR_UP: {"positive": "反抗规则", "negative": "被规训压低"},
	DIR_DOWN: {"positive": "承担责任", "negative": "被责任压垮"},
	DIR_LEFT: {"positive": "未雨绸缪", "negative": "思虑过重"},
	DIR_RIGHT: {"positive": "勇气可嘉", "negative": "有勇无谋"},
}

const MUFFLED_VOICES := ["░░░", "▒▒▒", "≋≋≋", "⌁⌁⌁"]
const VOICES_BY_STAGE := [
	{
		DIR_UP: MUFFLED_VOICES,
		DIR_DOWN: MUFFLED_VOICES,
		DIR_LEFT: MUFFLED_VOICES,
		DIR_RIGHT: MUFFLED_VOICES,
	},
	{
		DIR_UP: ["听话。", "要乖。", "规矩就是这样。", "别顶嘴。"],
		DIR_DOWN: ["别添乱。", "帮一下。", "你该懂事。", "别掉队。"],
		DIR_LEFT: ["再想想。", "等等。", "别冲动。", "会不会错？"],
		DIR_RIGHT: ["快一点。", "现在。", "别输。", "证明自己。"],
	},
	{
		DIR_UP: ["你应该...", "这是标准。", "别让人失望。", "按规矩来。"],
		DIR_DOWN: ["他们需要你。", "照顾好。", "别放下。", "这是你的责任。"],
		DIR_LEFT: ["你确定吗？", "还是算了。", "再稳一点。", "风险太大。"],
		DIR_RIGHT: ["别错过。", "马上决定。", "机会不等人。", "向前。"],
	},
	{
		DIR_UP: ["……应该……", "……规矩……", "……听见了吗……", "……"],
		DIR_DOWN: ["……还要照顾……", "……别放下……", "……责任……", "……"],
		DIR_LEFT: ["……再想……", "……等等……", "……算了……", "……"],
		DIR_RIGHT: ["……快……", "……现在……", "……别错过……", "……"],
	},
]
const WARM_VOICES := ["可以慢一点。", "我在。", "不用证明。", "先回来。"]
const VOICE_ASSET_ROOT := "res://assets/voices/gptsovits/"

var parameter_levels: Dictionary
var stats: Dictionary
var attacks: Array[Dictionary] = []
var history: Array[Dictionary] = []
var attack_timeline: Array[Dictionary] = []
var event_timeline: Array[Dictionary] = []

var ring_drift_offset := Vector2.ZERO
var self_meter := 0.0
var whiff_lock_timer := 0.0
var invulnerable_timer := 0.0
var hit_stun_timer := 0.0
var elapsed_time := 0.0
var stage_index := 0
var completed := false
var game_over := false
var failure_direction := ""
var current_voice := ""
var centering_active := false
var last_event := {"kind": "none"}
var event_serial := 0

var _spawn_timer := 0.55
var _spawn_count := 0
var _next_attack_id := 1
var _voice_indices: Dictionary
var _history_timer := 0.0

func _init() -> void:
	reset()


func reset() -> void:
	parameter_levels = _direction_map(0)
	stats = {
		"hits": _direction_map(0),
		"parries": _direction_map(0),
		"perfects": _direction_map(0),
		"whiffs": 0,
		"warm_accepted": 0,
		"warm_rejected": 0,
	}
	_voice_indices = _direction_map(0)
	attacks.clear()
	history.clear()
	attack_timeline.clear()
	event_timeline.clear()
	ring_drift_offset = Vector2.ZERO
	self_meter = 0.0
	whiff_lock_timer = 0.0
	invulnerable_timer = 0.0
	hit_stun_timer = 0.0
	elapsed_time = 0.0
	stage_index = 0
	completed = false
	game_over = false
	failure_direction = ""
	current_voice = ""
	centering_active = false
	last_event = {"kind": "none"}
	event_serial = 0
	_spawn_timer = 0.55
	_spawn_count = 0
	_next_attack_id = 1
	_history_timer = 0.0
	_record_history()


func set_stage_index(value: int) -> void:
	stage_index = clampi(value, 0, STAGE_NAMES.size() - 1)


func tick(delta: float, center_pressed: bool = false) -> void:
	if delta <= 0.0:
		return

	centering_active = false
	_update_timers(delta)

	if center_pressed:
		_apply_centering(delta)

	if completed:
		return

	elapsed_time += delta
	stage_index = min(int(elapsed_time / STAGE_DURATION), STAGE_NAMES.size() - 1)
	if elapsed_time >= TOTAL_DURATION:
		completed = true
		attacks.clear()
		_record_history()
		return

	_update_spawning(delta)
	_update_attacks(delta)
	_update_history(delta)


func spawn_attack(direction: String, distance: float = SPAWN_DISTANCE, attack_kind: String = ATTACK_PRESSURE) -> Dictionary:
	var attack := {
		"id": _next_attack_id,
		"direction": direction,
		"distance": distance,
		"kind": attack_kind,
		"voice": _next_voice(direction, attack_kind),
		"voice_asset": get_voice_asset_path(stage_index, direction) if attack_kind == ATTACK_PRESSURE else get_warm_voice_asset_path(),
		"tempo": _next_tempo(attack_kind),
		"form": get_attack_form(direction),
		"guard": _parry_count_required(direction, attack_kind),
		"hold_progress": 0.0,
	}
	_next_attack_id += 1
	attacks.append(attack)
	attack_timeline.append({
		"id": attack["id"],
		"time": elapsed_time,
		"stage": stage_index,
		"direction": direction,
		"kind": attack_kind,
	})
	current_voice = attack["voice"]
	return attack


func attempt_parry(direction: String) -> Dictionary:
	if completed:
		return _set_event({"kind": "complete"})
	if whiff_lock_timer > 0.0:
		return _set_event({"kind": "locked", "time": whiff_lock_timer})
	if hit_stun_timer > 0.0:
		return _set_event({"kind": "stunned", "time": hit_stun_timer})
	if centering_active:
		return _set_event({"kind": "centering"})

	var target_index := _find_parry_target(direction)
	if target_index == -1:
		_apply_wrong_input_punish()
		stats["whiffs"] += 1
		_record_signal_event("whiff", direction, -0.35)
		return _set_event({"kind": "whiff", "direction": direction})

	var attack := attacks[target_index]
	if attack.get("kind", ATTACK_PRESSURE) == ATTACK_WARM:
		attacks.remove_at(target_index)
		self_meter = maxf(0.0, self_meter - 1.0)
		stats["warm_rejected"] += 1
		_apply_wrong_input_punish()
		_record_signal_event("rejected", direction, -0.65)
		return _set_event({"kind": "rejected", "direction": direction})

	var accuracy := _ring_accuracy(attack)
	var perfect := accuracy <= PERFECT_BAND

	if int(attack.get("guard", 1)) > 1:
		attack["guard"] = int(attack["guard"]) - 1
		attacks[target_index] = attack
		self_meter = minf(SELF_METER_MAX, self_meter + 0.35)
		_record_signal_event("burden", direction, 0.20)
		return _set_event({"kind": "burden", "direction": direction, "accuracy": accuracy})

	return _complete_pressure_parry(target_index, direction, accuracy, perfect)


func is_parry_input_locked() -> bool:
	return completed or game_over or whiff_lock_timer > 0.0 or hit_stun_timer > 0.0 or centering_active


func process_hold_parry(direction: String, delta: float) -> Dictionary:
	if completed:
		return {"kind": "complete"}
	if whiff_lock_timer > 0.0:
		return {"kind": "locked", "time": whiff_lock_timer}
	if hit_stun_timer > 0.0:
		return {"kind": "stunned", "time": hit_stun_timer}
	if centering_active:
		return {"kind": "centering"}

	var target_index := _find_parry_target(direction)
	if target_index == -1:
		_apply_wrong_input_punish()
		stats["whiffs"] += 1
		_record_signal_event("whiff", direction, -0.35)
		return _set_event({"kind": "whiff", "direction": direction})

	var attack := attacks[target_index]
	if not _requires_hold(attack):
		return attempt_parry(direction)

	var accuracy := _ring_accuracy(attack)
	attack["hold_progress"] = float(attack.get("hold_progress", 0.0)) + maxf(0.0, delta)
	attacks[target_index] = attack
	if float(attack["hold_progress"]) < LEFT_HOLD_DURATION:
		return {"kind": "holding", "direction": direction, "progress": float(attack["hold_progress"]) / LEFT_HOLD_DURATION}

	return _complete_pressure_parry(target_index, direction, accuracy, accuracy <= PERFECT_BAND)


func apply_hit(direction: String) -> Dictionary:
	var weight := 2 if stage_index <= 1 else 1
	parameter_levels[direction] = mini(3, parameter_levels[direction] + weight)
	stats["hits"][direction] += 1

	var drift_weight := float(weight) * _current_drift_multiplier()
	ring_drift_offset += DIRECTION_VECTORS[direction] * DRIFT_PER_HIT * drift_weight
	var max_drift := _current_max_drift()
	if ring_drift_offset.length() > max_drift:
		ring_drift_offset = ring_drift_offset.normalized() * max_drift

	if ring_drift_offset.length() >= _current_game_over_drift():
		game_over = true
		completed = true
		failure_direction = _dominant_drift_direction()
		attacks.clear()
		_record_history()
		_record_signal_event("game_over", failure_direction, -1.25)
		return _set_event({"kind": "game_over", "direction": failure_direction, "weight": weight})

	hit_stun_timer = get_hit_stun_duration()
	invulnerable_timer = HIT_INVULNERABILITY
	_record_signal_event("hit", direction, -0.85)
	return _set_event({"kind": "hit", "direction": direction, "weight": weight})


func get_stage_name() -> String:
	return STAGE_NAMES[stage_index]


func get_allowed_directions() -> Array:
	return STAGE_DIRECTIONS[stage_index]


func get_hit_stun_duration() -> float:
	return HIT_STUN_LEVELS[parameter_levels[DIR_UP]] * get_age_stun_multiplier()


func get_centering_multiplier() -> float:
	return CENTERING_MULTIPLIERS[parameter_levels[DIR_DOWN]] * get_age_centering_multiplier()


func get_parry_width() -> float:
	return BASE_RING_WIDTH * RING_WIDTH_MULTIPLIERS[parameter_levels[DIR_LEFT]] * get_age_parry_width_multiplier()


func get_attack_speed_multiplier() -> float:
	return SPEED_MULTIPLIERS[parameter_levels[DIR_RIGHT]]


func get_attack_speed() -> float:
	return BASE_ATTACK_SPEED * get_attack_speed_multiplier() * get_stage_attack_speed_multiplier()


func get_life_progress() -> float:
	var elapsed_progress := elapsed_time / TOTAL_DURATION
	var manual_stage_progress := float(stage_index) / float(STAGE_NAMES.size())
	return clampf(maxf(elapsed_progress, manual_stage_progress), 0.0, 1.0)


func get_age_clarity() -> float:
	var progress := get_life_progress()
	if progress < 0.56:
		return smoothstep(0.0, 0.56, progress)
	return 1.0 - 0.68 * smoothstep(0.56, 1.0, progress)


func get_age_audio_clarity() -> float:
	return get_age_clarity()


func get_age_darkness_alpha() -> float:
	var clarity := get_age_clarity()
	return lerpf(0.78, 0.08, clarity)


func get_age_vision_radius() -> float:
	var clarity := get_age_clarity()
	return lerpf(128.0, 540.0, clarity)


func get_age_stun_multiplier() -> float:
	var progress := get_life_progress()
	if progress < 0.55:
		return lerpf(1.22, 0.82, smoothstep(0.0, 0.55, progress))
	return lerpf(0.82, 1.18, smoothstep(0.55, 1.0, progress))


func get_age_centering_multiplier() -> float:
	var progress := get_life_progress()
	if progress < 0.55:
		return lerpf(0.76, 1.16, smoothstep(0.0, 0.55, progress))
	return lerpf(1.16, 0.74, smoothstep(0.55, 1.0, progress))


func get_age_parry_width_multiplier() -> float:
	var progress := get_life_progress()
	if progress < 0.55:
		return lerpf(1.20, 0.98, smoothstep(0.0, 0.55, progress))
	return lerpf(0.98, 1.12, smoothstep(0.55, 1.0, progress))


func get_attack_motion_scale(attack: Dictionary) -> float:
	var approach := get_approach_intensity(float(attack.get("distance", SPAWN_DISTANCE)))
	match String(attack.get("tempo", TEMPO_STEADY)):
		TEMPO_SLOW_FAST:
			return lerpf(0.66, 1.48, approach)
		TEMPO_FAST_SLOW:
			return lerpf(1.42, 0.74, approach)
		_:
			return 1.0


func get_stage_attack_speed_multiplier() -> float:
	var progress := get_life_progress()
	if progress < 0.55:
		return lerpf(0.86, 1.10, smoothstep(0.0, 0.55, progress))
	return lerpf(1.10, 0.74, smoothstep(0.55, 1.0, progress))


func get_stage_progress() -> float:
	var local_time := fmod(elapsed_time, STAGE_DURATION)
	if completed:
		return 1.0
	return clampf(local_time / STAGE_DURATION, 0.0, 1.0)


func get_run_progress() -> float:
	return clampf(elapsed_time / TOTAL_DURATION, 0.0, 1.0)


func direction_vector(direction: String) -> Vector2:
	return DIRECTION_VECTORS[direction]


func is_muffled_voice(voice: String) -> bool:
	return MUFFLED_VOICES.has(voice)


func is_garbled_voice(voice: String) -> bool:
	return MUFFLED_VOICES.has(voice)


func get_direction_symbol(direction: String) -> String:
	return DIRECTION_SYMBOLS[direction]


func get_attack_form(direction: String) -> String:
	return ATTACK_FORMS[direction]


func get_visible_event_kind(kind: String) -> String:
	match kind:
		"perfect", "parry", "burden", "warm":
			return "parry"
		"hit", "whiff", "locked", "stunned", "rejected", "game_over":
			return "miss"
		_:
			return kind


func get_attack_offset(attack: Dictionary) -> Vector2:
	return _attack_position(attack)


func get_voice_asset_path(stage: int, direction: String) -> String:
	return "%sstage_%d_%s.wav" % [VOICE_ASSET_ROOT, clampi(stage, 0, STAGE_NAMES.size() - 1), direction]


func get_warm_voice_asset_path() -> String:
	return VOICE_ASSET_ROOT + "warm.wav"


func get_voice_generation_backend() -> String:
	return "gpt_sovits_assets"


func get_approach_intensity(distance: float) -> float:
	var normalized := 1.0 - ((distance - CORE_RADIUS) / (SPAWN_DISTANCE - CORE_RADIUS))
	return clampf(normalized, 0.0, 1.0)


func get_approach_pitch_scale(distance: float) -> float:
	return lerpf(0.72, 1.22, get_approach_intensity(distance))


func get_parry_readiness(distance: float) -> Dictionary:
	var accuracy := absf(distance - RING_RADIUS)
	var active_limit := get_parry_width() * 0.5
	if accuracy <= active_limit:
		return {
			"state": "ready",
			"intensity": 1.0 - clampf(accuracy / active_limit, 0.0, 1.0) * 0.35,
		}
	if distance > RING_RADIUS:
		var early_range := maxf(1.0, SPAWN_DISTANCE - RING_RADIUS)
		return {
			"state": "early",
			"intensity": 1.0 - clampf((distance - RING_RADIUS) / early_range, 0.0, 1.0),
		}
	return {
		"state": "late",
		"intensity": 1.0 - clampf((RING_RADIUS - distance) / maxf(1.0, RING_RADIUS - CORE_RADIUS), 0.0, 1.0),
	}


func get_drift_warning() -> Dictionary:
	var drift := ring_drift_offset.length()
	var warning_drift := _current_warning_drift()
	if drift < warning_drift or game_over:
		return {"direction": "", "intensity": 0.0}
	var game_over_drift := _current_game_over_drift()
	return {
		"direction": _dominant_drift_direction(),
		"intensity": clampf((drift - warning_drift) / (game_over_drift - warning_drift), 0.0, 1.0),
	}


func get_game_over_boundary_radius() -> float:
	return _current_game_over_drift()


func get_life_signal_events(max_events: int = 32) -> Array:
	if max_events <= 0 or event_timeline.size() <= max_events:
		return event_timeline.duplicate()

	var result: Array = []
	var bucket_count: int = max_events
	var bucket_width := TOTAL_DURATION / float(bucket_count)
	for bucket in range(bucket_count):
		var start_time := float(bucket) * bucket_width
		var end_time := start_time + bucket_width
		var strongest := {}
		var strongest_abs := -1.0
		for entry in event_timeline:
			var time := float(entry["time"])
			if time < start_time or time >= end_time:
				continue
			var signal_value := float(entry["signal"])
			if absf(signal_value) > strongest_abs:
				strongest = entry
				strongest_abs = absf(signal_value)
		if not strongest.is_empty():
			result.append(strongest)
	return result


func get_direction_summary(direction: String) -> Dictionary:
	return DIRECTION_SUMMARIES[direction]


func get_dominant_bias_direction() -> String:
	var strongest_direction := DIR_UP
	var strongest_hits := -1
	for direction in DIRECTIONS:
		var hits: int = stats["hits"][direction]
		if hits > strongest_hits:
			strongest_hits = hits
			strongest_direction = direction
	return strongest_direction


func get_dominant_bias_sentence() -> String:
	var direction := get_dominant_bias_direction()
	var summary: Dictionary = get_direction_summary(direction)
	return "这一生，你最常%s。" % String(summary["negative"])


func _update_timers(delta: float) -> void:
	whiff_lock_timer = maxf(0.0, whiff_lock_timer - delta)
	invulnerable_timer = maxf(0.0, invulnerable_timer - delta)
	hit_stun_timer = maxf(0.0, hit_stun_timer - delta)


func _apply_centering(delta: float) -> void:
	if self_meter <= 0.0 or ring_drift_offset.is_zero_approx():
		return

	var cost := CENTER_COST_PER_SECOND * delta
	var step := CENTER_SPEED * get_centering_multiplier() * delta
	self_meter = maxf(0.0, self_meter - cost)
	ring_drift_offset = ring_drift_offset.move_toward(Vector2.ZERO, step)
	centering_active = true
	_set_event({"kind": "centering"})


func _apply_wrong_input_punish() -> void:
	whiff_lock_timer = WHIFF_LOCK_DURATION
	hit_stun_timer = maxf(hit_stun_timer, WHIFF_STUN_DURATION)


func _update_spawning(delta: float) -> void:
	_spawn_timer -= delta
	while _spawn_timer <= 0.0:
		_spawn_next_attack()
		_spawn_timer += _spawn_interval()


func _spawn_next_attack() -> void:
	var allowed := get_allowed_directions()
	var sequence := [DIR_UP, DIR_LEFT, DIR_RIGHT, DIR_UP, DIR_DOWN, DIR_RIGHT, DIR_LEFT, DIR_UP]
	var candidates: Array = []
	for direction in sequence:
		if allowed.has(direction):
			candidates.append(direction)
	var direction: String = candidates[_spawn_count % candidates.size()]
	var attack_kind := ATTACK_WARM if stage_index >= 2 and _spawn_count % 9 == 5 else ATTACK_PRESSURE
	_spawn_count += 1
	spawn_attack(direction, SPAWN_DISTANCE, attack_kind)


func _spawn_interval() -> float:
	var base := maxf(0.78, 1.32 - float(stage_index) * 0.14)
	var offset: float = SPAWN_INTERVAL_OFFSETS[_spawn_count % SPAWN_INTERVAL_OFFSETS.size()]
	return maxf(0.62, base + offset)


func _update_attacks(delta: float) -> void:
	for index in range(attacks.size() - 1, -1, -1):
		var attack := attacks[index]
		attack["distance"] = float(attack["distance"]) - get_attack_speed() * get_attack_motion_scale(attack) * delta
		if attack.has("hold_progress"):
			attack["hold_progress"] = maxf(0.0, float(attack["hold_progress"]) - delta * 0.28)
		attacks[index] = attack

		if _attack_core_distance(attack) <= CORE_RADIUS:
			if attack.get("kind", ATTACK_PRESSURE) == ATTACK_WARM:
				_accept_warm_voice()
			elif invulnerable_timer <= 0.0:
				apply_hit(attack["direction"])
				if completed:
					return
			attacks.remove_at(index)


func _find_parry_target(direction: String) -> int:
	var best_index := -1
	var best_accuracy := INF
	var active_limit := get_parry_width() * 0.5

	for index in range(attacks.size()):
		var attack := attacks[index]
		if attack["direction"] != direction:
			continue

		var accuracy := _ring_accuracy(attack)
		if accuracy <= active_limit and accuracy < best_accuracy:
			best_accuracy = accuracy
			best_index = index

	return best_index


func _ring_accuracy(attack: Dictionary) -> float:
	return absf(_attack_core_distance(attack) - RING_RADIUS)


func _attack_position(attack: Dictionary) -> Vector2:
	var direction := String(attack["direction"])
	return ring_drift_offset + DIRECTION_VECTORS[direction] * float(attack["distance"])


func _attack_core_distance(attack: Dictionary) -> float:
	return _attack_position(attack).distance_to(ring_drift_offset)


func _improve_parameter(direction: String) -> void:
	parameter_levels[direction] = maxi(0, parameter_levels[direction] - 1)
	ring_drift_offset = ring_drift_offset.move_toward(Vector2.ZERO, DRIFT_REPAIR_ON_PERFECT)


func _complete_pressure_parry(target_index: int, direction: String, accuracy: float, perfect: bool) -> Dictionary:
	attacks.remove_at(target_index)

	stats["parries"][direction] += 1
	self_meter = minf(SELF_METER_MAX, self_meter + (2.0 if perfect else 1.0))

	if perfect:
		stats["perfects"][direction] += 1
		_improve_parameter(direction)
		_record_signal_event("perfect", direction, 1.0)
		return _set_event({"kind": "perfect", "direction": direction, "accuracy": accuracy})

	_record_signal_event("parry", direction, 0.55)
	return _set_event({"kind": "parry", "direction": direction, "accuracy": accuracy})


func _requires_hold(attack: Dictionary) -> bool:
	return attack.get("kind", ATTACK_PRESSURE) == ATTACK_PRESSURE and attack.get("direction", "") == DIR_LEFT


func _accept_warm_voice() -> void:
	stats["warm_accepted"] += 1
	self_meter = minf(SELF_METER_MAX, self_meter + 1.5)
	ring_drift_offset = ring_drift_offset.move_toward(Vector2.ZERO, 42.0)
	_repair_strongest_parameter()
	_record_signal_event("warm", "", 0.65)
	_set_event({"kind": "warm"})


func _repair_strongest_parameter() -> void:
	var strongest_direction := DIR_UP
	var strongest_level := -1
	for direction in DIRECTIONS:
		var level: int = parameter_levels[direction]
		if level > strongest_level:
			strongest_level = level
			strongest_direction = direction
	if strongest_level > 0:
		parameter_levels[strongest_direction] = strongest_level - 1


func _next_voice(direction: String, attack_kind: String) -> String:
	if attack_kind == ATTACK_WARM:
		var warm_index: int = _spawn_count % WARM_VOICES.size()
		return WARM_VOICES[warm_index]

	var stage_voices: Dictionary = VOICES_BY_STAGE[stage_index]
	var voices: Array = stage_voices[direction]
	var index: int = _voice_indices[direction] % voices.size()
	_voice_indices[direction] += 1
	return voices[index]


func _next_tempo(attack_kind: String) -> String:
	if attack_kind == ATTACK_WARM:
		return TEMPO_STEADY
	return TEMPO_PROFILES[_spawn_count % TEMPO_PROFILES.size()]


func _parry_count_required(direction: String, attack_kind: String) -> int:
	if attack_kind != ATTACK_PRESSURE:
		return 1
	if direction != DIR_DOWN:
		return 1
	return 2 if parameter_levels[DIR_DOWN] >= 2 else 1


func _record_signal_event(kind: String, direction: String, signal_value: float) -> void:
	event_timeline.append({
		"time": elapsed_time,
		"stage": stage_index,
		"kind": kind,
		"direction": direction,
		"signal": signal_value,
		"drift": ring_drift_offset,
	})


func _dominant_drift_direction() -> String:
	if absf(ring_drift_offset.x) > absf(ring_drift_offset.y):
		return DIR_RIGHT if ring_drift_offset.x > 0.0 else DIR_LEFT
	return DIR_DOWN if ring_drift_offset.y > 0.0 else DIR_UP


func _current_warning_drift() -> float:
	return CHILDHOOD_WARNING_DRIFT if stage_index == 0 else WARNING_DRIFT


func _current_game_over_drift() -> float:
	return CHILDHOOD_GAME_OVER_DRIFT if stage_index == 0 else GAME_OVER_DRIFT


func _current_max_drift() -> float:
	return CHILDHOOD_MAX_DRIFT if stage_index == 0 else MAX_DRIFT


func _current_drift_multiplier() -> float:
	return CHILDHOOD_DRIFT_MULTIPLIER if stage_index == 0 else 1.0


func _update_history(delta: float) -> void:
	_history_timer -= delta
	if _history_timer <= 0.0:
		_history_timer = 1.0
		_record_history()


func _record_history() -> void:
	history.append({
		"time": elapsed_time,
		"stage": stage_index,
		"levels": parameter_levels.duplicate(),
		"drift": ring_drift_offset,
	})


func _set_event(event: Dictionary) -> Dictionary:
	last_event = event
	event_serial += 1
	return event


func _direction_map(default_value) -> Dictionary:
	var result := {}
	for direction in DIRECTIONS:
		result[direction] = default_value
	return result
