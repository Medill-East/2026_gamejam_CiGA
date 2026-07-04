extends SceneTree
# Visual evidence + objective-pixel harness. Run WINDOWED (not --headless) so
# _draw() actually renders. It drives Main into key states, saves labelled PNGs
# for human review, and auto-asserts the objective visual P0s that pixels can
# prove: childhood near-darkness, pressure bodies red, warm bodies pink.
# Voice/label placement and the eyelid-vs-darkness shape stay human-judged.

const MainScene := preload("res://scenes/Main.tscn")
const GameplayModel := preload("res://scripts/gameplay_model.gd")

const DARK_THRESHOLD := 0.12
const AXIS_CONTRAST_THRESHOLD := 0.030
# Spawn the sampled attack outside the parry-ring band so the ring's translucent
# fill does not contaminate the color reading (RING_RADIUS 120 + 70).
const ATTACK_DIST := 190.0

var _out_dir := ""
var _main
var _frame := 0
var _step := 0
var _failures := 0

func _initialize() -> void:
	# Written into the repo so goal and the human reviewer both find the PNGs.
	_out_dir = ProjectSettings.globalize_path("res://builds/visual_evidence/")
	DirAccess.make_dir_recursive_absolute(_out_dir)
	_main = MainScene.instantiate()
	get_root().add_child(_main)
	_main._suppress_audio = true
	_main.set_process(false)          # we drive the model; stop Main from re-ticking


func _process(_delta: float) -> bool:
	_frame += 1
	if _frame < 6:
		return false                  # let _ready settle and first frames render
	match _step:
		0: _state_childhood()
		1: _grab_dark("01_childhood_darkness")
		2: _state_pressure()
		3: _grab_color("02_youth_pressure_color", 8.0, "pressure")
		4: _state_warm()
		5: _grab_color("03_warm_voice_color", 0.0, "warm")
		6: _state_no_axis_empty()
		7: _grab_no_axis("04_no_axis_empty")
		8: _state_pressure_ready()
		9: _grab_ready_cue("05_pressure_ready_cue")
		10: _state_adolescent_vision()
		11: _grab_local_vision("06_adolescent_local_vision")
		12: _state_adult_vision()
		13: _grab_local_vision("07_adult_local_vision")
		14: _state_old_vision()
		15: _grab_local_vision("08_old_age_local_vision")
		16: _state_game_over_boundary()
		17: _grab_boundary("09_game_over_boundary")
		18: _state_ending_signal()
		19: _grab_plain("10_life_signal_ending_dense")
		_:
			_finish()
			return true
	_step += 1
	return false


func _state_childhood() -> void:
	var m = _main._model
	m.reset()
	m.set_stage_index(0)
	m.elapsed_time = 5.0
	m.spawn_attack(GameplayModel.DIR_UP, GameplayModel.RING_RADIUS + 60.0)
	_main.queue_redraw()


func _state_pressure() -> void:
	var m = _main._model
	m.reset()
	m.elapsed_time = 130.0
	m.set_stage_index(2)
	m.spawn_attack(GameplayModel.DIR_RIGHT, ATTACK_DIST)
	_main.queue_redraw()


func _state_warm() -> void:
	var m = _main._model
	m.reset()
	m.elapsed_time = 130.0
	m.set_stage_index(2)
	m.spawn_attack(GameplayModel.DIR_RIGHT, ATTACK_DIST, GameplayModel.ATTACK_WARM)
	_main.queue_redraw()


func _state_no_axis_empty() -> void:
	var m = _main._model
	m.reset()
	m.elapsed_time = 130.0
	m.set_stage_index(2)
	_main.queue_redraw()


func _state_pressure_ready() -> void:
	var m = _main._model
	m.reset()
	m.elapsed_time = 130.0
	m.set_stage_index(2)
	m.spawn_attack(GameplayModel.DIR_RIGHT, GameplayModel.RING_RADIUS)
	_main.queue_redraw()


func _state_adolescent_vision() -> void:
	var m = _main._model
	m.reset()
	m.elapsed_time = 70.0
	m.set_stage_index(1)
	m.spawn_attack(GameplayModel.DIR_LEFT, ATTACK_DIST)
	_main.queue_redraw()


func _state_adult_vision() -> void:
	var m = _main._model
	m.reset()
	m.elapsed_time = 132.0
	m.set_stage_index(2)
	m.spawn_attack(GameplayModel.DIR_DOWN, ATTACK_DIST)
	_main.queue_redraw()


func _state_old_vision() -> void:
	var m = _main._model
	m.reset()
	m.elapsed_time = 220.0
	m.set_stage_index(3)
	m.spawn_attack(GameplayModel.DIR_UP, ATTACK_DIST)
	_main.queue_redraw()


func _state_game_over_boundary() -> void:
	var m = _main._model
	m.reset()
	m.elapsed_time = 150.0
	m.set_stage_index(2)
	m.ring_drift_offset = Vector2.RIGHT * (GameplayModel.GAME_OVER_DRIFT - 8.0)
	m.spawn_attack(GameplayModel.DIR_RIGHT, GameplayModel.RING_RADIUS)
	_main.queue_redraw()


func _state_ending_signal() -> void:
	var m = _main._model
	m.reset()
	m.completed = true
	m.stage_index = 3
	m.elapsed_time = GameplayModel.TOTAL_DURATION
	m.event_timeline.clear()
	for index in range(48):
		var direction: String = GameplayModel.DIRECTIONS[index % GameplayModel.DIRECTIONS.size()]
		var kind := "hit" if index % 3 == 0 else ("warm" if index % 9 == 4 else "perfect")
		var signal_value := -0.85 if kind == "hit" else (0.65 if kind == "warm" else 1.0)
		m.event_timeline.append({
			"time": float(index) * (GameplayModel.TOTAL_DURATION / 50.0),
			"stage": index % 4,
			"kind": kind,
			"direction": "" if kind == "warm" else direction,
			"signal": signal_value,
			"drift": GameplayModel.DIRECTION_VECTORS[direction] * 30.0,
		})
		if kind == "hit":
			m.stats["hits"][direction] += 1
	_main.queue_redraw()


func _grab_dark(name: String) -> void:
	var img := _capture(name)
	var lum := _avg_luminance(img)
	if lum < DARK_THRESHOLD:
		print("VISUAL_CHECK ", name, " avg_luminance=%.4f PASS(near-black)" % lum)
	else:
		print("VISUAL_CHECK ", name, " avg_luminance=%.4f FAIL(not dark enough)" % lum)
		_failures += 1
	_assert_single_pressure_glow(img, name)


func _grab_color(name: String, offset: float, kind: String) -> void:
	var img := _capture(name)
	# The Right attack renders at center + RIGHT * ATTACK_DIST. Sample just off
	# the dark accent dot (pressure) or at the orb center (warm).
	var center := Vector2(img.get_width(), img.get_height()) * 0.5
	var pos := center + Vector2.RIGHT * (ATTACK_DIST + offset)
	var c := img.get_pixel(int(pos.x), int(pos.y))
	var rgb := "r=%.3f g=%.3f b=%.3f" % [c.r, c.g, c.b]
	var ok := false
	if kind == "pressure":
		ok = c.r > 0.55 and c.g < 0.32 and c.b < 0.32          # red, not orange
	else:
		ok = c.r > 0.50 and c.b > 0.45 and c.b > c.g * 1.05     # pink, not gold/red
	if ok:
		print("VISUAL_CHECK ", name, " ", rgb, " PASS(", kind, ")")
	else:
		print("VISUAL_CHECK ", name, " ", rgb, " FAIL(not ", kind, " yet)")
		_failures += 1


func _grab_local_vision(name: String) -> void:
	var img := _capture(name)
	var center := Vector2(img.get_width(), img.get_height()) * 0.5
	var center_lum := _avg_region_luminance(img, center, 42)
	var corner_lum := _avg_region_luminance(img, Vector2(24.0, 24.0), 24)
	if center_lum > corner_lum + 0.012:
		print("VISUAL_CHECK ", name, " center_lum=%.4f corner_lum=%.4f PASS(local vision)" % [center_lum, corner_lum])
	else:
		print("VISUAL_CHECK ", name, " center_lum=%.4f corner_lum=%.4f FAIL(global-looking vision)" % [center_lum, corner_lum])
		_failures += 1


func _grab_no_axis(name: String) -> void:
	var img := _capture(name)
	_assert_no_axis_lines(img, name)


func _grab_ready_cue(name: String) -> void:
	var img := _capture(name)
	var center := Vector2(img.get_width(), img.get_height()) * 0.5
	var cue_pos := center + Vector2.UP * GameplayModel.RING_RADIUS
	var c := img.get_pixel(int(cue_pos.x), int(cue_pos.y))
	var ok := c.r > 0.42 and c.r > c.g * 1.25 and c.r > c.b * 1.25
	var rgb := "r=%.3f g=%.3f b=%.3f" % [c.r, c.g, c.b]
	if ok:
		print("VISUAL_CHECK ", name, " ", rgb, " PASS(pressure ready cue)")
	else:
		print("VISUAL_CHECK ", name, " ", rgb, " FAIL(no red heart-ring ready cue)")
		_failures += 1


func _grab_plain(name: String) -> void:
	_capture(name)
	var event_count: int = _main._model.event_timeline.size()
	if event_count > 0:
		print("VISUAL_CHECK ", name, " saved for human review events=", event_count)
	else:
		print("VISUAL_CHECK ", name, " FAIL(no signal events)")
		_failures += 1


func _grab_boundary(name: String) -> void:
	_capture(name)
	var drift: float = _main._model.ring_drift_offset.length()
	var boundary: float = _main._model.get_game_over_boundary_radius()
	if drift < boundary and drift > boundary * 0.90:
		print("VISUAL_CHECK ", name, " drift=%.2f boundary=%.2f PASS(near boundary)" % [drift, boundary])
	else:
		print("VISUAL_CHECK ", name, " drift=%.2f boundary=%.2f FAIL(not near boundary)" % [drift, boundary])
		_failures += 1


func _capture(name: String) -> Image:
	var texture := get_root().get_texture()
	if texture == null:
		print("VISUAL_CHECK ", name, " FAIL(no viewport texture; run this harness windowed, not --headless)")
		_failures += 1
		return Image.create(8, 8, false, Image.FORMAT_RGBA8)
	var img: Image = texture.get_image()
	if img == null or img.get_width() <= 0 or img.get_height() <= 0:
		print("VISUAL_CHECK ", name, " FAIL(empty viewport image; screenshot gate must not fake-pass)")
		_failures += 1
		return Image.create(8, 8, false, Image.FORMAT_RGBA8)
	img.save_png(_out_dir + name + ".png")
	return img


func _assert_single_pressure_glow(img: Image, name: String) -> void:
	var components := _count_pressure_components(img)
	if components <= 1:
		print("VISUAL_CHECK ", name, " pressure_components=", components, " PASS(single glow)")
	else:
		print("VISUAL_CHECK ", name, " pressure_components=", components, " FAIL(stacked light balls)")
		_failures += 1


func _assert_no_axis_lines(img: Image, name: String) -> void:
	var center := Vector2(img.get_width(), img.get_height()) * 0.5
	var right := _avg_line_luminance(img, center + Vector2(52.0, 0.0), center + Vector2(104.0, 0.0), 10)
	var right_off := _avg_line_luminance(img, center + Vector2(52.0, 17.0), center + Vector2(104.0, 17.0), 10)
	var left := _avg_line_luminance(img, center + Vector2(-52.0, 0.0), center + Vector2(-104.0, 0.0), 10)
	var left_off := _avg_line_luminance(img, center + Vector2(-52.0, 17.0), center + Vector2(-104.0, 17.0), 10)
	var down := _avg_line_luminance(img, center + Vector2(0.0, 52.0), center + Vector2(0.0, 104.0), 10)
	var down_off := _avg_line_luminance(img, center + Vector2(17.0, 52.0), center + Vector2(17.0, 104.0), 10)
	var up := _avg_line_luminance(img, center + Vector2(0.0, -52.0), center + Vector2(0.0, -104.0), 10)
	var up_off := _avg_line_luminance(img, center + Vector2(17.0, -52.0), center + Vector2(17.0, -104.0), 10)
	var contrast := maxf(maxf(absf(right - right_off), absf(left - left_off)), maxf(absf(down - down_off), absf(up - up_off)))
	if contrast < AXIS_CONTRAST_THRESHOLD:
		print("VISUAL_CHECK ", name, " axis_contrast=%.4f PASS(no cross axes)" % contrast)
	else:
		print("VISUAL_CHECK ", name, " axis_contrast=%.4f FAIL(cross axes still visible)" % contrast)
		_failures += 1


func _count_pressure_components(img: Image) -> int:
	var w := img.get_width()
	var h := img.get_height()
	var visited := {}
	var components := 0
	for y in range(0, h, 10):
		for x in range(0, w, 10):
			var key := "%d:%d" % [x, y]
			if visited.has(key) or not _is_pressure_pixel(img.get_pixel(x, y)):
				continue
			components += 1
			var stack: Array[Vector2i] = [Vector2i(x, y)]
			visited[key] = true
			while not stack.is_empty():
				var current: Vector2i = stack.pop_back()
				for neighbor in [Vector2i(current.x + 10, current.y), Vector2i(current.x - 10, current.y), Vector2i(current.x, current.y + 10), Vector2i(current.x, current.y - 10)]:
					if neighbor.x < 0 or neighbor.x >= w or neighbor.y < 0 or neighbor.y >= h:
						continue
					var neighbor_key := "%d:%d" % [neighbor.x, neighbor.y]
					if visited.has(neighbor_key) or not _is_pressure_pixel(img.get_pixel(neighbor.x, neighbor.y)):
						continue
					visited[neighbor_key] = true
					stack.append(neighbor)
	return components


func _is_pressure_pixel(c: Color) -> bool:
	return c.r > 0.20 and c.r > c.g * 1.45 and c.r > c.b * 1.45


func _avg_line_luminance(img: Image, start: Vector2, end: Vector2, samples: int) -> float:
	var total := 0.0
	for index in range(samples):
		var t := float(index) / float(maxi(1, samples - 1))
		var p := start.lerp(end, t)
		var c := img.get_pixel(clampi(int(p.x), 0, img.get_width() - 1), clampi(int(p.y), 0, img.get_height() - 1))
		total += c.r * 0.299 + c.g * 0.587 + c.b * 0.114
	return total / float(samples)


func _avg_luminance(img: Image) -> float:
	var w := img.get_width()
	var h := img.get_height()
	var step_x: int = maxi(1, w / 40)
	var step_y: int = maxi(1, h / 40)
	var total := 0.0
	var n := 0
	for yi in range(0, h, step_y):
		for xi in range(0, w, step_x):
			var c := img.get_pixel(xi, yi)
			total += c.r * 0.299 + c.g * 0.587 + c.b * 0.114
			n += 1
	return total / maxi(1, n)


func _avg_region_luminance(img: Image, center: Vector2, radius: int) -> float:
	var total := 0.0
	var n := 0
	for yi in range(maxi(0, int(center.y) - radius), mini(img.get_height(), int(center.y) + radius + 1), 6):
		for xi in range(maxi(0, int(center.x) - radius), mini(img.get_width(), int(center.x) + radius + 1), 6):
			var c := img.get_pixel(xi, yi)
			total += c.r * 0.299 + c.g * 0.587 + c.b * 0.114
			n += 1
	return total / maxi(1, n)


func _finish() -> void:
	if _failures == 0:
		print("All visual auto-checks passed. Evidence PNGs in ", _out_dir)
	else:
		print("Visual auto-checks FAILED count=", _failures)
	quit(_failures)
