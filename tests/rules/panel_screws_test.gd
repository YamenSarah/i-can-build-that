extends GdUnitTestSuite
## Driving the screws that hold the wall panels.

const Result := PanelScrews.Result


func test_a_screw_needs_a_stud_and_the_right_depth() -> void:
	var screws := PanelScrews.new(RoomPlan.CABLE_STUDS.duplicate())
	var hit := func(x: float, y: float, seconds: float) -> Result:
		screws.start(Vector2(x, y))
		return screws.release(seconds)
	assert_int(hit.call(24.0, 40.0, 0.9)).is_equal(Result.MISSED_STUD)
	assert_int(hit.call(RoomPlan.stud(1), 40.0, 0.9)).is_equal(Result.GOOD)
	assert_int(hit.call(RoomPlan.stud(1), 50.0, 2.0)).is_equal(Result.TORN)
	assert_int(hit.call(RoomPlan.stud(1), 60.0, 0.5)).is_equal(Result.PROUD)
	assert_int(screws.screws.size()).is_equal(3)
	assert_bool(screws.start(Vector2(70, 40))).is_false()


func test_a_screw_that_sticks_out_can_be_driven_further() -> void:
	var screws := PanelScrews.new([])
	var at := Vector2(RoomPlan.stud(1), 40.0)
	screws.start(at)
	screws.release(0.5)
	screws.start(at + Vector2(0.5, 1.0))
	assert_int(screws.release(0.4)).is_equal(Result.GOOD)
	assert_int(screws.screws.size()).is_equal(1)
	assert_array(screws.flaws()).is_empty()


func test_a_steel_plate_stops_a_screw_and_a_bare_cable_does_not() -> void:
	var screws := PanelScrews.new([1])
	screws.start(Vector2(RoomPlan.stud(1), RoomPlan.CABLE_HEIGHT))
	assert_int(screws.release(0.9)).is_equal(Result.HIT_PLATE)
	screws.start(Vector2(RoomPlan.stud(2), RoomPlan.CABLE_HEIGHT))
	assert_int(screws.release(0.9)).is_equal(Result.HIT_CABLE)
	assert_array(screws.cable_hits).contains_exactly([2])


func test_a_light_touch_of_the_drill_does_not_reach_the_cable() -> void:
	var screws := PanelScrews.new([])
	screws.start(Vector2(RoomPlan.stud(2), RoomPlan.CABLE_HEIGHT))
	assert_int(screws.release(0.1)).is_equal(Result.PROUD)
	assert_array(screws.cable_hits).is_empty()
