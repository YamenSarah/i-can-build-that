extends GdUnitTestSuite
## The level's rules: what is allowed, what each attempt leads to, and free rewinds.


var level: WindowWallLevel


func before_test() -> void:
	level = WindowWallLevel.new()


func _frame_plan() -> void:
	for id in WindowWallPlan.PLAN_STUDS:
		assert_bool(level.place(WindowWallLevel.Tool.STUD, id)).is_true()


func _reach_fix() -> void:
	_frame_plan()
	level.set_roof()
	level.rewind()


func _reach_explore() -> void:
	_reach_fix()
	level.place(WindowWallLevel.Tool.BIG_BEAM, &"beam")
	level.place(WindowWallLevel.Tool.STUD, &"jack_left")
	level.place(WindowWallLevel.Tool.STUD, &"jack_right")
	level.set_roof()


func test_plan_never_mentions_the_header() -> void:
	assert_array(level.tools()).not_contains([WindowWallLevel.Tool.BIG_BEAM])
	assert_array(level.spots_for(WindowWallLevel.Tool.STUD).keys()).contains_exactly_in_any_order(
		WindowWallPlan.PLAN_STUDS
	)


func test_following_the_plan_fails_and_unlocks_lumber() -> void:
	_frame_plan()
	level.set_roof()
	assert_int(level.outcome).is_equal(WindowWallLevel.Outcome.FAILS)
	assert_int(level.phase).is_equal(WindowWallLevel.Phase.FIX)
	level.rewind()
	assert_array(level.tools()).contains([WindowWallLevel.Tool.BIG_BEAM])
	assert_array(level.spots_for(WindowWallLevel.Tool.STUD).keys()).contains([&"jack_left", &"post_48"])


func test_broken_wall_only_allows_rewind() -> void:
	_frame_plan()
	level.set_roof()
	assert_bool(level.pull(&"stud_16")).is_false()
	assert_dict(level.spots_for(WindowWallLevel.Tool.STUD)).is_empty()
	assert_bool(level.rewind()).is_true()
	assert_bool(level.roof_on).is_false()


func test_header_on_jacks_passes() -> void:
	_reach_explore()
	assert_int(level.outcome).is_equal(WindowWallLevel.Outcome.HOLDS)
	assert_int(level.phase).is_equal(WindowWallLevel.Phase.EXPLORE)


func test_jacks_are_recut_when_the_beam_goes_in_after_them(
	big: bool, test_parameters := [[true], [false]]
) -> void:
	var tool := WindowWallLevel.Tool.BIG_BEAM if big else WindowWallLevel.Tool.SMALL_BEAM
	_reach_fix()
	level.place(WindowWallLevel.Tool.STUD, &"jack_left")
	level.place(tool, &"beam")
	assert_float(level.parts[&"jack_left"].top()).is_equal_approx(level.beam().bottom(), 0.001)


func test_post_in_the_opening_blocks_the_window() -> void:
	_reach_fix()
	level.place(WindowWallLevel.Tool.STUD, &"post_48")
	level.set_roof()
	assert_int(level.outcome).is_equal(WindowWallLevel.Outcome.WINDOW_BLOCKED)
	assert_int(level.phase).is_equal(WindowWallLevel.Phase.FIX)


func test_pulling_the_header_fails_and_rewinds_for_free() -> void:
	_reach_explore()
	assert_bool(level.pull(&"beam")).is_true()
	assert_int(level.outcome).is_equal(WindowWallLevel.Outcome.FAILS)
	assert_bool(level.goal_pulled_header).is_true()
	level.rewind()
	assert_int(level.outcome).is_equal(WindowWallLevel.Outcome.HOLDS)
	assert_bool(level.goal_pulled_header).is_true()


func test_pulling_the_sill_drops_only_the_window() -> void:
	_reach_explore()
	level.pull(&"sill")
	assert_int(level.outcome).is_equal(WindowWallLevel.Outcome.WINDOW_FELL)


func test_plates_cannot_be_pulled() -> void:
	assert_bool(level.pull(&"top_plate")).is_false()
	assert_bool(level.pull(&"bottom_plate")).is_false()


func test_level_ends_after_one_piece_that_matters_and_one_that_does_not() -> void:
	_reach_explore()
	level.pull(&"beam")
	level.rewind()
	level.pull(&"stud_16")
	assert_int(level.phase).is_equal(WindowWallLevel.Phase.DONE)


func test_rewind_goes_all_the_way_back() -> void:
	_reach_explore()
	while level.rewind():
		pass
	assert_int(level.parts.size()).is_equal(WindowWallPlan.starting_parts().size())


func test_every_reachable_state_has_words() -> void:
	_reach_explore()
	for id: StringName in level.parts.keys():
		if level.pull(id):
			assert_str(WindowWallText.message(level)).is_not_empty()
			level.rewind()
