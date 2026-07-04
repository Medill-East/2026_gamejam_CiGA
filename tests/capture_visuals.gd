extends SceneTree
# Visual evidence + objective-pixel harness. Run WINDOWED (not --headless) so
# _draw() actually renders. It drives Main into key states, saves labelled PNGs
# for human review, and auto-asserts the objective visual P0s that pixels can
# prove: childhood near-darkness, pressure bodies red, warm bodies pink.
# Voice/label placement and the eyelid-vs-darkness shape stay human-judged.

const MainScene := preload("res://scenes/Main.tscn")
const GameplayModel := preload("res://scripts/gameplay_model.gd")

const DARK_THRESHOLD := 0.12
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
		6: _state_adolescent_vision()
		7: _grab_local_vision("04_adolescent_local_vision")
		8: _state_adult_vision()
		9: _grab_local_vision("05_adult_local_vision")
		10: _state_old_vision()
		11: _grab_local_vision("06_old_age_local_vision")
		12: _state_game_over_boundary()
		13: _grab_boundary("07_game_over_boundary")
		14: _state_ending_signal()
		15: _grab_plain("08_life_signal_ending_dense")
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
	var img: Image = get_root().get_texture().get_image()
	img.save_png(_out_dir + name + ".png")
	return img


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
