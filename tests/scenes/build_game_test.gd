extends GdUnitTestSuite
## Running stages, the card between them, and strokes.


class StrokeStage:
	extends Stage
	var heard: Array[String] = []
	var said_yes := true

	func begin() -> void:
		hud.set_message("Rake the gravel.")
		hud.set_tools(
			[ToolChoice.make(&"rake", "Rake"), ToolChoice.make(&"level", "Level")], &"rake"
		)
		hud.set_notes([["Rake", "Spreads gravel."]])

	func tap(_at: Vector2) -> void:
		heard.append("tap")

	func wants_stroke(_at: Vector2) -> bool:
		return said_yes

	func stroke_started(_at: Vector2) -> void:
		heard.append("start")

	func stroke_moved(_at: Vector2) -> void:
		heard.append("move")

	func stroke_ended(_at: Vector2) -> void:
		heard.append("end")

	func choose_tool(id: StringName) -> void:
		heard.append(String(id))


var game: BuildGame
var stage: StrokeStage


func before_test() -> void:
	game = auto_free(load("res://scenes/build.tscn").instantiate())
	add_child(game)
	stage = StrokeStage.new()
	game.play_stage(stage)
	await await_idle_frame()


func _button(down: bool, at: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = at
	event.global_position = at
	get_viewport().push_input(event, true)


func _move(at: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = at
	event.global_position = at
	event.relative = Vector2(40, 0)
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	get_viewport().push_input(event, true)


func test_a_stroke_starts_at_once_and_leaves_the_camera_alone() -> void:
	var yaw := game.camera.yaw
	_button(true, Vector2(600, 400))
	assert_array(stage.heard).is_equal(["start"])
	_move(Vector2(700, 400))
	_button(false, Vector2(700, 400))
	assert_array(stage.heard).is_equal(["start", "move", "end"])
	assert_float(game.camera.yaw).is_equal(yaw)


func test_a_refused_stroke_turns_the_camera() -> void:
	stage.said_yes = false
	var yaw := game.camera.yaw
	_button(true, Vector2(600, 400))
	_move(Vector2(700, 400))
	_button(false, Vector2(700, 400))
	assert_array(stage.heard).is_empty()
	assert_float(game.camera.yaw).is_not_equal(yaw)


func test_a_stroke_ends_over_a_button_without_pressing_it() -> void:
	var over := game.hud.tool_buttons[&"level"].get_global_rect().get_center()
	_button(true, Vector2(600, 400))
	_move(over)
	_button(false, over)
	assert_array(stage.heard).is_equal(["start", "move", "end"])


func test_a_stroke_ends_when_the_window_loses_focus() -> void:
	_button(true, Vector2(600, 400))
	game.camera.notification(NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	assert_array(stage.heard).is_equal(["start", "end"])


func _finger(number: int, down: bool, at: Vector2) -> void:
	var touch := InputEventScreenTouch.new()
	touch.index = number
	touch.pressed = down
	touch.position = at
	get_viewport().push_input(touch, true)


## A finger arrives as a mouse press and then as a touch. iPhones number fingers from anywhere.
func _first_finger(number: int, down: bool, at: Vector2) -> void:
	_button(down, at)
	_finger(number, down, at)


func test_an_iphone_finger_can_drag_a_tool(
	number: int, test_parameters := [[0], [1], [1834567210], [-52300417]]
) -> void:
	for _stroke in 2:
		stage.heard.clear()
		_first_finger(number, true, Vector2(600, 400))
		_move(Vector2(700, 400))
		_first_finger(number, false, Vector2(700, 400))
		assert_array(stage.heard).is_equal(["start", "move", "end"])


func test_a_finger_lifted_over_a_button_can_start_the_next_stroke() -> void:
	var over := game.hud.tool_buttons[&"level"].get_global_rect().get_center()
	_first_finger(7, true, Vector2(600, 400))
	_move(over)
	_first_finger(7, false, over)
	stage.heard.clear()
	_first_finger(8, true, Vector2(600, 400))
	_move(Vector2(700, 400))
	assert_array(stage.heard).is_equal(["start", "move"])


func test_a_stroke_ends_when_a_second_finger_lands() -> void:
	_first_finger(41, true, Vector2(600, 400))
	_finger(42, true, Vector2(300, 300))
	assert_array(stage.heard).is_equal(["start", "end"])


func test_earlier_work_comes_back_after_a_stage_hides_it() -> void:
	game.play(&"walls", BuildState.new())
	assert_bool(game.stage.earlier.has_node("floor")).is_true()
	game.stage.earlier.visible = false
	game.play_again()
	assert_bool(game.stage.earlier.visible).is_true()


func test_menu_buttons_show_only_when_there_is_a_menu() -> void:
	assert_bool(game.hud.card.menu_button.visible).is_false()
	game.menu_pressed.connect(func() -> void: pass)
	game.play(&"walls", BuildState.new())
	assert_bool(game.hud.card.menu_button.visible).is_true()


func test_choosing_a_tool_tells_the_stage_and_marks_one_button() -> void:
	var buttons := game.hud.tool_buttons
	buttons[&"level"].button_pressed = true
	buttons[&"level"].pressed.emit()
	assert_array(stage.heard).is_equal(["level"])
	assert_bool(buttons[&"level"].button_pressed).is_true()
	assert_bool(buttons[&"rake"].button_pressed).is_false()


func test_finishing_hands_on_facts_and_shows_the_card() -> void:
	var told: Array[StringName] = []
	game.stage_finished.connect(func(id: StringName, _state: BuildState) -> void: told.append(id))
	game.play(&"walls", BuildState.new())
	game.stage.finish({"front_left_out": ["stud_left"]})
	game.stage.finish({})
	assert_array(told).is_equal([&"walls"])
	assert_bool(game.hud.card.visible).is_true()
	assert_array(game.state.fact(&"walls", "front_left_out", [])).is_equal(["stud_left"])
	game.hud.card.again_pressed.emit()
	assert_bool(game.state.is_done(&"walls")).is_false()


func test_every_stage_name_stays_clear_of_the_message(
	width: int, height: int, test_parameters := [[390, 664], [667, 331], [1280, 720]]
) -> void:
	var window := get_window()
	var old_size := window.size
	window.size = Vector2i(width, height)
	game.hud.set_message(
		"A message long enough to fill the panel from one side to the other. ".repeat(2)
	)
	for info in StageList.all():
		game.hud.set_header(BuildGame.header_for(info))
		for frame in 3:
			await await_idle_frame()
		var box := (game.hud.header.get_parent().get_parent() as Control).get_global_rect()
		var message := (game.hud.message.get_parent() as Control).get_global_rect()
		(
			assert_bool(box.intersects(message))
			. override_failure_message("%s runs under the message" % info.title)
			. is_false()
		)
	window.size = old_size
	await await_idle_frame()


func test_the_card_fits_a_phone(
	width: int, height: int, test_parameters := [[390, 664], [667, 331], [1280, 720]]
) -> void:
	var window := get_window()
	var old_size := window.size
	window.size = Vector2i(width, height)
	game.hud.card.show_stage(StageList.find(&"walls"), StageList.find(&"bracing"))
	for frame in 4:
		await await_idle_frame()
	var screen := get_viewport().get_visible_rect()
	assert_bool(screen.encloses(game.hud.card.get_global_rect())).is_true()
	window.size = old_size
	await await_idle_frame()


func test_every_finished_stage_can_be_drawn_for_the_next() -> void:
	for info in StageList.all():
		var built := info.new_built()
		if built:
			auto_free(built)
			add_child(built)
			built.show_state(BuildState.new())
			assert_int(built.get_child_count()).is_greater(0)
