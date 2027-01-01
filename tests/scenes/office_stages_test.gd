extends GdUnitTestSuite
## Raising the walls, bracing and the roof, in the real game with simulated input.

var game: BuildGame


func before_test() -> void:
	# Camera moves and gusts are only waiting, so run them fast.
	Engine.time_scale = 6.0


func after_test() -> void:
	Engine.time_scale = 1.0


func _open(id: StringName) -> Stage:
	game = StageSteps.game(self, id)
	return game.stage


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
	# Timers go off before tweens move. On a slow machine, a tween due by now ends this frame.
	for frame in 2:
		await get_tree().process_frame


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
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	get_viewport().push_input(event, true)


func _click(spot: Vector3) -> void:
	var at := game.camera.unproject_position(spot)
	_button(true, at)
	_button(false, at)


func _raising() -> RaiseStage:
	var stage: WallsStage = _open(&"walls")
	stage.level.skip_to_nailing()
	stage.shortcut()
	return stage.raising


func _cut_both(stage: RaiseStage) -> void:
	for length: float in [78.5, 37.0]:
		stage.level.move_mark(length)
		stage.test()
		stage.next()


func test_dragging_along_the_board_moves_the_mark() -> void:
	var stage := _raising()
	await _wait(1.6)
	var from := game.camera.unproject_position(stage.bench.to_global(Vector3(0, 0.02, 0)))
	_button(true, from)
	assert_float(stage.level.cutting.mark).is_between(47.0, 49.0)
	_move(from + Vector2(-150, 0))
	_button(false, from + Vector2(-150, 0))
	assert_float(stage.level.cutting.mark).is_less(40.0)


func test_a_wall_is_lifted_by_holding() -> void:
	var stage := _raising()
	_cut_both(stage)
	await _wait(1.6)
	_click(stage.frame.wall_transform(&"left") * Vector3(0, 1.2, 0))
	assert_str(String(stage.level.raising.current)).is_equal("left")
	await _wait(1.6)
	_button(true, Vector2(600, 400))
	assert_int(stage.level.raising.state).is_equal(RaiseJob.State.LIFTING)
	stage.level.raising.angle = RaiseJob.UPRIGHT
	_button(false, Vector2(600, 400))
	assert_array(stage.level.raising.standing).contains([&"left"])


func test_skipping_ahead_while_nailing_hands_taps_back() -> void:
	var stage: WallsStage = _open(&"walls")
	stage.level.skip_to_nailing()
	stage.level.nail_or_test()
	stage.level.nail_or_test()
	assert_bool(game.camera.held_still).is_true()
	# The first gust was heard already. The one still on its way must not arrive.
	stage.level.nail_or_test()
	game.sounds.last_played = &""
	stage.shortcut()
	assert_bool(game.camera.held_still).is_false()
	await _wait(3.0)
	assert_str(String(game.sounds.last_played)).is_not_equal("wind")


func test_the_walls_stage_ends_after_the_doorway() -> void:
	var stage := _raising()
	_cut_both(stage)
	stage.level.raising.standing.append_array([&"left", &"back"])
	stage.level.choose(&"right")
	stage.level.hold()
	stage.level.raising.angle = RaiseJob.UPRIGHT
	stage.level.let_go()
	await _wait(1.6)
	_click(stage._doorway().get_center())
	assert_int(stage.level.phase).is_equal(RaiseLevel.Phase.DONE)
	game.stage.next()
	assert_bool(game.state.is_done(&"walls")).is_true()
	assert_int(game.state.notes.size()).is_greater(8)


func test_bare_walls_fold_and_stay_folded() -> void:
	var stage: BracingStage = _open(&"bracing")
	game.hud.main_button.pressed.emit()
	assert_bool(game.hud.main_button.visible).is_false()
	await _wait(BracingStage.GUST + 0.3)
	var top := stage.frame.sway_at(Vector3.ZERO) * Vector3.UP
	assert_float(top.x).is_greater(0.2)
	assert_bool(game.hud.next_button.visible).is_true()


func test_two_taps_on_the_edge_set_the_spacing() -> void:
	var stage: BracingStage = _open(&"bracing")
	stage.level.test()
	await _wait(BracingStage.GUST + 0.3)
	stage.next()
	await _wait(1.6)
	_click(stage._on_panel(1.0, 44.0))
	_click(stage._on_panel(1.0, 50.0))
	assert_float(stage.level.nailing.spacing).is_equal(6.0)


func test_tapping_a_panel_pulls_it() -> void:
	var stage: BracingStage = _open(&"bracing")
	stage.level.is_tested = true
	stage.level.move_on()
	stage.level.tap_nail(40.0)
	stage.level.tap_nail(46.0)
	stage.level.move_on()
	stage.level.test()
	await _wait(BracingStage.GUST * 2.0 + 1.6)
	_click(stage._on_panel(84.0, 50.0))
	assert_array(stage.level.site.panels).not_contains([&"front_2"])


func test_the_notch_follows_the_finger() -> void:
	var stage: RoofStage = _open(&"roof")
	await _wait(1.6)
	var spot := RafterShape.local(RafterShape.true_spot() + 9.0, 1.0)
	var from := game.camera.unproject_position(stage._held() * spot)
	var to := game.camera.unproject_position(
		stage._held() * (spot - RafterShape.local(9.0, 0.0) + RafterShape.local(0.0, 0.5))
	)
	_button(true, from)
	_move(to)
	_button(false, to)
	assert_float(stage.level.job.offset).is_between(-1.0, 1.0)
	stage.level.job.offset = 0.0
	stage.test()
	stage.test()
	await _wait(1.5)
	assert_bool(stage.level.job.holds()).is_true()
	assert_bool(game.hud.next_button.visible).is_true()


func test_the_clip_is_nailed_hole_by_hole() -> void:
	var stage: RoofStage = _open(&"roof")
	stage.level.move_notch(0.0, 0.75)
	stage.test()
	stage.next()
	await _wait(2.0)
	stage.test()
	stage.test()
	await _wait(6.0)
	stage.next()
	await _wait(1.6)
	for index: int in [1, 6]:
		_click(stage.roof.hole(RoofStage.FIRST_CLIP, index))
	assert_array(stage.level.holes).contains_exactly([1, 6])


func test_what_was_pulled_from_the_front_wall_stays_missing() -> void:
	var state := BuildState.new()
	state.record(&"walls", {"front_left_out": ["stud_left"]})
	game = StageSteps.game(self, &"bracing", state)
	var whole := OfficeFrame.new()
	var frame := (game.stage as BracingStage).frame
	assert_int(frame._pieces(&"front").size()).is_equal(whole._pieces(&"front").size() - 1)
	whole.free()
