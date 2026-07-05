extends SceneTree

const OUT_DIR := "/Users/haodong/Documents/GitHub/2026_gamejam_CiGA/round2/builds/visual_evidence"
const CAPTURES := [
	{"name": "01_start.png", "progress": 0.0, "ending": false},
	{"name": "02_turning_car.png", "progress": 0.18, "ending": false, "heading": 0.34, "steer": 0.42},
	{"name": "03_growth_roads.png", "progress": 0.36, "ending": false},
	{"name": "04_final_race.png", "progress": 0.86, "ending": false},
	{"name": "05_ending_text.png", "progress": 1.0, "ending": true},
]

var scene: Node
var index := 0
var frame := 0


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	root.size = Vector2i(1280, 720)
	scene = load("res://scenes/Main.tscn").instantiate()
	scene.enable_audio = false
	root.add_child(scene)


func _process(_delta: float) -> bool:
	frame += 1
	if frame == 2:
		_stage_capture()
	if frame == 5:
		_save_capture()
		index += 1
		frame = 0
		if index >= CAPTURES.size():
			print("Round2 smoke captures written.")
			root.remove_child(scene)
			scene.free()
			quit(0)
	return false


func _stage_capture() -> void:
	var capture = CAPTURES[index]
	scene.model.reset()
	var lateral = float(capture.lateral) if capture.has("lateral") else 0.0
	scene.model.place_on_primary_path(float(capture.progress), lateral)
	scene.model.finished = bool(capture.ending)
	scene.model.ending_time = 4.0 if bool(capture.ending) else 0.0
	scene.camera_angle = scene.model.heading_angle
	scene.camera_pos = scene.model.car_pos
	_seed_shadow_samples()
	if capture.has("heading"):
		scene.model.heading_angle += float(capture.heading)
	if capture.has("steer"):
		scene.model.steer_angle = float(capture.steer)
	if scene.has_method("_update_camera"):
		for i in range(18):
			scene._update_camera(1.0 / 60.0)
	scene.queue_redraw()


func _save_capture() -> void:
	var texture = root.get_texture()
	if texture == null:
		push_error("Viewport texture unavailable; run this smoke capture without --headless.")
		quit(1)
		return
	var image = texture.get_image()
	var path = "%s/%s" % [OUT_DIR, CAPTURES[index].name]
	var err = image.save_png(path)
	if err != OK:
		push_error("Failed to save %s" % path)


func _seed_shadow_samples() -> void:
	scene.model.ghost_samples.clear()
	var d := 0.0
	while d <= scene.model.distance:
		var pos = scene.model.get_primary_point_at_distance(d)
		scene.model.ghost_samples.append({
			"distance": d,
			"car_pos": pos + Vector2(sin(d / 520.0) * 65.0, 0.0),
			"heading_angle": sin(d / 900.0) * 0.18,
		})
		d += scene.model.GHOST_SAMPLE_SPACING
	scene.model.next_ghost_distance = scene.model.distance + scene.model.GHOST_SAMPLE_SPACING
