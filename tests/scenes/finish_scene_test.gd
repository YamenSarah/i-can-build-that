extends GdUnitTestSuite
## Plays the finishing stage with a finger on the real scene.

const Phase := FinishLevel.Phase
const Surface := RoomView.Surface

var game: BuildGame
var stage: FinishStage


func before_test() -> void:
	game = StageSteps.game(self, &"finish")
	stage = game.stage
	await _settle()


func _settle() -> void:
	Engine.time_scale = 8.0
	await get_tree().create_timer(1.8).timeout
	Engine.time_scale = 1.0


func _screen(at: Vector2, surface := Surface.BACK) -> Vector2:
	return game.camera.unproject_position(stage.room.global_transform * RoomView.spot(surface, at))


func _mouse(at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = at
	event.global_position = at
	get_viewport().push_input(event, true)


func _drag(from: Vector2, to: Vector2) -> void:
	_mouse(from, true)
	for step in 6:
		var event := InputEventMouseMotion.new()
		event.position = from.lerp(to, (step + 1) / 6.0)
		event.global_position = event.position
		event.button_mask = MOUSE_BUTTON_MASK_LEFT
		get_viewport().push_input(event, true)
	_mouse(to, false)


func test_rolling_covers_the_wall_under_the_finger() -> void:
	_drag(_screen(Vector2(40, 30)), _screen(Vector2(40, 60)))
	assert_float(stage.level.wall.covered()).is_greater(0.02)
	assert_bool(stage._walls._roller.visible).is_false()


func test_the_color_button_changes_the_color_and_keeps_the_roller() -> void:
	var before := stage.level.color
	game.hud.tool_buttons[&"color"].pressed.emit()
	assert_str(stage.level.color).is_not_equal(before)
	assert_bool(game.hud.tool_buttons[&"roller"].button_pressed).is_true()
	assert_bool(game.hud.tool_buttons[&"color"].button_pressed).is_false()


func test_dragging_an_end_moves_the_first_row() -> void:
	game.hud.tool_buttons[&"tapping_block"].pressed.emit()
	await _settle()
	var end := game.camera.unproject_position(stage._floor.end_of_row(false))
	_drag(end, end + Vector2(0, 40))
	assert_float(stage.level.floor_job.left).is_greater(0.5)
	assert_float(stage.level.floor_job.right).is_equal(FloorJob.WALL_LEANS)


func test_trim_and_furniture_go_where_they_are_tapped() -> void:
	stage.level.wall.touch_up()
	stage.level.call_painters()
	stage.level.slide_row(false, FloorJob.CHALK_LINE)
	stage.level.slide_row(true, FloorJob.CHALK_LINE)
	stage.level.lay_floor()
	game.hud.next_pressed.emit()
	assert_int(stage.level.phase).is_equal(Phase.TRIM)
	await _settle()
	# A drip that was missed can still be wiped.
	stage.level.drips = [Vector2(50, 30)]
	stage.tap(_screen(Vector2(50, RoomView.SIDE_START - RoomView.BACK_FACE - 30), Surface.FLOOR))
	assert_array(stage.level.drips).is_empty()
	stage.tap(_screen(Vector2(50, 3)))
	assert_array(stage.level.trimmed).contains_exactly([&"base_back"])
	for piece in FinishLevel.TRIM:
		stage.level.put_up(piece)
	game.hud.next_pressed.emit()
	await _settle()
	game.hud.tool_buttons[&"lamp"].pressed.emit()
	stage.tap(_screen(Vector2(60, 70), Surface.FLOOR))
	assert_bool(stage.level.furnishing.placed.has(Furnishing.Item.LAMP)).is_true()
	assert_bool(stage.level.lamp_is_lit()).is_true()
	assert_bool(stage._furniture._lamp_light.visible).is_true()
