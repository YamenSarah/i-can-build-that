extends GdUnitTestSuite
## Joists, foam, glue and screws, and what a walk across the floor finds.

var level: FloorLevel


func before_test() -> void:
	level = FloorLevel.new()


func _test_floor() -> void:
	level.test()
	level.show_result()


func test_the_counts_come_from_the_plan() -> void:
	var plan := FloorPlan.new()
	assert_int(plan.joist_count()).is_equal(7)
	assert_int(plan.sheets().size()).is_equal(2)
	assert_float(plan.sheets()[1].size.y).is_equal_approx(39.5, 0.01)
	assert_int(FloorPlan.new(144.0, 84.0).joist_count()).is_equal(10)


func test_a_careful_floor_passes() -> void:
	BaseFloorSteps.finish_floor(level)
	assert_int(level.step).is_equal(FloorLevel.Step.PASSED)
	assert_bool(level.can_move_on()).is_true()
	assert_bool(level.facts().glued).is_true()


func test_one_nail_lets_the_joists_twist_and_rewinding_goes_back_to_nailing() -> void:
	BaseFloorSteps.nail_joist(level, 1)
	BaseFloorSteps.fill_floor(level)
	BaseFloorSteps.glue_joists(level)
	level.move_on()
	BaseFloorSteps.screw_joist(level)
	_test_floor()
	assert_int(level.fault).is_equal(FloorLevel.Fault.LOOSE)
	level.rewind()
	assert_int(level.step).is_equal(FloorLevel.Step.NAIL)
	var clock := 100.0
	for y: float in [0.0, 1.6]:
		for blow in 4:
			clock += NailJob.BEAT
			level.tap_nail(level.nails.centers[0], y, clock)
	# The rest of the work is still there.
	for count in 3:
		level.move_on()
	_test_floor()
	assert_int(level.step).is_equal(FloorLevel.Step.PASSED)


func test_a_missing_joist_bounces_eight_times_as_far() -> void:
	BaseFloorSteps.nail_joist(level)
	BaseFloorSteps.fill_floor(level, [3])
	BaseFloorSteps.glue_joists(level)
	level.move_on()
	BaseFloorSteps.screw_joist(level)
	_test_floor()
	assert_int(level.fault).is_equal(FloorLevel.Fault.BOUNCES)
	assert_float(level.dips[3] / level.dips[1]).is_equal_approx(8.0, 0.1)
	level.rewind()
	assert_array(level.spots_for(&"joist")).is_equal([3])


func test_foam_left_out_is_sealed_in_and_found_later() -> void:
	BaseFloorSteps.nail_joist(level)
	BaseFloorSteps.fill_floor(level, [], false)
	BaseFloorSteps.glue_joists(level)
	level.move_on()
	BaseFloorSteps.screw_joist(level)
	_test_floor()
	assert_int(level.fault).is_equal(FloorLevel.Fault.COLD)


func test_screws_without_glue_creak() -> void:
	BaseFloorSteps.nail_joist(level)
	BaseFloorSteps.fill_floor(level)
	level.move_on()
	BaseFloorSteps.screw_joist(level)
	_test_floor()
	assert_int(level.fault).is_equal(FloorLevel.Fault.CREAKS)
	level.rewind()
	assert_int(level.step).is_equal(FloorLevel.Step.GLUE)


func test_screws_too_far_apart_creak() -> void:
	BaseFloorSteps.nail_joist(level)
	BaseFloorSteps.fill_floor(level)
	BaseFloorSteps.glue_joists(level)
	level.move_on()
	BaseFloorSteps.screw_joist(level, [5.0, 42.0])
	_test_floor()
	assert_int(level.fault).is_equal(FloorLevel.Fault.CREAKS)
	level.rewind()
	assert_int(level.step).is_equal(FloorLevel.Step.SCREW)


func test_when_to_let_go_of_a_screw(
	seconds: float,
	expected: int,
	test_parameters := [
		[0.5, ScrewJob.Result.PROUD],
		[1.0, ScrewJob.Result.FLUSH],
		[1.4, ScrewJob.Result.TOO_DEEP],
	]
) -> void:
	_reach_screws()
	BaseFloorSteps.drive(level, Vector2(0.0, -10.0), seconds)
	assert_int(level.last_screw).is_equal(expected)


func test_a_proud_screw_can_be_driven_home_and_a_missed_joist_holds_nothing() -> void:
	_reach_screws()
	BaseFloorSteps.drive(level, Vector2(0.0, -10.0), 0.6)
	BaseFloorSteps.drive(level, Vector2(0.3, -10.5), 0.4)
	assert_int(level.screws.screws.size()).is_equal(1)
	assert_int(level.last_screw).is_equal(ScrewJob.Result.FLUSH)
	BaseFloorSteps.drive(level, Vector2(8.0, -10.0), 1.0)
	assert_int(level.last_screw).is_equal(ScrewJob.Result.MISSED_JOIST)


func test_pulling_a_joist_takes_its_foam_and_rewind_returns_both() -> void:
	BaseFloorSteps.nail_joist(level)
	for index in 7:
		level.place_joist(index)
	for index in 6:
		level.place_foam(index)
	level.pull_joist(2)
	assert_int(level.foam.count(true)).is_equal(4)
	level.rewind()
	assert_int(level.foam.count(true)).is_equal(6)
	assert_bool(level.joists[2]).is_true()


func test_pulling_a_joist_from_the_finished_floor_shows_what_it_did() -> void:
	BaseFloorSteps.finish_floor(level)
	assert_bool(level.can_test()).is_false()
	level.pull_joist(3)
	_test_floor()
	assert_int(level.fault).is_equal(FloorLevel.Fault.BOUNCES)
	level.rewind()
	assert_int(level.step).is_equal(FloorLevel.Step.PASSED)
	assert_bool(level.joists.has(false)).is_false()
	assert_bool(level.has_pulled_one).is_true()


func test_a_floor_without_its_end_joist_bounces_too() -> void:
	BaseFloorSteps.finish_floor(level)
	level.pull_joist(0)
	_test_floor()
	assert_int(level.fault).is_equal(FloorLevel.Fault.BOUNCES)


func test_two_nails_are_not_enough() -> void:
	BaseFloorSteps.nail_joist(level, 2)
	BaseFloorSteps.fill_floor(level)
	BaseFloorSteps.glue_joists(level)
	level.move_on()
	BaseFloorSteps.screw_joist(level)
	_test_floor()
	assert_int(level.fault).is_equal(FloorLevel.Fault.LOOSE)


func test_rewind_takes_back_the_last_drive_even_on_an_older_screw() -> void:
	_reach_screws()
	BaseFloorSteps.drive(level, Vector2(0.0, -10.0), 0.6)
	BaseFloorSteps.drive(level, Vector2(0.0, -20.0), 1.0)
	BaseFloorSteps.drive(level, Vector2(0.0, -10.0), 0.9)
	assert_int(level.last_screw).is_equal(ScrewJob.Result.TOO_DEEP)
	level.rewind()
	assert_int(level.screws.screws.size()).is_equal(2)
	assert_int(level.screws.screws[0].result()).is_equal(ScrewJob.Result.PROUD)
	assert_int(level.screws.screws[1].result()).is_equal(ScrewJob.Result.FLUSH)


func test_the_crew_copies_the_best_spread_joist() -> void:
	_reach_screws()
	for inches: float in [5.0, 8.0, 11.0, 14.0]:
		BaseFloorSteps.drive(level, Vector2(level.plan.joist_xs()[0], 1.75 - inches), 1.0)
	for inches: float in [5.0, 17.0, 29.0, 42.0]:
		BaseFloorSteps.drive(level, Vector2(0.0, 1.75 - inches), 1.0)
	assert_int(level.screws.best_joist()).is_equal(3)
	assert_bool(level.is_screw_gap_wide()).is_false()


func test_rewinding_everything_returns_to_the_first_joist() -> void:
	level.place_joist(0)
	level.tap_nail(level.nails.centers[0], 0.0, 1.0)
	level.rewind()
	level.rewind()
	assert_int(level.step).is_equal(FloorLevel.Step.FIRST)
	assert_bool(level.joists[0]).is_false()


func _reach_screws() -> void:
	BaseFloorSteps.nail_joist(level)
	BaseFloorSteps.fill_floor(level)
	level.move_on()
