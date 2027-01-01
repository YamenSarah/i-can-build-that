extends GdUnitTestSuite
## Plays the close up stage with a finger on the real scene.

const Phase := CloseUpLevel.Phase
const Surface := RoomView.Surface

var game: BuildGame
var stage: CloseUpStage


func _open(facts := {}) -> void:
	var state := BuildState.new()
	state.record(&"power", facts)
	game = StageSteps.game(self, &"close_up", state)
	stage = game.stage
	# Let the camera arrive.
	game.camera.go_to(game.camera.focus, 0.0, game.camera.yaw, game.camera.distance)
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


func _drag(from: Vector2, to: Vector2, surface := Surface.BACK) -> void:
	_mouse(_screen(from, surface), true)
	for step in 12:
		var event := InputEventMouseMotion.new()
		event.position = _screen(from.lerp(to, (step + 1) / 12.0), surface)
		event.global_position = event.position
		event.button_mask = MOUSE_BUTTON_MASK_LEFT
		get_viewport().push_input(event, true)
	_mouse(_screen(to, surface), false)


func _middle(bay: int) -> float:
	return RoomPlan.bay(bay).get_center().x


func test_insulating_by_hand() -> void:
	await _open()
	_drag(Vector2(_middle(4), 60), Vector2(_middle(4), 1.5))
	assert_int(stage.level.shell.batts[4].fit()).is_equal(Batt.Fit.SNUG)
	_drag(Vector2(_middle(2), 60), Vector2(_middle(2), 2.0))
	assert_int(stage.level.shell.batts[2].fit()).is_equal(Batt.Fit.OVER_CABLE)
	# A tap leaves a strip alone.
	_drag(Vector2(_middle(4), 40), Vector2(_middle(4), 40))
	_drag(Vector2(_middle(4), 60), Vector2(_middle(4), 60))
	assert_int(stage.level.shell.batts[4].fit()).is_equal(Batt.Fit.SNUG)
	game.hud.tool_buttons[&"utility_knife"].pressed.emit()
	_drag(Vector2(_middle(2) - 6, 18), Vector2(_middle(2) + 6, 18))
	assert_int(stage.level.shell.batts[2].fit()).is_equal(Batt.Fit.SNUG)
	stage.choose_tool(&"batt")
	_drag(Vector2(_middle(4), 60), Vector2(_middle(4), 20))
	assert_int(stage.level.shell.batts[4].fit()).is_equal(Batt.Fit.SHORT)


func test_sealing_follows_cracks_on_both_walls() -> void:
	await _open()
	stage.level.unroll(4, 1.5)
	stage.level.unroll(2, 1.5)
	game.hud.next_pressed.emit()
	game.hud.next_pressed.emit()
	assert_int(stage.level.phase).is_equal(Phase.SEAL)
	await _settle()
	_drag(Vector2(2, 0.5), Vector2(94, 0.5))
	assert_bool(stage.level.shell.gaps[0].is_sealed()).is_true()
	var window := RoomPlan.SIDE_WINDOW
	_drag(window.position, Vector2(window.end.x, window.position.y), Surface.SIDE)
	assert_float(stage.level.shell.gaps[1].amount()).is_greater(0.2)


func test_holding_drives_a_screw_and_a_bare_cable_dies() -> void:
	await _open({"bare_studs": [2.0]})
	stage.level.unroll(4, 1.5)
	stage.level.unroll(2, 1.5)
	while stage.level.phase != Phase.PANEL:
		stage.level.move_on()
	await _settle()
	_mouse(_screen(Vector2(RoomPlan.stud(1), 40)), true)
	stage._process(PanelScrews.DRIVE_SECONDS)
	_mouse(_screen(Vector2(RoomPlan.stud(1), 40)), false)
	assert_int(stage.level.last_screw).is_equal(PanelScrews.Result.GOOD)
	for spot: Vector2 in [Vector2(1, 50), Vector2(2, 50), Vector2(2, 40)]:
		stage.level.start_screw(Vector2(RoomPlan.stud(int(spot.x)), spot.y))
		stage.level.finish_screw(0.9)
	game.hud.next_pressed.emit()
	assert_int(stage.level.phase).is_equal(Phase.WINTER)
	assert_bool(stage.level.has_power()).is_false()
	await _settle()
	stage.tap(_screen(Vector2(_middle(1), 40)))
	assert_array(stage.level.opened).contains_exactly([1])
	assert_int(stage.tool).is_equal(CloseUpLevel.Tool.REPAIR)
	stage.tap(_screen(Vector2(RoomPlan.stud(2), 18)))
	assert_bool(stage.level.has_power()).is_true()


func test_what_is_left_behind_can_be_saved() -> void:
	await _open({"bare_studs": [2.0]})
	stage.level.unroll(4, 20.0)
	stage.level.unroll(2, 1.5)
	while stage.level.phase != Phase.PANEL:
		stage.level.move_on()
	for height: float in [30.0, 50.0]:
		for stud: int in [1, 2]:
			stage.level.start_screw(Vector2(RoomPlan.stud(stud), height))
			stage.level.finish_screw(2.0)
	while stage.level.phase != Phase.DONE:
		stage.level.move_on()
	game.hud.next_pressed.emit()
	var saved: Variant = JSON.parse_string(JSON.stringify(game.state.to_dict()))
	var again := BuildState.from_dict(saved)
	assert_bool(again.fact(&"close_up", "outlet_works", true)).is_false()
	assert_array(again.fact(&"close_up", "screw_bumps", [])).is_not_empty()
	# The finish stage opens on top of it.
	var finish: FinishStage = StageSteps.open(self, &"finish", again)
	assert_bool(finish.level.outlet_works).is_false()
	assert_array(finish.level.wall.bumps).is_not_empty()
