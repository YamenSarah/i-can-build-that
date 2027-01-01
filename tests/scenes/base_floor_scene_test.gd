extends GdUnitTestSuite
## Stages 1 and 2 in the real scene, driven by simulated mouse input.

var game: BuildGame


func after_test() -> void:
	Engine.time_scale = 1.0


func _open_base() -> BaseStage:
	game = StageSteps.game(self, &"base")
	await _settle()
	return game.stage as BaseStage


func _open_floor() -> FloorStage:
	game = StageSteps.game(self, &"floor")
	await _settle()
	return game.stage as FloorStage


## Let things settle, faster than a player would see it.
func _settle(seconds := 1.8) -> void:
	Engine.time_scale = 6.0
	await get_tree().create_timer(seconds).timeout
	Engine.time_scale = 1.0


func _button(down: bool, at: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = at
	event.global_position = at
	get_viewport().push_input(event, true)


func _click(at: Vector2) -> void:
	_button(true, at)
	_button(false, at)


func _drag(from: Vector2, to: Vector2) -> void:
	_button(true, from)
	for step in 12:
		var event := InputEventMouseMotion.new()
		event.position = from.lerp(to, (step + 1) / 12.0)
		event.global_position = event.position
		event.relative = (to - from) / 12.0
		event.button_mask = MOUSE_BUTTON_MASK_LEFT
		get_viewport().push_input(event, true)
	_button(false, to)


## Where a point on the building shows on screen. Sizes are in inches.
func _on_screen(view: Node3D, at: Vector3) -> Vector2:
	return game.camera.unproject_position(view.global_transform * (at * Blueprint.INCH))


func _gravel(stage: BaseStage, x: float, z: float) -> Vector2:
	return _on_screen(stage.view, Vector3(x, FloorPlan.GRAVEL_TOP, z))


func test_dragging_on_the_gravel_rakes_it_and_leaves_the_camera_alone() -> void:
	var stage := await _open_base()
	var rough := stage.level.pad.roughness()
	var yaw := game.camera.yaw
	_drag(_gravel(stage, -45, -40), _gravel(stage, 45, -40))
	assert_float(stage.level.pad.roughness()).is_less(rough)
	assert_float(game.camera.yaw).is_equal(yaw)
	assert_float(stage.level.pad.load).is_equal(0.0)


func test_dragging_beside_the_gravel_turns_the_camera() -> void:
	var stage := await _open_base()
	var yaw := game.camera.yaw
	_drag(Vector2(1180, 250), Vector2(1060, 250))
	assert_float(game.camera.yaw).is_not_equal(yaw)
	assert_bool(stage.level.has_raked).is_false()


func test_level_tamper_and_skids_work_by_touch() -> void:
	var stage := await _open_base()
	stage.choose_tool(&"level")
	_click(_gravel(stage, 0, -42))
	assert_bool(stage.level.checked_across).is_true()
	stage.choose_tool(&"tamper")
	_drag(_gravel(stage, -50, -42), _gravel(stage, 50, -42))
	assert_int(stage.level.pad.patches_packed()).is_equal(4)
	stage.choose_tool(&"skid")
	_click(_on_screen(stage.view, stage.level.plan.skid_at(0)))
	assert_bool(stage.level.skids[0]).is_true()
	assert_bool(game.hud.tool_buttons.has(&"rake")).is_false()


func test_a_bad_base_plays_out_and_rewinds() -> void:
	var stage := await _open_base()
	BaseFloorSteps.set_skids(stage.level)
	stage.test()
	assert_bool(game.hud.rewind_button.visible).is_false()
	await _settle(5.0)
	assert_int(stage.level.step).is_equal(BaseLevel.Step.FAILED)
	stage.rewind()
	assert_int(stage.level.step).is_equal(BaseLevel.Step.BUILD)
	assert_str(String(stage.tool)).is_equal("rake")


func test_a_good_base_leads_to_the_floor() -> void:
	var stage := await _open_base()
	BaseFloorSteps.rake_flat(stage.level)
	BaseFloorSteps.pack_all(stage.level)
	BaseFloorSteps.set_skids(stage.level)
	stage.test()
	await _settle(5.0)
	assert_bool(game.hud.next_button.visible).is_true()
	stage.next()
	assert_bool(game.state.is_done(&"base")).is_true()
	assert_bool(game.hud.card.visible).is_true()


func test_the_first_joist_is_set_and_nailed_by_hand() -> void:
	var stage := await _open_floor()
	_click(_on_screen(stage.view, stage.level.plan.joist_at(2)))
	assert_int(stage.level.first_joist).is_equal(2)
	await _settle()
	var nail_at := Vector3(stage.level.plan.joist_xs()[2], FloorPlan.JOIST_TOP - 2.75, 1.75)
	_click(_on_screen(stage.view, nail_at))
	assert_int(stage.level.nails.nails.size()).is_equal(1)
	assert_int(stage.level.nails.nails[0].fault).is_equal(NailJob.Fault.NONE)


func test_glue_and_screws_are_drag_and_hold() -> void:
	var stage := await _open_floor()
	BaseFloorSteps.nail_joist(stage.level)
	BaseFloorSteps.fill_floor(stage.level)
	await _settle()
	var x := stage.level.plan.joist_xs()[3]
	_drag(
		_on_screen(stage.view, Vector3(x, FloorPlan.JOIST_TOP, 0)),
		_on_screen(stage.view, Vector3(x, FloorPlan.JOIST_TOP, -44))
	)
	assert_float(stage.level.glue.cover(3)).is_greater(0.9)
	stage.next()
	await _settle()
	var spot := _on_screen(stage.view, Vector3(x + 3.0, 0, -10))
	_button(true, spot)
	assert_object(stage.level.screws.driving).is_not_null()
	stage.level.hold_screw(1.0)
	_button(false, spot)
	assert_object(stage.level.screws.driving).is_null()
	assert_int(stage.level.last_screw).is_equal(ScrewJob.Result.FLUSH)


func test_a_joist_can_be_pulled_from_the_finished_floor() -> void:
	var stage := await _open_floor()
	BaseFloorSteps.finish_floor(stage.level)
	await _settle()
	stage.choose_tool(&"pull")
	_click(_on_screen(stage.view, stage.level.plan.joist_at(3)))
	assert_bool(stage.level.joists[3]).is_false()
	assert_bool(game.hud.next_button.visible).is_false()
	stage.test()
	await _settle(7.0)
	assert_int(stage.level.fault).is_equal(FloorLevel.Fault.BOUNCES)
	assert_int(stage.level.step).is_equal(FloorLevel.Step.FAILED)


func test_the_finished_base_and_floor_are_there_for_later_stages() -> void:
	game = StageSteps.game(self, &"walls")
	assert_int(game.stage.earlier.get_child_count()).is_equal(2)
