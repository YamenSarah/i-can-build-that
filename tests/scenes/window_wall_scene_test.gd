extends GdUnitTestSuite
## The real scene, driven by simulated mouse and touch input.

const STUD := WindowWallLevel.Tool.STUD
const PULL := WindowWallLevel.Tool.PULL

var game: WindowWallGame


func before_test() -> void:
	game = auto_free(load("res://scenes/window_wall.tscn").instantiate())
	add_child(game)
	await await_idle_frame()


func _send(event: InputEvent) -> void:
	get_viewport().push_input(event, true)


func _click(at: Vector2) -> void:
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = at
		event.global_position = at
		_send(event)


func _on_screen(box: AABB) -> Vector2:
	return game.camera.unproject_position(box.get_center())


func test_tapping_an_outline_builds_there() -> void:
	_click(_on_screen(game.wall.spot_boxes[&"stud_16"]))
	assert_bool(game.level.parts.has(&"stud_16")).is_true()


func test_a_near_miss_still_counts() -> void:
	_click(_on_screen(game.wall.spot_boxes[&"stud_16"]) + Vector2(-18, 0))
	assert_bool(game.level.parts.has(&"stud_16")).is_true()


func test_tapping_the_sky_does_nothing() -> void:
	_click(Vector2(1100, 330))
	assert_bool(game.level.can_rewind()).is_false()


func test_dragging_turns_the_camera_and_builds_nothing() -> void:
	var start := _on_screen(game.wall.spot_boxes[&"stud_16"])
	var yaw := game.camera.yaw
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = start
	_send(press)
	for step in 5:
		var move := InputEventMouseMotion.new()
		move.relative = Vector2(20, 0)
		move.position = start + Vector2(20 * (step + 1), 0)
		move.button_mask = MOUSE_BUTTON_MASK_LEFT
		_send(move)
	var release := press.duplicate() as InputEventMouseButton
	release.pressed = false
	release.position = start + Vector2(100, 0)
	_send(release)
	assert_float(game.camera.yaw).is_less(yaw)
	assert_bool(game.level.can_rewind()).is_false()


func test_pinching_out_zooms_in() -> void:
	var before := game.camera.distance
	for finger in 2:
		var touch := InputEventScreenTouch.new()
		touch.index = finger
		touch.pressed = true
		touch.position = Vector2(560 + finger * 100, 330)
		_send(touch)
	var drag := InputEventScreenDrag.new()
	drag.index = 1
	drag.position = Vector2(800, 330)
	_send(drag)
	assert_float(game.camera.distance).is_less(before)


func test_pull_tool_removes_the_tapped_piece() -> void:
	game.choose_tool(PULL)
	_click(_on_screen(game.wall.part_boxes()[&"cripple_48"]))
	assert_bool(game.level.parts.has(&"cripple_48")).is_false()


func test_beams_stay_hidden_until_the_first_failure() -> void:
	var big := game.hud.tool_buttons[WindowWallLevel.Tool.BIG_BEAM]
	assert_bool(big.visible).is_false()
	game.level.set_roof()
	assert_bool(big.visible).is_true()


func test_the_roof_lands_before_the_wall_sags() -> void:
	game.level.set_roof()
	game.wall._process(0.016)
	assert_bool(game.wall.is_settled()).is_false()
	assert_float(game.wall.drop_of(&"top_plate", 48.0)).is_less(0.5)


func test_buttons_are_big_enough_for_a_finger() -> void:
	game.level.set_roof()
	await await_idle_frame()
	var buttons: Array[Button] = [
		game.hud.rewind_button,
		game.hud.weight_button,
		game.hud.notebook_button,
	]
	buttons.append_array(game.hud.tool_buttons.values())
	for button in buttons:
		assert_float(button.size.y).is_greater_equal(60.0)


func test_lumber_is_drawn_at_its_exact_size() -> void:
	var stud := LumberMesh.box_of(WindowWallPlan.vertical(&"stud_16"))
	assert_vector(stud.size / LumberMesh.INCH).is_equal_approx(
		Vector3(1.5, 92.625, 3.5), Vector3.ONE * 0.01
	)


func test_buttons_stay_finger_sized_on_phones(
	width: float,
	height: float,
	density: float,
	test_parameters := [
		[1170.0, 2100.0, 3.0],
		[2532.0, 1170.0, 3.0],
		[750.0, 1100.0, 2.0],
		[1280.0, 720.0, 1.0],
	]
) -> void:
	var points := 68.0 * Hud.scale_for(Vector2(width, height), density) / density
	assert_float(points).is_greater_equal(44.0)


func test_nothing_overlaps_on_small_screens(
	width: int,
	height: int,
	test_parameters := [[390, 664], [360, 560], [667, 331], [740, 320], [844, 300], [720, 600]]
) -> void:
	var window := get_window()
	var old_size := window.size
	for id in WindowWallPlan.PLAN_STUDS:
		game.level.place(STUD, id)
	game.level.set_roof()
	game.level.rewind()
	game.level.place(WindowWallLevel.Tool.BIG_BEAM, &"beam")
	game.level.place(STUD, &"jack_left")
	game.level.place(STUD, &"jack_right")
	game.level.set_roof()
	window.size = Vector2i(width, height)
	for frame in 4:
		await await_idle_frame()

	var screen := get_viewport().get_visible_rect()
	var hud := game.hud
	hud.roof_button.visible = true
	hud.notebook_button.button_pressed = true
	for frame in 4:
		await await_idle_frame()
	assert_bool(screen.encloses(hud.notebook.get_global_rect())).is_true()

	var controls: Array[Control] = [
		hud.message,
		hud.goals,
		hud.weight_button,
		hud.notebook_button,
		hud.rewind_button,
		hud.roof_button,
	]
	controls.append_array(hud.tool_buttons.values())
	for index in controls.size():
		var one := controls[index].get_global_rect()
		assert_bool(screen.encloses(one)).is_true()
		for other in controls.slice(index + 1):
			(
				assert_bool(one.intersects(other.get_global_rect()))
				. override_failure_message("%s overlaps %s" % [controls[index], other])
				. is_false()
			)
	window.size = old_size
	await await_idle_frame()
