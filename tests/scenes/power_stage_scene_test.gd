extends GdUnitTestSuite
## Stage 7 in the real game, played by taps and holds.

const INCH := LumberMesh.INCH

var stage: PowerStage


func before_test() -> void:
	stage = StageSteps.open(self, &"power") as PowerStage
	await _settle()


## Let the camera arrive, without waiting for it.
func _settle() -> void:
	await await_idle_frame()
	stage.camera._travel.custom_step(5.0)
	stage.camera._swing.custom_step(5.0)


func _drill(depth: float) -> void:
	var stud := stage.next_stud()
	var spot := Vector3(WallWiring.stud_x(stud) + 0.75, 18.0, WallWiring.FACE - depth)
	stage.tap(stage.camera.unproject_position(spot * INCH))


func _reach(phase: PowerJob.Phase) -> void:
	for stud in StudRun.STUDS:
		stage.job.drill(stud, 1.75)
	while stage.job.phase < phase:
		match stage.job.phase:
			PowerJob.Phase.CABLE:
				stage.job.pull_cable(10.0)
				stage.job.pull_cable(1.6)
			PowerJob.Phase.WIRE:
				stage.test()
				stage.choose_tool(PowerStage.TESTER)
				for wire: OutletWiring.Wire in OutletWiring.RIGHT:
					stage.job.join(wire, OutletWiring.RIGHT[wire])
				stage.test()
				stage.choose_tool(PowerStage.TESTER)
		stage.next()
	await _settle()


func test_a_hole_goes_where_the_stud_is_tapped() -> void:
	_drill(1.75)
	await _settle()
	_drill(0.8)
	await _settle()
	assert_float(stage.job.run.holes[0]).is_equal(1.75)
	assert_float(stage.job.run.holes[1]).is_equal_approx(0.8, 0.05)
	assert_array(stage.job.run.bare_studs()).is_equal([1])


func test_tapping_beside_the_stud_drills_nothing() -> void:
	stage.tap(Vector2(60, 400))
	assert_int(stage.next_stud()).is_equal(0)


func test_a_plate_goes_on_with_a_tap() -> void:
	stage.job.drill(0, 0.8)
	stage.choose_tool(PowerStage.PLATE)
	await _settle()
	var box: AABB = stage.wiring.plate_boxes()[&"0"]
	stage.tap(stage.camera.unproject_position(box.get_center()))
	assert_array(stage.job.run.bare_studs()).is_empty()


func test_holding_pulls_cable_and_letting_go_stops_it() -> void:
	await _reach(PowerJob.Phase.CABLE)
	assert_bool(stage.wants_stroke(Vector2(640, 360))).is_true()
	stage.stroke_started(Vector2(640, 360))
	stage._process(3.0)
	stage._process(1.6)
	stage.stroke_ended(Vector2(640, 360))
	var spare := stage.job.run.spare()
	assert_float(spare).is_greater(StudRun.ENOUGH)
	stage._process(1.0)
	assert_float(stage.job.run.spare()).is_equal(spare)
	assert_bool(stage.hud.next_button.visible).is_true()


func test_wires_join_the_screw_that_is_tapped() -> void:
	await _reach(PowerJob.Phase.WIRE)
	stage.test()
	stage.choose_tool(PowerStage.TESTER)
	for wire: OutletWiring.Wire in OutletWiring.RIGHT:
		stage.choose_tool(StringName(str(wire)))
		var screw := OutletView.SCREWS[OutletWiring.RIGHT[wire]] * INCH
		stage.tap(stage.camera.unproject_position(stage.outlet.global_transform * screw))
	assert_dict(stage.job.outlet.joined).is_equal(OutletWiring.RIGHT)


func test_power_flows_until_a_wire_is_tapped_out() -> void:
	await _reach(PowerJob.Phase.LIGHT)
	stage.test()
	assert_int(stage.power.path_count(false)).is_equal(3)
	var points := stage.wiring.light_wires[LightLoop.Part.NEUTRAL].points
	stage.tap(stage.camera.unproject_position((points[1] + points[2]) / 2.0))
	assert_array(stage.job.light.missing).is_equal([LightLoop.Part.NEUTRAL])
	assert_int(stage.power.path_count(false)).is_equal(0)


func test_finishing_hands_on_bare_studs_and_gives_the_camera_back() -> void:
	var left: Array[Dictionary] = []
	stage.finished.connect(func(facts: Dictionary) -> void: left.append(facts))
	await _reach(PowerJob.Phase.LIGHT)
	stage.test()
	stage.job.pull_part(LightLoop.Part.NEUTRAL)
	stage.rewind()
	stage.job.pull_part(LightLoop.Part.GROUND)
	stage.next()
	stage.job.run.holes[2] = 0.8
	stage.next()
	assert_array(left).is_equal([{"bare_studs": [2], "circuit_works": true}])
	var camera := stage.camera
	stage.get_parent().remove_child(stage)
	assert_float(camera.near).is_equal_approx(0.05, 0.0001)
	stage.free()


func test_what_was_left_behind_is_drawn_after_a_save() -> void:
	var state := BuildState.new()
	state.record(&"power", {"bare_studs": [1.0], "circuit_works": true})
	var built: StageBuilt = auto_free(load("res://src/stages/power/built.gd").new())
	add_child(built)
	built.show_state(state)
	var wiring := built.get_child(0) as WallWiring
	assert_array(wiring._run.bare_studs()).is_equal([1])


func test_zooming_keeps_the_close_up_close() -> void:
	stage.camera.zoom(0.92)
	stage.camera.zoom(1.08)
	assert_float(stage.camera.distance).is_less(0.6)


func test_every_stud_can_be_drilled_through_the_middle() -> void:
	for stud in StudRun.STUDS:
		_drill(StudRun.DEPTH / 2.0)
		await _settle()
	assert_bool(stage.job.can_move_on()).is_true()
	assert_array(stage.job.run.bare_studs()).is_empty()
