extends GdUnitTestSuite
## The level's rules: what is allowed, what each attempt leads to, and free rewinds.

var level: WindowWallLevel


func before_test() -> void:
	level = WindowWallLevel.new()


func test_plan_never_mentions_the_header() -> void:
	assert_array(level.tools()).not_contains([WallSite.Tool.BIG_BEAM])
	assert_array(level.spots_for(WallSite.Tool.STUD).keys()).contains_exactly_in_any_order(
		WallPlan.front().plan_studs
	)


func test_following_the_plan_fails_and_unlocks_lumber() -> void:
	LevelSteps.frame_plan(level)
	level.set_roof()
	assert_int(level.site().outcome).is_equal(WallSite.Outcome.FAILS)
	assert_int(level.phase).is_equal(WindowWallLevel.Phase.FIX)
	level.rewind()
	assert_array(level.tools()).contains([WallSite.Tool.BIG_BEAM])
	assert_array(level.spots_for(WallSite.Tool.STUD).keys()).contains([&"jack_left", &"post_2"])


func test_broken_wall_only_allows_rewind() -> void:
	LevelSteps.frame_plan(level)
	level.set_roof()
	assert_bool(level.pull(&"stud_left")).is_false()
	assert_dict(level.spots_for(WallSite.Tool.STUD)).is_empty()
	assert_bool(level.rewind()).is_true()
	assert_bool(level.site().roof_on).is_false()


func test_header_on_jacks_passes() -> void:
	LevelSteps.reach_explore(level)
	assert_int(level.site().outcome).is_equal(WallSite.Outcome.HOLDS)
	assert_int(level.phase).is_equal(WindowWallLevel.Phase.EXPLORE)


func test_jacks_are_recut_when_the_beam_goes_in_after_them(
	big: bool, test_parameters := [[true], [false]]
) -> void:
	var tool := WallSite.Tool.BIG_BEAM if big else WallSite.Tool.SMALL_BEAM
	LevelSteps.reach_fix(level)
	level.place(WallSite.Tool.STUD, &"jack_left")
	level.place(tool, &"beam")
	assert_float(level.site().parts[&"jack_left"].top()).is_equal_approx(
		level.site().beam().bottom(), 0.001
	)


func test_post_in_the_opening_blocks_the_window() -> void:
	LevelSteps.reach_fix(level)
	level.place(WallSite.Tool.STUD, &"post_2")
	level.set_roof()
	assert_int(level.site().outcome).is_equal(WallSite.Outcome.WINDOW_BLOCKED)
	assert_int(level.phase).is_equal(WindowWallLevel.Phase.FIX)


func test_pulling_the_header_fails_and_rewinds_for_free() -> void:
	LevelSteps.reach_explore(level)
	assert_bool(level.pull(&"beam")).is_true()
	assert_int(level.site().outcome).is_equal(WallSite.Outcome.FAILS)
	assert_bool(level.goal_pulled_header).is_true()
	level.rewind()
	assert_int(level.site().outcome).is_equal(WallSite.Outcome.HOLDS)
	assert_bool(level.goal_pulled_header).is_true()


func test_pulling_the_sill_drops_only_the_window() -> void:
	LevelSteps.reach_explore(level)
	level.pull(&"sill")
	assert_int(level.site().outcome).is_equal(WallSite.Outcome.WINDOW_FELL)


func test_plates_cannot_be_pulled() -> void:
	assert_bool(level.pull(&"top_plate")).is_false()
	assert_bool(level.pull(&"bottom_plate")).is_false()


func test_moving_on_needs_one_piece_that_matters_and_one_that_does_not() -> void:
	LevelSteps.reach_explore(level)
	level.pull(&"beam")
	assert_bool(level.can_move_on()).is_false()
	level.rewind()
	level.pull(&"stud_left")
	assert_bool(level.can_move_on()).is_true()


func test_rewind_goes_all_the_way_back() -> void:
	LevelSteps.reach_explore(level)
	while level.rewind():
		pass
	assert_int(level.site().parts.size()).is_equal(WallPlan.front().starting_parts().size())


func test_every_reachable_state_has_words() -> void:
	LevelSteps.reach_explore(level)
	for id: StringName in level.site().parts.keys():
		if level.pull(id):
			assert_str(WindowWallText.message(level)).is_not_empty()
			level.rewind()
