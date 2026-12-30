extends GdUnitTestSuite
## The real scene, driven by simulated mouse and touch input.

const STUD := WallSite.Tool.STUD
const PULL := WallSite.Tool.PULL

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
	return game.camera.unproject_position(game.wall.global_transform * box.get_center())


func test_tapping_an_outline_builds_there() -> void:
	_click(_on_screen(game.wall.spot_boxes[&"stud_left"]))
	assert_bool(game.level.site().parts.has(&"stud_left")).is_true()


func test_a_near_miss_still_counts() -> void:
	_click(_on_screen(game.wall.spot_boxes[&"stud_left"]) + Vector2(-18, 0))
	assert_bool(game.level.site().parts.has(&"stud_left")).is_true()


func test_tapping_the_sky_does_nothing() -> void:
	_click(Vector2(1100, 330))
	assert_bool(game.level.can_rewind()).is_false()


func test_dragging_turns_the_camera_and_builds_nothing() -> void:
	var start := _on_screen(game.wall.spot_boxes[&"stud_left"])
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
	_click(_on_screen(game.wall.part_boxes()[&"cripple_2"]))
	assert_bool(game.level.site().parts.has(&"cripple_2")).is_false()


func test_beams_stay_hidden_until_the_first_failure() -> void:
	var big := game.hud.tool_buttons[WallSite.Tool.BIG_BEAM]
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
	var stud := LumberMesh.box_of(WallPlan.front(), WallPlan.front().vertical(&"stud_left"))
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
	window.size = Vector2i(width, height)
	LevelSteps.reach_explore(game.level)
	game.hud.notebook_button.button_pressed = true
	await _check_layout("front wall, roof on")
	assert_bool(_screen().encloses(game.hud.notebook.get_global_rect())).is_true()
	game.hud.notebook_button.button_pressed = false

	game.level.pull(&"cripple_2")
	game.level.pull(&"beam")
	game.level.rewind()
	await _check_layout("ready to nail")
	game.level.move_on()
	await _check_layout("before the gust")
	game.level.nail_or_test()
	game.level.nail_or_test()
	await _check_layout("nailing by hand")
	LevelSteps.nail_studs(game.level, 2)
	await _check_layout("nailing with the gun")
	game.level.nails.current = 0
	LevelSteps.nail_studs(game.level, 6)
	await _check_layout("last stud")
	game.level.nail_or_test()
	game.level.move_on()
	await _check_layout("side wall")
	game.level.pull(&"beam")
	await _check_layout("side wall without its header")
	game.level.move_on()
	await _check_layout("neighbors, roof off")
	game.level.set_roof()
	await _check_layout("neighbors, broken")
	game.level.rewind()
	game.level.pull(&"beam")
	game.level.place(WallSite.Tool.HUGE_BEAM, &"beam")
	game.level.set_roof()
	await _check_layout("neighbors, holding")
	game.level.move_on()
	await _check_layout("inspector")
	game.level.trace_through(&"king_left")
	await _check_layout("inspector, wrong answer")
	window.size = old_size
	await await_idle_frame()


func _screen() -> Rect2:
	return get_viewport().get_visible_rect()


## Everything on show fits the screen and nothing covers anything else.
func _check_layout(moment: String) -> void:
	for frame in 4:
		await await_idle_frame()
	var hud := game.hud
	var controls: Array[Control] = [
		hud.message,
		hud.goals,
		hud.weight_button,
		hud.notebook_button,
		hud.rewind_button,
		hud.roof_button,
		hud.next_button,
	]
	controls.append_array(hud.tool_buttons.values())
	controls = controls.filter(func(each: Control) -> bool: return each.is_visible_in_tree())
	for index in controls.size():
		var one := controls[index].get_global_rect()
		var name_of := "%s: %s" % [moment, controls[index].get(&"text")]
		(
			assert_bool(_screen().encloses(one))
			. override_failure_message(name_of + " is off the screen")
			. is_true()
		)
		for other in controls.slice(index + 1):
			(
				assert_bool(one.intersects(other.get_global_rect()))
				. override_failure_message("%s overlaps %s" % [name_of, other.get(&"text")])
				. is_false()
			)


## Let the walls settle and the camera arrive, faster than a player would see it.
func _settle(seconds := 2.0) -> void:
	Engine.time_scale = 6.0
	await get_tree().create_timer(seconds).timeout
	Engine.time_scale = 1.0


func test_side_wall_can_be_tapped_from_its_own_side() -> void:
	LevelSteps.reach_side(game.level)
	await _settle()
	_click(_on_screen(game.wall.part_boxes()[&"beam"]))
	assert_bool(game.level.side.parts.has(&"beam")).is_false()
	assert_bool(game.hud.next_button.visible).is_true()


func test_every_neighbor_gets_the_same_change() -> void:
	LevelSteps.reach_crew(game.level)
	await _settle()
	_click(_on_screen(game.wall.part_boxes()[&"beam"]))
	await _settle()
	var walls := (game.wall.get_parent().get_parent() as NeighborhoodView).walls
	assert_int(walls.size()).is_equal(3)
	for wall in walls:
		assert_bool(wall.frame.has_node("beam")).is_false()


func test_weight_view_hides_while_the_inspector_waits() -> void:
	game.hud.weight_button.button_pressed = true
	LevelSteps.reach_inspector(game.level)
	await _settle()
	assert_bool(game.wall.weight.visible).is_false()
	for id: StringName in [&"top_plate", &"beam", &"jack_left", &"bottom_plate"]:
		game.level.trace_through(id)
	assert_bool(game.wall.weight.visible).is_true()


func test_sounds_follow_what_happens_and_can_be_muted() -> void:
	game.level.place(STUD, &"stud_left")
	assert_str(game.sounds.last_played).is_equal("place")
	game.hud.sound_toggled.emit(false)
	assert_bool(game.sounds.muted).is_true()


func test_pieces_to_tap_are_in_plain_view(
	width: int, height: int, test_parameters := [[390, 664], [740, 320], [1280, 720]]
) -> void:
	var window := get_window()
	var old_size := window.size
	window.size = Vector2i(width, height)
	LevelSteps.reach_side(game.level)
	await _settle()
	_check_in_view([&"beam"])
	game.level.pull(&"beam")
	game.level.move_on()
	await _settle()
	_check_in_view([&"beam"])
	game.level.pull(&"beam")
	game.level.place(WallSite.Tool.HUGE_BEAM, &"beam")
	game.level.set_roof()
	game.level.move_on()
	await _settle()
	_check_in_view([&"top_plate", &"beam", &"jack_left", &"bottom_plate"])
	window.size = old_size
	await await_idle_frame()


func _check_in_view(ids: Array[StringName]) -> void:
	var hud := game.hud
	var controls: Array[Control] = [hud.message.get_parent(), hud.weight_button, hud.goals]
	controls.append_array(hud.tool_buttons.values())
	controls = controls.filter(func(each: Control) -> bool: return each.is_visible_in_tree())
	for id in ids:
		var at := _on_screen(game.wall.part_boxes()[id])
		assert_bool(_screen().has_point(at)).is_true()
		for control in controls:
			(
				assert_bool(control.get_global_rect().has_point(at))
				. override_failure_message("%s is hidden by %s" % [id, control.get(&"text")])
				. is_false()
			)


func test_the_nail_spot_is_in_plain_view_and_the_gun_stays_chosen(
	width: int, height: int, test_parameters := [[390, 664], [740, 320], [1280, 720]]
) -> void:
	var window := get_window()
	var old_size := window.size
	window.size = Vector2i(width, height)
	game.hud.skip_pressed.emit()
	var level := game.level
	level.nail_or_test()
	level.nail_or_test()
	LevelSteps.nail_studs(level, 2)
	await _settle()
	var nailing := game.wall.frame.get_node("Nailing") as NailingView
	for z: float in [-0.7, 0.7]:
		var spot := nailing.on_plate(level.nails.centers[2], z)
		var at := game.camera.unproject_position(game.wall.frame.global_transform * spot)
		assert_bool(_screen().has_point(at)).is_true()
		for control: Control in [
			game.hud.message.get_parent(), game.hud.goals, game.hud.weight_button
		]:
			assert_bool(control.get_global_rect().has_point(at)).is_false()
		game.tap_nail(at)
	assert_int(level.nails.good_nails(2)).is_equal(2)
	assert_int(game.tool).is_equal(WallSite.Tool.NAIL_GUN)
	window.size = old_size
	await await_idle_frame()


func test_changing_your_mind_quickly_still_stands_the_wall_up_before_the_roof_lands() -> void:
	game.hud.skip_pressed.emit()
	game.level.nail_or_test()
	game.level.nail_or_test()
	await get_tree().create_timer(0.7).timeout
	var tip_when_landed := [INF]
	game.wall.roof_landed.connect(func() -> void: tip_when_landed[0] = game.wall.frame.rotation.x)
	game.level.nail_or_test()
	await _settle(4.0)
	assert_float(game.wall.frame.rotation.x).is_equal_approx(0.0, 0.01)
	assert_float(tip_when_landed[0]).is_equal_approx(0.0, 0.01)
