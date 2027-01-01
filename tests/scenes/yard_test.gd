extends GdUnitTestSuite
## The tool chest and the materials, in the real game.

var game: BuildGame
var yard: Yard


func before_test() -> void:
	game = StageSteps.game(self, &"walls")
	yard = game.yard
	await await_idle_frame()


func _click(at: Vector2) -> void:
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = at
		event.global_position = at
		get_viewport().push_input(event, true)


func _settle(seconds := 1.2) -> void:
	Engine.time_scale = 6.0
	await get_tree().create_timer(seconds).timeout
	Engine.time_scale = 1.0


func _spot(id: StringName) -> Vector2:
	return yard.camera.unproject_position(
		yard.chest.global_transform * yard.chest.places[id].origin
	)


func test_the_chest_on_site_can_be_tapped() -> void:
	var chest := yard.chest
	_click(game.camera.unproject_position(chest.global_transform * chest.outline().get_center()))
	assert_bool(yard.is_open).is_true()


func test_the_chest_cannot_be_tapped_through_the_office() -> void:
	var chest := yard.chest.global_transform * yard.chest.outline().get_center()
	var through := Vector3(0, 1.2, -1.0)
	var eye := through + (through - chest).normalized() * 4.0
	game.camera.look_at_from_position(eye, chest)
	var at := game.camera.unproject_position(chest)
	assert_bool(yard.is_tapped(game.camera, at)).is_false()


func test_opening_on_an_upright_phone_starts_from_the_same_view() -> void:
	var window := get_window()
	var old_size := window.size
	window.size = Vector2i(390, 664)
	await await_idle_frame()
	var corner := Vector3(1.2, 2.4, 0)
	var before := game.camera.unproject_position(corner)
	game.open_yard()
	assert_vector(yard.camera.unproject_position(corner)).is_equal_approx(before, Vector2.ONE)
	window.size = old_size
	await await_idle_frame()


func test_opening_pauses_the_stage_and_closing_gives_the_same_view_back() -> void:
	var before := game.camera.global_transform
	game.hud.yard_pressed.emit()
	assert_bool(game.hud.visible).is_false()
	assert_bool(game.stage.can_process()).is_false()
	await _settle()
	assert_object(get_viewport().get_camera_3d()).is_same(yard.camera)
	_click(yard.panel.close_button.get_global_rect().get_center())
	assert_bool(game.stage.can_process()).is_true()
	await _settle()
	assert_object(get_viewport().get_camera_3d()).is_same(game.camera)
	assert_bool(game.camera.global_transform.is_equal_approx(before)).is_true()


func test_only_this_stages_tools_are_in_the_chest() -> void:
	assert_array(yard.chest.stocked).contains([&"hammer", &"level"])
	assert_array(yard.chest.stocked).not_contains([&"roller"])


func test_every_tool_can_be_tapped(
	width: int, height: int, test_parameters := [[390, 664], [667, 331], [1280, 720]]
) -> void:
	var window := get_window()
	var old_size := window.size
	window.size = Vector2i(width, height)
	await await_idle_frame()
	game.open_yard()
	await _settle()
	for id in ToolList.TOOLS:
		_click(_spot(id))
		(
			assert_str(yard.held)
			. override_failure_message("Tapping %s picked up '%s'" % [id, yard.held])
			. is_equal(id)
		)
		yard.put_back()
	var screen := get_viewport().get_visible_rect()
	for card: Array in [[&"hammer"], [&"roller"]]:
		yard.pick_up(card[0])
		await await_idle_frame()
		await await_idle_frame()
		assert_bool(screen.encloses(yard.panel.card.get_global_rect())).is_true()
	yard.show_list()
	await await_idle_frame()
	await await_idle_frame()
	assert_bool(screen.encloses(yard.panel.card.get_global_rect())).is_true()
	window.size = old_size
	await await_idle_frame()


func test_a_tool_the_job_needs_goes_into_the_tray() -> void:
	game.open_yard()
	yard.pick_up(&"hammer")
	assert_bool(yard.panel.use_button.visible).is_false()
	yard.close()
	var stage := game.stage as WallsStage
	game.hud.shortcut_pressed.emit()
	stage.level.nail_or_test()
	await _settle(4.0)
	stage.level.nail_or_test()
	LevelSteps.nail_studs(stage.level, 2)
	assert_int(stage.tool).is_equal(WallSite.Tool.NAIL_GUN)
	game.open_yard()
	yard.pick_up(&"hammer")
	assert_bool(yard.panel.use_button.visible).is_true()
	yard.panel.use_button.pressed.emit()
	assert_bool(yard.is_open).is_false()
	assert_int(stage.tool).is_equal(WallSite.Tool.HAMMER)


func test_a_stack_asks_for_a_guess_and_then_shows_its_sum() -> void:
	game.open_yard()
	yard.look_at_tools(false)
	await _settle()
	var stack := yard.stacks[0]
	_click(yard.camera.unproject_position(stack.global_position + Vector3(0, 0.15, 0)))
	assert_object(yard.counting).is_same(stack.count)
	yard.panel.guess_buttons[0].pressed.emit()
	await _settle(Yard.LINE_SECONDS * 5)
	assert_int(yard.lines_shown).is_equal(stack.count.steps.size())
	assert_str(yard.panel.words.text).contains("7 studs")
	assert_float(yard.panel.sketch.lit).is_equal(7.0)
