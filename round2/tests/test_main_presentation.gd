extends SceneTree

var failures: Array[String] = []


func _init() -> void:
	var scene = load("res://scenes/Main.tscn").instantiate()
	scene.enable_audio = false
	root.add_child(scene)
	scene.model.reset()
	scene.camera_angle = scene.model.heading_angle
	if not _has_property(scene, "camera_pos"):
		_fail_and_quit(scene, "main scene should expose camera_pos so camera position can lag behind the car")
		return
	if not scene.has_method("_update_camera"):
		_fail_and_quit(scene, "main scene should expose _update_camera(delta) for presentation tests")
		return
	if not scene.has_method("_focus_vignette_alpha"):
		_fail_and_quit(scene, "main scene should expose _focus_vignette_alpha(focus) so camera narrowing is testable")
		return
	if not scene.has_method("_speed_pressure_alpha"):
		_fail_and_quit(scene, "main scene should expose _speed_pressure_alpha(progress, speed_ratio) so final pressure is testable")
		return
	scene.camera_pos = scene.model.car_pos
	for i in range(36):
		scene.model.tick(1.0 / 60.0, 1.0)
		scene._update_camera(1.0 / 60.0)
	var camera_lag = absf(scene.model.car_pos.x - scene.camera_pos.x)
	var screen = scene._world_to_screen(scene.model.car_pos, Vector2(1280.0, 720.0), scene._world_zoom(scene.model.get_camera_focus()))
	_assert_true(camera_lag > 12.0, "camera x should lag behind the turning car, not stay pinned to it (lag %.2f)" % camera_lag)
	_assert_true(absf(screen.x - 640.0) > 8.0, "turning car should drift within the screen before the chase camera catches up (screen x %.2f)" % screen.x)
	_assert_true(scene._focus_vignette_alpha(0.9) > scene._focus_vignette_alpha(0.1) + 0.2, "late camera focus should visibly narrow the view")
	_assert_true(scene._speed_pressure_alpha(0.9, 0.95) > scene._speed_pressure_alpha(0.1, 0.35) + 0.18, "late race should add stronger speed pressure than origin")
	root.remove_child(scene)
	scene.free()
	if failures.is_empty():
		print("All round2 presentation tests passed.")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)


func _assert_true(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func _has_property(object: Object, property_name: String) -> bool:
	for property in object.get_property_list():
		if String(property.name) == property_name:
			return true
	return false


func _fail_and_quit(scene: Node, message: String) -> void:
	failures.append(message)
	root.remove_child(scene)
	scene.free()
	for failure in failures:
		push_error(failure)
	quit(1)
