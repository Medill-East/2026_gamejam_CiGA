extends Node2D

const GameplayModel = preload("res://scripts/gameplay_model.gd")

const CORE_COLOR := Color(0.88, 0.91, 0.88)
const TEXT_COLOR := Color(0.92, 0.9, 0.84)
const MUTED_TEXT := Color(0.62, 0.65, 0.61)
const LANE_COLOR := Color(0.22, 0.25, 0.25, 0.62)
const RING_COLOR := Color(0.55, 0.86, 0.94, 0.58)
const TRUE_CENTER_COLOR := Color(0.75, 0.76, 0.70, 0.42)
const PRESSURE_COLOR := Color(0.96, 0.12, 0.10)
const WARM_COLOR := Color(1.0, 0.38, 0.74)
const WARM_INNER_COLOR := Color(1.0, 0.78, 0.90)
const DIRECTION_COLORS := {
	GameplayModel.DIR_UP: Color(0.64, 0.72, 0.90),
	GameplayModel.DIR_DOWN: Color(0.46, 0.72, 0.55),
	GameplayModel.DIR_LEFT: Color(0.70, 0.52, 0.92),
	GameplayModel.DIR_RIGHT: Color(0.96, 0.56, 0.26),
}
const CONTROL_LABELS := {
	GameplayModel.DIR_UP: "W / ↑",
	GameplayModel.DIR_DOWN: "S / ↓",
	GameplayModel.DIR_LEFT: "A / ←",
	GameplayModel.DIR_RIGHT: "D / →",
}
const ENDING_DIRECTION_LABELS := {
	GameplayModel.DIR_UP: "规训 / 权威",
	GameplayModel.DIR_DOWN: "责任 / 牵挂",
	GameplayModel.DIR_LEFT: "审慎 / 退缩",
	GameplayModel.DIR_RIGHT: "冲动 / 机会",
}
const EVENT_TEXT := {
	"parry": "挡住",
	"perfect": "挡住",
	"burden": "挡住",
	"hit": "受击",
	"whiff": "没挡住",
	"locked": "",
	"stunned": "",
	"centering": "归中",
	"warm": "挡住",
	"rejected": "没挡住",
	"game_over": "心跳停止",
}
const DRIFT_WARNING_TEXT := {
	GameplayModel.DIR_UP: "你快被规训压低",
	GameplayModel.DIR_DOWN: "你快被责任压垮",
	GameplayModel.DIR_LEFT: "你快被思虑拖住",
	GameplayModel.DIR_RIGHT: "你快被冲动带走",
}
const DIRECTION_TONES := {
	GameplayModel.DIR_UP: 185.0,
	GameplayModel.DIR_DOWN: 98.0,
	GameplayModel.DIR_LEFT: 270.0,
	GameplayModel.DIR_RIGHT: 430.0,
}

var _font := ThemeDB.fallback_font
var _model = GameplayModel.new()
var _last_event_serial := 0
var _known_attack_ids := {}
var _attack_cue_steps := {}
var _feedback_text := ""
var _feedback_color := Color.WHITE
var _feedback_timer := 0.0
var _shake_timer := 0.0
var _time_scale := 1.0
var _suppress_audio := false
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_cursor := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for _index in range(6):
		var player := AudioStreamPlayer.new()
		add_child(player)
		_sfx_players.append(player)


func _process(delta: float) -> void:
	var centering := Input.is_action_pressed("center_self")
	_model.tick(delta * _time_scale, centering)
	_process_hold_inputs(delta * _time_scale)
	_play_new_attack_cues()
	_consume_model_event()
	_feedback_timer = maxf(0.0, _feedback_timer - delta)
	_shake_timer = maxf(0.0, _shake_timer - delta)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R and _model.completed:
		_model.reset()
		_known_attack_ids.clear()
		_attack_cue_steps.clear()
		_feedback_text = ""
		return

	if event.is_action_pressed("parry_up"):
		_attempt_parry(GameplayModel.DIR_UP)
	elif event.is_action_pressed("parry_down"):
		_attempt_parry(GameplayModel.DIR_DOWN)
	elif event.is_action_pressed("parry_left"):
		return
	elif event.is_action_pressed("parry_right"):
		_attempt_parry(GameplayModel.DIR_RIGHT)


func _draw() -> void:
	var viewport_size := get_viewport_rect().size
	var center := viewport_size * 0.5
	_draw_background(viewport_size, center)

	if _model.completed:
		_draw_ending(viewport_size, center)
		return

	var shake := _shake_offset()
	var true_center := center + shake
	var self_center: Vector2 = true_center + _model.ring_drift_offset
	_draw_sectors(self_center, viewport_size)
	_draw_attacks(true_center)
	_draw_life_boundary(true_center)
	_draw_presence(self_center)
	_draw_core(self_center)
	_draw_hud(viewport_size, true_center)
	_draw_drift_warning(viewport_size, true_center)
	_draw_stage_foreground(viewport_size, true_center)


func _attempt_parry(direction: String) -> void:
	if _model.is_parry_input_locked():
		return

	var result: Dictionary = _model.attempt_parry(direction)
	_last_event_serial = _model.event_serial
	_show_event(result)


func _process_hold_inputs(delta: float) -> void:
	if not Input.is_action_pressed("parry_left"):
		return
	if _model.completed or _model.is_parry_input_locked():
		return
	var result: Dictionary = _model.process_hold_parry(GameplayModel.DIR_LEFT, delta)
	if _model.event_serial != _last_event_serial:
		_last_event_serial = _model.event_serial
		_show_event(result)


func _consume_model_event() -> void:
	if _model.event_serial == _last_event_serial:
		return

	_last_event_serial = _model.event_serial
	_show_event(_model.last_event)


func _show_event(event: Dictionary) -> void:
	var kind := String(event.get("kind", "none"))
	if kind == "none" or kind == "centering" or kind == "holding":
		return

	var visible_kind := _model.get_visible_event_kind(kind)
	if kind == "game_over":
		_feedback_text = EVENT_TEXT["game_over"]
	elif visible_kind == "parry":
		_feedback_text = EVENT_TEXT["parry"]
	elif visible_kind == "miss":
		_feedback_text = EVENT_TEXT.get(kind, EVENT_TEXT["whiff"])
	else:
		_feedback_text = EVENT_TEXT.get(kind, kind)
	if _feedback_text == "":
		return
	var direction := String(event.get("direction", ""))
	if visible_kind == "parry" and kind == "warm":
		_feedback_color = WARM_COLOR
	elif visible_kind == "miss" or kind == "game_over":
		_feedback_color = PRESSURE_COLOR
	else:
		_feedback_color = DIRECTION_COLORS.get(direction, TEXT_COLOR)
	_feedback_timer = 0.65
	_play_event_sound(kind, direction)
	if kind == "hit":
		_shake_timer = 0.22


func _draw_background(size: Vector2, center: Vector2) -> void:
	var progress := _model.get_run_progress()
	var clarity := _model.get_age_clarity()
	var old_shadow := smoothstep(0.62, 1.0, progress)
	var bg := Color(
		lerpf(0.004, 0.055, clarity) * lerpf(1.0, 0.45, old_shadow),
		lerpf(0.005, 0.052, clarity) * lerpf(1.0, 0.48, old_shadow),
		lerpf(0.006, 0.046, clarity) * lerpf(1.0, 0.55, old_shadow)
	)
	draw_rect(Rect2(Vector2.ZERO, size), bg, true)

	var memory_alpha := 0.07 + clarity * 0.12
	draw_circle(center, 520.0 + 70.0 * sin(progress * TAU), Color(0.09, 0.075, 0.06, memory_alpha))


func _draw_sectors(center: Vector2, size: Vector2) -> void:
	var allowed := _model.get_allowed_directions()
	var clarity := _model.get_age_clarity()
	for direction in GameplayModel.DIRECTIONS:
		var vector: Vector2 = _model.direction_vector(direction)
		var color: Color = DIRECTION_COLORS[direction]
		var is_active: bool = allowed.has(direction)
		var side_anchor := _voice_anchor(center, direction)
		if is_active and clarity > 0.26:
			var angle := vector.angle()
			var radius := minf(_model.get_age_vision_radius() + 40.0, minf(size.x, size.y) * 0.44)
			var alpha := 0.035 + clarity * 0.045
			draw_arc(center, radius, angle - PI * 0.22, angle + PI * 0.22, 36, Color(color.r, color.g, color.b, alpha), 12.0)
		if clarity > 0.32 and is_active:
			var label_visibility := _visibility_at(side_anchor, center)
			_draw_centered_text(_stage_direction_label(direction), side_anchor - vector * 34.0, 18, Color(color.r, color.g, color.b, 0.72 * label_visibility))
			_draw_centered_text(CONTROL_LABELS[direction], side_anchor - vector * 12.0, 12, Color(color.r, color.g, color.b, 0.36 * label_visibility))


func _draw_attacks(true_center: Vector2) -> void:
	var self_center: Vector2 = true_center + _model.ring_drift_offset
	for attack in _model.attacks:
		var direction := String(attack["direction"])
		var vector: Vector2 = _model.direction_vector(direction)
		var position := true_center + _model.get_attack_offset(attack)
		var is_warm := String(attack.get("kind", GameplayModel.ATTACK_PRESSURE)) == GameplayModel.ATTACK_WARM
		var color: Color = WARM_COLOR if is_warm else PRESSURE_COLOR
		var radius := _attack_radius()
		var clarity := _model.get_age_clarity()
		var approach := _model.get_approach_intensity(float(attack["distance"]))
		var local_visibility := maxf(_visibility_at(position, self_center), 0.10 + approach * 0.24)
		if is_warm:
			_draw_warm_attack(position, radius, local_visibility)
		elif clarity < 0.38:
			var visible_position := self_center + vector * minf(float(attack["distance"]), _model.get_age_vision_radius() * 0.88)
			draw_circle(visible_position, radius * lerpf(3.4, 2.2, clarity), Color(color.r, color.g, color.b, 0.28 * local_visibility))
		else:
			_draw_pressure_form(attack, position, self_center, radius, local_visibility)
		_draw_attack_voice(attack, self_center, color, is_warm)


func _draw_warm_attack(position: Vector2, radius: float, visibility: float) -> void:
	draw_circle(position, radius * 1.15, Color(WARM_COLOR.r, WARM_COLOR.g, WARM_COLOR.b, 0.18 * visibility))
	draw_arc(position, radius * 1.55, 0.0, TAU, 48, Color(WARM_COLOR.r, WARM_COLOR.g, WARM_COLOR.b, 0.74 * visibility), 4.0)
	draw_arc(position, radius * 0.86, 0.0, TAU, 36, Color(WARM_INNER_COLOR.r, WARM_INNER_COLOR.g, WARM_INNER_COLOR.b, 0.76 * visibility), 2.0)
	draw_circle(position, radius * 0.48, Color(WARM_COLOR.r, WARM_COLOR.g, WARM_COLOR.b, 0.82 * visibility))


func _draw_pressure_form(attack: Dictionary, position: Vector2, self_center: Vector2, radius: float, visibility: float) -> void:
	var direction := String(attack["direction"])
	var vector: Vector2 = _model.direction_vector(direction)
	var form := String(attack.get("form", _model.get_attack_form(direction)))
	var color := Color(PRESSURE_COLOR.r, PRESSURE_COLOR.g, PRESSURE_COLOR.b, PRESSURE_COLOR.a * visibility)
	var dim := Color(PRESSURE_COLOR.r, PRESSURE_COLOR.g, PRESSURE_COLOR.b, 0.22 * visibility)
	match form:
		GameplayModel.ATTACK_FORM_RIGID_GATE:
			var bar := _oriented_box(position, vector, radius * 0.86, radius * 3.6)
			draw_polygon(bar, PackedColorArray([color, color, color, color]))
			var outline := PackedVector2Array(bar)
			outline.append(bar[0])
			draw_polyline(outline, Color(1.0, 0.62, 0.56, 0.50 * visibility), 2.0)
		GameplayModel.ATTACK_FORM_BURDEN_WEIGHT:
			var body := _oriented_box(position, vector, radius * 1.55, radius * 2.2)
			draw_polygon(body, PackedColorArray([color, color, color, color]))
			draw_circle(position - vector * radius * 0.78, radius * 0.72, Color(PRESSURE_COLOR.r, PRESSURE_COLOR.g, PRESSURE_COLOR.b, 0.34 * visibility))
			draw_line(position - vector * radius * 1.4, self_center, dim, 5.0)
		GameplayModel.ATTACK_FORM_THOUGHT_THREAD:
			var points := PackedVector2Array()
			var tangent := Vector2(-vector.y, vector.x)
			for index in range(9):
				var t := float(index) / 8.0
				var base := position.lerp(self_center, t)
				var wave := sin(t * TAU * 2.2 + Time.get_ticks_msec() / 180.0) * radius * 0.45 * (1.0 - t)
				points.append(base + tangent * wave)
			draw_polyline(points, color, 6.0)
			var progress := clampf(float(attack.get("hold_progress", 0.0)) / GameplayModel.LEFT_HOLD_DURATION, 0.0, 1.0)
			if progress > 0.0:
				draw_polyline(points, Color(1.0, 0.82, 0.76, 0.40 + progress * 0.42), 2.0 + progress * 3.0)
		GameplayModel.ATTACK_FORM_IMPULSE_DART:
			var perp := Vector2(-vector.y, vector.x)
			var tip := position - vector * radius * 1.45
			var tail := position + vector * radius * 1.10
			var dart := PackedVector2Array([tip, tail + perp * radius * 0.58, tail - perp * radius * 0.58])
			draw_polygon(dart, PackedColorArray([color, color, color]))
			draw_line(tail + vector * radius * 1.25, tail, dim, 5.0)
		_:
			draw_circle(position, radius, color)


func _oriented_box(center: Vector2, axis: Vector2, thickness: float, length: float) -> PackedVector2Array:
	var perp := Vector2(-axis.y, axis.x)
	return PackedVector2Array([
		center - perp * length * 0.5 - axis * thickness * 0.5,
		center + perp * length * 0.5 - axis * thickness * 0.5,
		center + perp * length * 0.5 + axis * thickness * 0.5,
		center - perp * length * 0.5 + axis * thickness * 0.5,
	])


func _draw_presence(center: Vector2) -> void:
	var clarity := _model.get_age_clarity()
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 330.0)
	var alpha := lerpf(0.08, 0.22, clarity) + pulse * 0.06
	var cue := _strongest_timing_cue()
	var cue_state := String(cue.get("state", "none"))
	var cue_kind := String(cue.get("kind", ""))
	var cue_intensity := float(cue.get("intensity", 0.0))
	var cue_color := RING_COLOR
	var cue_width := 2.0
	if cue_state == "ready" and cue_kind == GameplayModel.ATTACK_PRESSURE:
		cue_color = PRESSURE_COLOR
		alpha = 0.42 + pulse * 0.34 * cue_intensity
		cue_width = 5.0 + pulse * 3.0
	elif cue_state == "ready" and cue_kind == GameplayModel.ATTACK_WARM:
		cue_color = WARM_COLOR
		alpha = 0.28 + pulse * 0.20 * cue_intensity
		cue_width = 3.0
	elif cue_state == "late":
		cue_color = PRESSURE_COLOR
		alpha = 0.18 + cue_intensity * 0.20
	draw_circle(center, GameplayModel.RING_RADIUS, Color(cue_color.r, cue_color.g, cue_color.b, alpha * 0.10))
	draw_arc(center, GameplayModel.RING_RADIUS, 0.0, TAU, 128, Color(cue_color.r, cue_color.g, cue_color.b, alpha), cue_width)
	if cue_state == "ready" and cue_kind == GameplayModel.ATTACK_PRESSURE:
		draw_circle(center, GameplayModel.RING_RADIUS + 8.0 * pulse, Color(PRESSURE_COLOR.r, PRESSURE_COLOR.g, PRESSURE_COLOR.b, 0.050 + pulse * 0.035))
	if _model.centering_active:
		var spiral_radius := GameplayModel.RING_RADIUS + 26.0 * sin(Time.get_ticks_msec() / 160.0)
		draw_arc(center, spiral_radius, 0.0, TAU * 0.82, 96, Color(0.94, 0.9, 0.72, 0.55), 4.0)


func _strongest_timing_cue() -> Dictionary:
	var best := {"state": "none", "kind": "", "intensity": 0.0}
	for attack in _model.attacks:
		var readiness: Dictionary = _model.get_parry_readiness(float(attack["distance"]))
		var state := String(readiness["state"])
		var intensity := float(readiness["intensity"])
		if state == "ready":
			intensity += 1.0
		if intensity > float(best["intensity"]):
			best = {
				"state": state,
				"kind": String(attack.get("kind", GameplayModel.ATTACK_PRESSURE)),
				"intensity": intensity,
			}
	return best


func _draw_core(center: Vector2) -> void:
	var core_color := CORE_COLOR
	if _model.hit_stun_timer > 0.0 or _model.whiff_lock_timer > 0.0:
		core_color = Color(1.0, 0.43, 0.38)
	elif _model.invulnerable_timer > 0.0:
		core_color = Color(0.96, 0.95, 0.72)

	draw_circle(center, 34.0, Color(core_color.r, core_color.g, core_color.b, 0.24))
	draw_circle(center, 24.0, core_color)
	draw_circle(center, 8.0, Color(0.06, 0.065, 0.065))

	if _feedback_timer > 0.0:
		var alpha := clampf(_feedback_timer / 0.65, 0.0, 1.0)
		_draw_centered_text(_feedback_text, center + Vector2(0.0, -58.0), 28, Color(_feedback_color.r, _feedback_color.g, _feedback_color.b, alpha))
	elif _model.hit_stun_timer > 0.0 or _model.whiff_lock_timer > 0.0:
		_draw_centered_text("无法操作", center + Vector2(0.0, -58.0), 18, Color(1.0, 0.48, 0.42, 0.72))


func _draw_hud(size: Vector2, center: Vector2) -> void:
	if _model.stage_index == 0:
		return

	var margin := 28.0
	_draw_text("Biased", Vector2(margin, 42.0), 26, TEXT_COLOR)
	_draw_text(_model.get_stage_name(), Vector2(margin, 78.0), 22, MUTED_TEXT)
	_draw_progress_bar(Rect2(Vector2(margin, 96.0), Vector2(260.0, 8.0)), _model.get_run_progress(), Color(0.78, 0.72, 0.55))

	_draw_self_meter(Vector2(margin, size.y - 48.0))
	_draw_parameter_panel(Vector2(size.x - 238.0, 42.0))

	if _model.elapsed_time < 10.0:
		_draw_centered_text("↑ ↓ ← → / WASD        Space", center + Vector2(0.0, 248.0), 18, MUTED_TEXT)


func _draw_self_meter(origin: Vector2) -> void:
	_draw_text("自我", origin + Vector2(0.0, -12.0), 16, MUTED_TEXT)
	for index in range(int(GameplayModel.SELF_METER_MAX)):
		var rect := Rect2(origin + Vector2(index * 28.0, 0.0), Vector2(20.0, 10.0))
		var filled: bool = _model.self_meter >= float(index + 1)
		draw_rect(rect, Color(0.82, 0.78, 0.55, 0.9) if filled else Color(0.26, 0.27, 0.25, 0.75), true)


func _draw_parameter_panel(origin: Vector2) -> void:
	var line := 0
	for direction in GameplayModel.DIRECTIONS:
		var y := origin.y + line * 34.0
		var color: Color = DIRECTION_COLORS[direction]
		_draw_text(_stage_direction_label(direction), Vector2(origin.x, y), 15, MUTED_TEXT)
		for level in range(4):
			var rect := Rect2(Vector2(origin.x + 90.0 + level * 24.0, y - 11.0), Vector2(18.0, 9.0))
			var filled := level <= int(_model.parameter_levels[direction])
			draw_rect(rect, Color(color.r, color.g, color.b, 0.78) if filled else Color(0.24, 0.25, 0.25, 0.62), true)
		line += 1


func _draw_ending(size: Vector2, center: Vector2) -> void:
	if _model.game_over:
		var summary: Dictionary = _model.get_direction_summary(_model.failure_direction)
		_draw_centered_text("心跳停止", center + Vector2(0.0, -262.0), 34, Color(1.0, 0.60, 0.48))
		_draw_centered_text("这是你回想起的一生。%s。" % String(summary["negative"]), center + Vector2(0.0, -220.0), 22, Color(0.90, 0.82, 0.58))
	else:
		_draw_centered_text("心跳还在", center + Vector2(0.0, -262.0), 34, TEXT_COLOR)
		_draw_centered_text("这是你回想起的一生。", center + Vector2(0.0, -220.0), 22, Color(0.90, 0.82, 0.58))

	_draw_life_signal(Rect2(center + Vector2(-430.0, -148.0), Vector2(860.0, 190.0)))
	_draw_centered_text(_model.get_dominant_bias_sentence(), center + Vector2(0.0, 86.0), 20, Color(0.90, 0.82, 0.58))
	_draw_direction_summaries(center + Vector2(-354.0, 132.0))
	_draw_centered_text("按 R 再回想一次", center + Vector2(0.0, 276.0), 18, MUTED_TEXT)


func _draw_life_signal(rect: Rect2) -> void:
	draw_rect(rect.grow(18.0), Color(0.02, 0.026, 0.024, 0.22), true)
	var mid_y := rect.position.y + rect.size.y * 0.50
	var track_start := rect.position.x + 34.0
	var track_width := rect.size.x - 68.0

	draw_line(Vector2(track_start, mid_y), Vector2(track_start + track_width, mid_y), Color(0.44, 0.58, 0.50, 0.20), 1.0)

	var points: Array[Vector2] = [Vector2(track_start, mid_y)]
	var signal_events: Array = _model.get_life_signal_events(40)
	for entry in signal_events:
		var time := float(entry["time"])
		var signal_value := float(entry["signal"])
		var x := track_start + track_width * clampf(time / GameplayModel.TOTAL_DURATION, 0.0, 1.0)
		var peak := Vector2(x, mid_y - signal_value * 68.0)
		points.append(Vector2(maxf(track_start, x - 8.0), mid_y))
		points.append(peak)
		points.append(Vector2(minf(track_start + track_width, x + 8.0), mid_y))

	if _model.game_over:
		points.append(Vector2(track_start + track_width, mid_y))

	for index in range(points.size() - 1):
		draw_line(points[index], points[index + 1], Color(0.78, 1.0, 0.82, 0.22), 8.0)
		draw_line(points[index], points[index + 1], Color(0.86, 1.0, 0.82, 0.88), 3.0)


func _signal_color(kind: String, direction: String) -> Color:
	if kind == "warm":
		return WARM_COLOR
	return DIRECTION_COLORS.get(direction, Color(0.92, 0.88, 0.72))


func _draw_direction_summaries(origin: Vector2) -> void:
	var column_width := 236.0
	for index in range(GameplayModel.DIRECTIONS.size()):
		var direction: String = GameplayModel.DIRECTIONS[index]
		var summary: Dictionary = _model.get_direction_summary(direction)
		var color: Color = DIRECTION_COLORS[direction]
		var pos := origin + Vector2(float(index) * column_width, 0.0)
		var hits: int = _model.stats["hits"][direction]
		var parries: int = _model.stats["parries"][direction]
		var phrase := String(summary["positive"]) if parries >= hits else String(summary["negative"])
		_draw_centered_text(phrase, pos, 14, Color(color.r, color.g, color.b, 0.72))


func _draw_objective_attack_timeline(rect: Rect2) -> void:
	draw_rect(rect, Color(0.08, 0.085, 0.08, 0.42), true)
	_draw_text("客观来袭", rect.position + Vector2(12.0, 25.0), 14, MUTED_TEXT)

	var track_start := rect.position.x + 92.0
	var track_width := rect.size.x - 112.0
	var mid_y := rect.position.y + rect.size.y * 0.56
	for stage in range(1, GameplayModel.STAGE_NAMES.size()):
		var x := track_start + track_width * (float(stage) / float(GameplayModel.STAGE_NAMES.size()))
		draw_line(Vector2(x, rect.position.y + 8.0), Vector2(x, rect.position.y + rect.size.y - 8.0), Color(0.38, 0.38, 0.34, 0.24), 1.0)
	draw_line(Vector2(track_start, mid_y), Vector2(track_start + track_width, mid_y), Color(0.52, 0.52, 0.47, 0.32), 1.0)

	for entry in _model.attack_timeline:
		var time := float(entry["time"])
		var direction := String(entry["direction"])
		var kind := String(entry.get("kind", GameplayModel.ATTACK_PRESSURE))
		var x := track_start + track_width * clampf(time / GameplayModel.TOTAL_DURATION, 0.0, 1.0)
		var y := mid_y + _objective_timeline_lane_offset(direction)
		var color: Color = WARM_COLOR if kind == GameplayModel.ATTACK_WARM else PRESSURE_COLOR
		if kind == GameplayModel.ATTACK_WARM:
			draw_arc(Vector2(x, y), 5.5, 0.0, TAU, 24, Color(color.r, color.g, color.b, 0.88), 2.0)
		else:
			draw_line(Vector2(x, y - 7.0), Vector2(x, y + 7.0), Color(color.r, color.g, color.b, 0.82), 2.0)


func _objective_timeline_lane_offset(direction: String) -> float:
	match direction:
		GameplayModel.DIR_UP:
			return -12.0
		GameplayModel.DIR_DOWN:
			return 12.0
		GameplayModel.DIR_LEFT:
			return -4.0
		_:
			return 4.0


func _draw_attack_voice(attack: Dictionary, center: Vector2, color: Color, is_warm: bool) -> void:
	var direction := String(attack["direction"])
	var voice := String(attack["voice"])
	if voice == "":
		return

	var vector: Vector2 = _model.direction_vector(direction)
	var anchor := _voice_anchor(center, direction)
	var approach := _model.get_approach_intensity(float(attack["distance"]))
	var clarity := _model.get_age_clarity()
	var alpha := lerpf(0.38, 0.86, clarity) * _visibility_at(anchor, center)
	if is_warm:
		alpha = maxf(alpha, 0.60)
	if _model.centering_active:
		alpha *= 0.28
	alpha *= lerpf(0.42, 1.0, approach)

	var font_size := int(lerpf(20.0, 22.0, clarity)) + int(approach * 7.0)
	var voice_color := Color(color.r, color.g, color.b, alpha)
	if clarity < 0.34:
		if clarity > 0.18:
			var base := center + vector * (52.0 + approach * 26.0)
			_draw_centered_text("░░░", base, font_size + 3, Color(color.r, color.g, color.b, alpha * 0.55))
		return

	if direction == GameplayModel.DIR_LEFT:
		_draw_text(voice, anchor + Vector2(-120.0, 72.0), font_size, voice_color)
	elif direction == GameplayModel.DIR_RIGHT:
		_draw_text(voice, anchor + Vector2(-8.0, 72.0), font_size, voice_color)
	else:
		_draw_centered_text(voice, anchor, font_size, voice_color)


func _draw_drift_warning(size: Vector2, center: Vector2) -> void:
	var warning := _model.get_drift_warning()
	var direction := String(warning["direction"])
	if direction == "":
		return

	var color: Color = DIRECTION_COLORS[direction]
	var intensity := float(warning["intensity"])
	var vector: Vector2 = _model.direction_vector(direction)
	var anchor := center + vector * (minf(size.x, size.y) * 0.36)
	if direction == GameplayModel.DIR_LEFT or direction == GameplayModel.DIR_RIGHT:
		anchor += Vector2(0.0, -54.0)
	var message: String = DRIFT_WARNING_TEXT[direction]
	var alpha := 0.45 + intensity * 0.45
	_draw_centered_text(message, anchor, 22, Color(color.r, color.g, color.b, alpha))
	draw_line(center, center + _model.ring_drift_offset, Color(color.r, color.g, color.b, 0.25 + intensity * 0.30), 6.0)


func _draw_life_boundary(center: Vector2) -> void:
	var boundary: float = _model.get_game_over_boundary_radius()
	var drift: float = _model.ring_drift_offset.length()
	var warning := _model.get_drift_warning()
	var warning_intensity := float(warning["intensity"])
	var approach: float = clampf(drift / boundary, 0.0, 1.0)
	if approach < 0.45 and warning_intensity <= 0.0:
		return

	var color := Color(0.92, 0.86, 0.62, 0.18 + warning_intensity * 0.42)
	if warning_intensity > 0.0:
		var direction := String(warning["direction"])
		color = DIRECTION_COLORS.get(direction, color)
		color.a = 0.28 + warning_intensity * 0.52
	draw_arc(center, boundary, 0.0, TAU, 160, color, 3.0 + warning_intensity * 3.0)
	draw_arc(center, boundary - 8.0, 0.0, TAU, 160, Color(color.r, color.g, color.b, color.a * 0.32), 1.0)


func _voice_anchor(center: Vector2, direction: String) -> Vector2:
	match direction:
		GameplayModel.DIR_UP:
			return center + Vector2(0.0, -258.0)
		GameplayModel.DIR_DOWN:
			return center + Vector2(0.0, 276.0)
		GameplayModel.DIR_LEFT:
			return center + Vector2(-430.0, -10.0)
		_:
			return center + Vector2(330.0, -10.0)


func _stage_direction_label(direction: String) -> String:
	var clarity := _model.get_age_clarity()
	if clarity < 0.32:
		return "░░░"
	if _model.get_run_progress() > 0.74:
		var symbol := _model.get_direction_symbol(direction)
		return symbol.replace(" / ", " / …")
	return _model.get_direction_symbol(direction)


func _draw_stage_foreground(size: Vector2, center: Vector2) -> void:
	_draw_life_vision(size, center)
	if _model.centering_active:
		_draw_centering_veil(size, center)


func _draw_life_vision(size: Vector2, center: Vector2) -> void:
	var self_center: Vector2 = center + _model.ring_drift_offset
	var darkness := _model.get_age_darkness_alpha()
	var vision_radius := _model.get_age_vision_radius()
	if darkness <= 0.02:
		return

	draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.0, darkness * 0.60), true)
	draw_circle(self_center, vision_radius * 0.95, Color(0.10, 0.12, 0.11, darkness * 0.030))
	draw_circle(self_center, vision_radius * 0.48, Color(CORE_COLOR.r, CORE_COLOR.g, CORE_COLOR.b, darkness * 0.060))
	draw_circle(self_center, 46.0, Color(CORE_COLOR.r, CORE_COLOR.g, CORE_COLOR.b, darkness * 0.11))


func _visibility_at(point: Vector2, self_center: Vector2) -> float:
	var radius := _model.get_age_vision_radius()
	var softness := 120.0
	return 1.0 - smoothstep(radius, radius + softness, point.distance_to(self_center))


func _draw_centering_veil(size: Vector2, center: Vector2) -> void:
	var ring_center: Vector2 = center + _model.ring_drift_offset
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.025, 0.025, 0.22), true)
	draw_circle(center, maxf(size.x, size.y) * 0.74, Color(0.0, 0.0, 0.0, 0.18))
	for index in range(5):
		var radius := GameplayModel.RING_RADIUS + 28.0 + float(index) * 18.0
		var start := Time.get_ticks_msec() / 760.0 + float(index) * 0.38
		draw_arc(ring_center, radius, start, start + TAU * 0.42, 56, Color(0.92, 0.86, 0.62, 0.18), 2.0)
	_draw_centered_text("归中", ring_center + Vector2(0.0, 76.0), 18, Color(0.92, 0.86, 0.62, 0.50))


func _draw_history_chart(rect: Rect2) -> void:
	draw_rect(rect, Color(0.10, 0.105, 0.10, 0.55), true)
	draw_rect(rect, Color(0.42, 0.42, 0.37, 0.38), false, 1.0)
	var row_height := rect.size.y / 4.0
	for direction_index in range(GameplayModel.DIRECTIONS.size()):
		var direction: String = GameplayModel.DIRECTIONS[direction_index]
		var color: Color = DIRECTION_COLORS[direction]
		var y_base := rect.position.y + row_height * (float(direction_index) + 0.72)
		_draw_text(_stage_direction_label(direction), Vector2(rect.position.x + 12.0, y_base - 8.0), 14, MUTED_TEXT)
		var previous := Vector2.ZERO
		var has_previous := false
		for snapshot in _model.history:
			var time := float(snapshot["time"])
			var levels: Dictionary = snapshot["levels"]
			var x := rect.position.x + 118.0 + (rect.size.x - 140.0) * clampf(time / GameplayModel.TOTAL_DURATION, 0.0, 1.0)
			var y := y_base - float(levels[direction]) * 9.0
			var point := Vector2(x, y)
			if has_previous:
				draw_line(previous, point, color, 2.0)
			previous = point
			has_previous = true


func _draw_progress_bar(rect: Rect2, progress: float, color: Color) -> void:
	draw_rect(rect, Color(0.20, 0.21, 0.20, 0.9), true)
	draw_rect(Rect2(rect.position, Vector2(rect.size.x * clampf(progress, 0.0, 1.0), rect.size.y)), color, true)


func _attack_radius() -> float:
	var clarity := _model.get_age_clarity()
	var old_blur := smoothstep(0.68, 1.0, _model.get_run_progress())
	return lerpf(58.0, 22.0, clarity) + old_blur * 5.0


func _shake_offset() -> Vector2:
	if _shake_timer <= 0.0:
		return Vector2.ZERO
	var amount := 8.0 * (_shake_timer / 0.22)
	return Vector2(sin(Time.get_ticks_msec() * 0.047), cos(Time.get_ticks_msec() * 0.039)) * amount


func _play_new_attack_cues() -> void:
	if _suppress_audio:
		return
	var active_ids := {}
	for attack in _model.attacks:
		var attack_id := int(attack["id"])
		active_ids[attack_id] = true
		var distance := float(attack["distance"])
		var intensity := _model.get_approach_intensity(distance)
		var cue_step := int(floor(intensity * 4.0))
		if not _known_attack_ids.has(attack_id):
			_known_attack_ids[attack_id] = true
			_attack_cue_steps[attack_id] = 0
			_play_attack_sound(attack, intensity, true)
		elif cue_step > int(_attack_cue_steps.get(attack_id, 0)):
			_attack_cue_steps[attack_id] = cue_step
			_play_attack_sound(attack, intensity, false)

	for attack_id in _known_attack_ids.keys():
		if not active_ids.has(attack_id):
			_known_attack_ids.erase(attack_id)
			_attack_cue_steps.erase(attack_id)


func _play_attack_sound(attack: Dictionary, intensity: float, is_new_attack: bool) -> void:
	var attack_kind := String(attack.get("kind", GameplayModel.ATTACK_PRESSURE))
	var direction := String(attack["direction"])
	var distance := float(attack["distance"])
	var pitch_scale := _model.get_approach_pitch_scale(distance)
	var clarity := _model.get_age_audio_clarity()
	var volume := lerpf(0.07, 0.27, maxf(intensity, _model.get_approach_intensity(distance)))
	if _model.centering_active:
		volume *= 0.34
		pitch_scale *= 0.82
	if is_new_attack:
		var played_voice := _play_voice_asset(String(attack.get("voice_asset", "")), clarity, 0.70 if attack_kind == GameplayModel.ATTACK_WARM else 0.48)
		if not played_voice:
			_play_whisper_cloud(direction, clarity, volume, attack_kind == GameplayModel.ATTACK_WARM)
	if attack_kind == GameplayModel.ATTACK_WARM:
		_play_tone(620.0 * pitch_scale, 0.24, volume * 0.86, "breath_heartbeat")
		return

	var frequency: float = DIRECTION_TONES[direction]
	if clarity < 0.34:
		_play_tone(frequency * 0.42 * pitch_scale, 0.36, volume * 1.05, "murmur")
		return
	if clarity < 0.68:
		_play_tone(frequency * 0.62 * pitch_scale, 0.22, volume, "muffled")
		return

	match direction:
		GameplayModel.DIR_UP:
			_play_tone(frequency * 2.8 * pitch_scale, 0.12, volume, "monitor_beep")
		GameplayModel.DIR_DOWN:
			_play_tone(frequency * 0.82 * pitch_scale, 0.24, volume, "ventilator")
		GameplayModel.DIR_LEFT:
			_play_tone(frequency * 1.35 * pitch_scale, 0.18, volume, "stutter_tick")
		_:
			_play_tone(frequency * 1.75 * pitch_scale, 0.16, volume, "alarm")


func _play_event_sound(kind: String, direction: String) -> void:
	if _suppress_audio:
		return
	match kind:
		"perfect", "parry", "burden", "warm":
			_play_tone(860.0, 0.18, 0.30, "monitor_single")
		"hit":
			var frequency: float = DIRECTION_TONES.get(direction, 120.0)
			_play_tone(frequency * 0.68, 0.26, 0.26, "arrhythmia")
		"whiff", "locked", "stunned":
			_play_tone(150.0, 0.12, 0.18, "dry_error")
		"rejected":
			_play_tone(880.0, 0.22, 0.22, "alarm")
		"game_over":
			_play_tone(620.0, 1.65, 0.28, "flatline")


func _play_voice_asset(path: String, clarity: float, volume: float) -> bool:
	if path == "" or _sfx_players.is_empty():
		return false
	if not ResourceLoader.exists(path):
		return false
	var stream = load(path)
	if stream == null:
		return false
	var audible := clampf(volume * lerpf(0.14, 0.82, clarity), 0.001, 1.0)
	var player := _sfx_players[_sfx_cursor % _sfx_players.size()]
	_sfx_cursor += 1
	player.stream = stream
	player.pitch_scale = lerpf(0.72, 1.0, clarity)
	player.volume_db = linear_to_db(audible)
	player.play()
	return true


func _play_whisper_cloud(direction: String, clarity: float, volume: float, is_warm: bool) -> void:
	var base: float = DIRECTION_TONES.get(direction, 180.0)
	var whisper_volume := volume * (0.42 if is_warm else 0.58)
	var layer_count := 2 if clarity > 0.62 else 4
	for layer in range(layer_count):
		var detune := 0.56 + float(layer) * 0.17
		var duration := lerpf(0.42, 0.18, clarity) + float(layer) * 0.025
		var frequency := base * detune * (0.86 if is_warm else 1.0)
		_play_tone(frequency, duration, whisper_volume * (1.0 - float(layer) * 0.16), "murmur")


func _play_tone(frequency: float, duration: float, volume: float, shape: String) -> void:
	if _sfx_players.is_empty():
		return

	var sample_rate := 22050
	var frames := maxi(1, int(float(sample_rate) * duration))
	var data := PackedByteArray()
	data.resize(frames * 2)

	for frame in range(frames):
		var t := float(frame) / float(sample_rate)
		var sample := sin(TAU * frequency * t)
		if shape == "sharp":
			sample = signf(sample)
		elif shape == "pulse":
			sample = sin(TAU * frequency * t) * (0.65 + 0.35 * sin(TAU * frequency * 0.25 * t))
		elif shape == "noise":
			sample = sample * 0.55 + randf_range(-0.45, 0.45)
		elif shape == "heartbeat":
			var first := 1.0 if t < duration * 0.30 else 0.0
			sample = sin(TAU * frequency * t) * first
		elif shape == "monitor_single":
			var gate := 1.0 if t < duration * 0.36 else 0.0
			sample = sin(TAU * frequency * t) * gate
		elif shape == "breath_heartbeat":
			var breath := sin(TAU * 2.0 * t) * 0.24
			var beat := (1.0 if t < duration * 0.22 else 0.0) * sin(TAU * frequency * t)
			sample = breath + beat * 0.70
		elif shape == "monitor_beep":
			sample = sin(TAU * frequency * t) if t < duration * 0.42 else 0.0
		elif shape == "ventilator":
			var pump := sin(TAU * frequency * 0.34 * t)
			var valve := 1.0 if fmod(t * 4.0, 1.0) < 0.45 else 0.18
			sample = pump * valve
		elif shape == "stutter_tick":
			var gate := 1.0 if fmod(t * 18.0, 1.0) < 0.18 or fmod(t * 7.0, 1.0) < 0.10 else 0.0
			sample = signf(sin(TAU * frequency * t)) * gate
		elif shape == "alarm":
			var sweep := frequency * (1.0 + 0.18 * sin(TAU * 5.0 * t))
			sample = signf(sin(TAU * sweep * t)) * (0.70 + 0.30 * sin(TAU * 9.0 * t))
		elif shape == "arrhythmia":
			var gate := 1.0 if t < duration * 0.20 or (t > duration * 0.46 and t < duration * 0.58) else 0.0
			sample = (sin(TAU * frequency * t) * 0.55 + randf_range(-0.45, 0.45)) * gate
		elif shape == "dry_error":
			var gate := 1.0 if t < duration * 0.32 else 0.0
			sample = signf(sin(TAU * frequency * t)) * gate
		elif shape == "flatline":
			sample = sin(TAU * frequency * t) * 0.85
		elif shape == "murmur":
			var veil := randf_range(-0.32, 0.32)
			var wobble := 0.54 + 0.46 * sin(TAU * 4.5 * t)
			var low := sin(TAU * frequency * 0.42 * t + sin(TAU * 1.7 * t) * 0.55)
			var throat := sin(TAU * frequency * 0.68 * t + sin(TAU * 2.8 * t) * 0.36)
			sample = (low * 0.48 + throat * 0.32 + veil * 0.20) * wobble
		elif shape == "muffled":
			var veil := randf_range(-0.24, 0.24)
			var wobble := 0.58 + 0.42 * sin(TAU * 3.2 * t)
			var throat := sin(TAU * frequency * 0.48 * t + sin(TAU * 1.6 * t) * 0.35)
			sample = (sin(TAU * frequency * t) * 0.30 + throat * 0.50 + veil * 0.20) * wobble

		var attack_env := minf(1.0, float(frame) / (float(sample_rate) * 0.015))
		var release_env := minf(1.0, float(frames - frame) / (float(sample_rate) * 0.045))
		var envelope := minf(attack_env, release_env)
		var value := int(clampf(sample * volume * envelope, -1.0, 1.0) * 32767.0)
		data.encode_s16(frame * 2, value)

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.data = data

	var player := _sfx_players[_sfx_cursor % _sfx_players.size()]
	_sfx_cursor += 1
	player.stream = stream
	player.pitch_scale = 1.0
	player.volume_db = 0.0
	player.play()


func _draw_text(text: String, position: Vector2, font_size: int, color: Color) -> void:
	draw_string(_font, position, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, color)


func _draw_centered_text(text: String, position: Vector2, font_size: int, color: Color) -> void:
	var size := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size)
	draw_string(_font, position - Vector2(size.x * 0.5, 0.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, color)
