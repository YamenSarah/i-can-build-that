extends GdUnitTestSuite
## A scripted player finishes the whole level with taps and buttons only.
## With a screen, it also compares pictures to the ones in baselines/.
## After a deliberate visual change, update them: UPDATE_BASELINES=1 tools/test.sh playthrough

const BASELINES := "res://tests/playthrough/baselines/"
const SMALL := Vector2i(80, 45)
## Average difference per color channel, 0 to 1. Graphics cards differ slightly.
const TOLERANCE := 0.02

var game: WindowWallGame
var pictures: Dictionary[String, Image] = {}


func before() -> void:
	Engine.time_scale = 4.0


func after() -> void:
	Engine.time_scale = 1.0


func _tap(boxes: Dictionary[StringName, AABB], id: StringName) -> void:
	# Aim at the face the player sees, not the core of the wood.
	var face := Vector3(0, 0, boxes[id].size.z / 2.0)
	var at := game.camera.unproject_position(
		game.wall.global_transform * (boxes[id].get_center() + face)
	)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = at
		event.global_position = at
		get_viewport().push_input(event, true)


func _build(tool: WallSite.Tool, id: StringName) -> void:
	game.hud.tool_buttons[tool].pressed.emit()
	_tap(game.wall.spot_boxes, id)
	(
		assert_bool(game.level.site().parts.has(id))
		. override_failure_message("Tapping the outline for %s did not build it" % id)
		. is_true()
	)


func _pull(id: StringName) -> void:
	game.hud.tool_buttons[WallSite.Tool.PULL].pressed.emit()
	_tap(game.wall.part_boxes(), id)
	(
		assert_bool(game.level.site().parts.has(id))
		. override_failure_message("Tapping %s did not pull it" % id)
		. is_false()
	)


func _trace(path: Array[StringName]) -> void:
	for id in path:
		_tap(game.wall.part_boxes(), id)
		(
			assert_str(game.level.last_tapped)
			. override_failure_message("Tapping %s picked %s" % [id, game.level.last_tapped])
			. is_equal(id)
		)


func _go_on(expected: WindowWallLevel.Phase) -> void:
	assert_bool(game.hud.next_button.visible).is_true()
	game.hud.next_button.pressed.emit()
	assert_int(game.level.phase).is_equal(expected)
	# Let the camera get there, because taps depend on where it is.
	await get_tree().create_timer(2.0).timeout


func _look(title: String) -> void:
	await get_tree().create_timer(4.0).timeout
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var picture := get_viewport().get_texture().get_image()
	picture.convert(Image.FORMAT_RGB8)
	# Only the top of the wall changes, so the rest of the screen would hide a problem.
	var size := Vector2(picture.get_size())
	picture = picture.get_region(Rect2i(size * Vector2(0.32, 0.12), size * Vector2(0.36, 0.36)))
	picture.resize(SMALL.x, SMALL.y, Image.INTERPOLATE_LANCZOS)
	pictures[title] = picture
	var path := BASELINES + title + ".png"
	if OS.has_environment("UPDATE_BASELINES"):
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(BASELINES))
		picture.save_png(ProjectSettings.globalize_path(path))
		return
	var expected := Image.load_from_file(ProjectSettings.globalize_path(path))
	(
		assert_float(_difference(picture, expected))
		. override_failure_message("%s looks different from its saved picture" % title)
		. is_less(TOLERANCE)
	)


func _difference(a: Image, b: Image) -> float:
	var total := 0.0
	for y in SMALL.y:
		for x in SMALL.x:
			var one := a.get_pixel(x, y)
			var two := b.get_pixel(x, y)
			total += absf(one.r - two.r) + absf(one.g - two.g) + absf(one.b - two.b)
	return total / (SMALL.x * SMALL.y * 3.0)


func test_a_player_can_finish_the_level() -> void:
	game = auto_free(load("res://scenes/window_wall.tscn").instantiate())
	add_child(game)
	await await_idle_frame()

	# Follow the plan, and watch it fail.
	for id in WallPlan.front().plan_studs:
		_build(WallSite.Tool.STUD, id)
	game.hud.roof_button.pressed.emit()
	assert_int(game.level.site().outcome).is_equal(WallSite.Outcome.FAILS)
	await _look("sagging")

	# Try a beam with nothing under it, then add jack studs.
	game.hud.rewind_button.pressed.emit()
	_build(WallSite.Tool.BIG_BEAM, &"beam")
	game.hud.roof_button.pressed.emit()
	assert_bool(game.level.site().is_broken()).is_true()
	game.hud.rewind_button.pressed.emit()
	_build(WallSite.Tool.STUD, &"jack_left")
	_build(WallSite.Tool.STUD, &"jack_right")
	game.hud.roof_button.pressed.emit()
	assert_int(game.level.phase).is_equal(WindowWallLevel.Phase.EXPLORE)
	await _look("holding")

	# Take it apart: one piece that matters, one that does not.
	_pull(&"beam")
	assert_int(game.level.site().outcome).is_equal(WallSite.Outcome.FAILS)
	game.hud.rewind_button.pressed.emit()
	_pull(&"stud_right")

	if pictures.size() == 2:
		# Proves the picture check can tell a broken wall from a good one.
		assert_float(_difference(pictures.sagging, pictures.holding)).is_greater(TOLERANCE * 2.0)

	# The side window never needed its header.
	await _go_on(WindowWallLevel.Phase.SIDE)
	_pull(&"beam")
	assert_int(game.level.site().outcome).is_equal(WallSite.Outcome.HOLDS)

	# The crew copy the front wall, missing stud included, and all three doors fail.
	await _go_on(WindowWallLevel.Phase.CREW)
	assert_bool(game.level.door.parts.has(&"stud_right")).is_false()
	game.hud.roof_button.pressed.emit()
	assert_bool(game.level.door.is_broken()).is_true()
	await _look("neighbors_sagging")
	game.hud.rewind_button.pressed.emit()
	_pull(&"beam")
	_build(WallSite.Tool.HUGE_BEAM, &"beam")
	_build(WallSite.Tool.STUD, &"stud_right")
	game.hud.roof_button.pressed.emit()

	# Answer both of the inspector's questions by tapping the path.
	await _go_on(WindowWallLevel.Phase.INSPECT)
	_trace([&"top_plate", &"beam", &"jack_left", &"bottom_plate"])
	game.hud.next_button.pressed.emit()
	_trace([&"sill", game.level.trace.asked, &"bottom_plate"])
	await _go_on(WindowWallLevel.Phase.DONE)
	assert_bool(game.hud.restart_button.visible).is_true()

	game.hud.restart_button.pressed.emit()
	assert_int(game.level.phase).is_equal(WindowWallLevel.Phase.FRAME)
