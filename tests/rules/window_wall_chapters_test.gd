extends GdUnitTestSuite
## The rules after the front wall: the side window, the crew and the inspector.

var level: WindowWallLevel


func before_test() -> void:
	level = WindowWallLevel.new()


func test_each_part_leads_to_the_next() -> void:
	LevelSteps.reach_inspector(level)
	assert_int(level.phase).is_equal(WindowWallLevel.Phase.INSPECT)


func test_side_window_does_not_need_its_header() -> void:
	LevelSteps.reach_side(level)
	assert_bool(level.can_move_on()).is_false()
	assert_float(level.side.report.carried_by(&"beam")).is_between(1.0, 60.0)
	level.pull(&"beam")
	assert_int(level.side.outcome).is_equal(WallSite.Outcome.HOLDS)
	assert_bool(level.can_move_on()).is_true()


func test_side_header_still_needs_something_under_it() -> void:
	LevelSteps.reach_side(level)
	level.pull(&"jack_left")
	level.pull(&"jack_right")
	assert_bool(level.side.is_broken()).is_true()
	assert_str(WindowWallText.message(level)).contains("dropped onto the window")
	assert_bool(level.pull(&"beam")).is_false()
	assert_bool(level.can_move_on()).is_false()


func test_crew_copies_the_front_wall_piece_by_piece() -> void:
	LevelSteps.reach_crew(level, [&"king_left"])
	for id: StringName in level.door.plan.spots:
		var in_front := level.front.parts.has(id)
		assert_bool(level.door.parts.has(id)).is_equal(in_front)
	assert_float(level.door.beam().rect.size.y).is_equal(level.front.beam().rect.size.y)


func test_the_window_header_is_too_small_for_the_door() -> void:
	LevelSteps.reach_crew(level)
	level.set_roof()
	assert_bool(level.door.report.has_cause(LoadReport.Cause.BEAM_TOO_SMALL)).is_true()
	level.rewind()
	level.pull(&"beam")
	level.place(WallSite.Tool.HUGE_BEAM, &"beam")
	level.set_roof()
	assert_int(level.door.outcome).is_equal(WallSite.Outcome.HOLDS)


func test_a_stud_spared_at_home_matters_on_the_neighbors_wall() -> void:
	LevelSteps.reach_crew(level, [&"stud_left"])
	assert_int(level.front.outcome).is_equal(WallSite.Outcome.HOLDS)
	level.pull(&"beam")
	level.place(WallSite.Tool.HUGE_BEAM, &"beam")
	level.set_roof()
	assert_int(level.door.outcome).is_equal(WallSite.Outcome.FAILS)
	assert_str(WindowWallText.message(level)).contains("because you did")
	level.rewind()
	level.place(WallSite.Tool.STUD, &"stud_left")
	level.set_roof()
	assert_int(level.door.outcome).is_equal(WallSite.Outcome.HOLDS)


func test_a_missing_door_header_is_not_blamed_on_a_stud() -> void:
	LevelSteps.reach_crew(level, [&"king_left"])
	level.pull(&"beam")
	level.set_roof()
	assert_bool(level.door.is_broken()).is_true()
	assert_str(WindowWallText.message(level)).contains("no header")


func test_a_stud_pulled_at_the_neighbors_is_not_blamed_on_the_first_wall() -> void:
	LevelSteps.reach_crew(level)
	level.pull(&"beam")
	level.place(WallSite.Tool.HUGE_BEAM, &"beam")
	level.pull(&"stud_left")
	level.set_roof()
	assert_bool(level.door.is_broken()).is_true()
	assert_str(WindowWallText.message(level)).not_contains("because you did")


func test_changing_the_neighbors_leaves_the_front_wall_alone() -> void:
	LevelSteps.reach_crew(level)
	level.pull(&"beam")
	assert_bool(level.front.parts.has(&"beam")).is_true()


func test_inspector_accepts_the_path_and_finishes_the_level() -> void:
	LevelSteps.reach_inspector(level)
	for id: StringName in [&"top_plate", &"beam", &"jack_left", &"bottom_plate"]:
		level.trace_through(id)
	assert_bool(level.can_move_on()).is_true()
	level.move_on()
	assert_str(level.trace.asked).starts_with("cripple")
	for id: StringName in [&"sill", level.trace.asked, &"bottom_plate"]:
		level.trace_through(id)
	level.move_on()
	assert_int(level.phase).is_equal(WindowWallLevel.Phase.DONE)


func test_inspector_explains_wrong_taps_and_keeps_the_path() -> void:
	LevelSteps.reach_inspector(level)
	var wrong: Array[Array] = [
		[&"king_left", WeightTrace.Answer.CARRIES_NOTHING],
		[&"jack_left", WeightTrace.Answer.NOT_NEXT],
		[&"sill", WeightTrace.Answer.MISSES_THE_PIECE],
	]
	for pair in wrong:
		level.trace_through(pair[0])
		assert_int(level.last_answer).is_equal(pair[1])
		assert_array(level.trace.path).is_empty()
	level.trace_through(&"top_plate")
	level.trace_through(&"stud_left")
	assert_int(level.last_answer).is_equal(WeightTrace.Answer.MISSES_THE_PIECE)
	level.trace_through(&"beam")
	level.trace_through(&"jack_right")
	assert_int(level.last_answer).is_equal(WeightTrace.Answer.MISSES_THE_PIECE)
	assert_array(level.trace.path).is_equal([&"top_plate", &"beam"])


func test_no_building_during_the_inspection() -> void:
	LevelSteps.reach_inspector(level)
	assert_bool(level.pull(&"stud_left")).is_false()
	assert_bool(level.rewind()).is_false()
	assert_array(level.tools()).is_empty()
