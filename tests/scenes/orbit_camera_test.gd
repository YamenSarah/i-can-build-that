extends GdUnitTestSuite
## The camera gets to the next wall whatever the player or the device does.

var game: WindowWallGame


func before_test() -> void:
	game = auto_free(load("res://scenes/window_wall.tscn").instantiate())
	add_child(game)
	await await_idle_frame()


func _on_screen(box: AABB) -> Vector2:
	return game.camera.unproject_position(game.wall.global_transform * box.get_center())


func _settle(seconds := 2.0) -> void:
	Engine.time_scale = 6.0
	await get_tree().create_timer(seconds).timeout
	Engine.time_scale = 1.0


func _screen() -> Rect2:
	return get_viewport().get_visible_rect()


func test_looking_around_does_not_strand_the_camera_between_walls() -> void:
	LevelSteps.reach_crew(game.level)
	await get_tree().create_timer(0.3).timeout
	game.camera.orbit(Vector2(20, 0))
	game.camera.zoom(1.05)
	await _settle()
	assert_float(game.camera.focus.x).is_greater(NeighborhoodView.FIRST_AT.x)
	assert_bool(_screen().has_point(_on_screen(game.wall.part_boxes()[&"beam"]))).is_true()


func test_an_interrupted_move_still_ends_facing_the_wall() -> void:
	LevelSteps.reach_side(game.level)
	await await_idle_frame()
	game.camera.yaw = OrbitCamera.YAW_LIMIT + 0.5
	game.camera.zoom(1.0)
	await _settle()
	assert_float(absf(game.camera.yaw)).is_less_equal(OrbitCamera.YAW_LIMIT + 0.001)


func test_the_camera_arrives_even_when_frames_are_slow() -> void:
	var camera := game.camera
	camera.go_to(Vector3(3, 1, 0), 0.0, 0.5, 4.0)
	# One very long frame, as on a busy phone.
	camera._travel.custom_step(5.0)
	camera._swing.custom_step(5.0)
	var arrived := camera.global_transform
	camera._place()
	assert_vector(arrived.origin).is_equal_approx(camera.global_position, Vector3.ONE * 0.001)


func test_rewinding_a_nail_looks_back_at_its_stud() -> void:
	game.hud.skip_pressed.emit()
	var level := game.level
	level.nail_or_test()
	level.nail_or_test()
	LevelSteps.nail_studs(level, 1)
	await _settle()
	var second := game.camera.focus.x
	level.rewind()
	await _settle()
	assert_int(level.nails.current).is_equal(0)
	assert_float(game.camera.focus.x).is_less(second - 0.1)
