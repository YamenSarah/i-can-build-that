extends GdUnitTestSuite
## Where nails hold, how blows land, and what the wind does about it.

var level: WindowWallLevel
var job: NailJob
var clock := 0.0


func before_test() -> void:
	level = WindowWallLevel.new()
	level.skip_to_nailing()
	level.nail_or_test()
	level.nail_or_test()
	job = level.nails
	clock = 0.0


func _hammer(pause: float, z := 0.0) -> NailJob.Hit:
	clock += pause
	return level.tap_nail(job.centers[job.current], z, clock)


func _drive(z: float) -> void:
	for blow in 4:
		_hammer(NailJob.BEAT, z)


func test_a_wall_without_nails_fails_in_the_first_gust() -> void:
	var fresh := WindowWallLevel.new()
	fresh.skip_to_nailing()
	fresh.nail_or_test()
	assert_int(fresh.nails.loose().size()).is_equal(6)
	assert_bool(fresh.can_move_on()).is_false()
	assert_int(fresh.front.outcome).is_equal(WallSite.Outcome.HOLDS)


func test_four_steady_blows_sink_a_nail() -> void:
	assert_int(_hammer(1.0)).is_equal(NailJob.Hit.STARTED)
	assert_int(_hammer(NailJob.BEAT)).is_equal(NailJob.Hit.CLEAN)
	assert_int(_hammer(NailJob.BEAT)).is_equal(NailJob.Hit.CLEAN)
	assert_int(_hammer(NailJob.BEAT)).is_equal(NailJob.Hit.SUNK)
	assert_int(job.good_nails(0)).is_equal(1)


func test_slow_blows_still_get_there() -> void:
	_hammer(1.0)
	var blows := 0
	while job.open_nail() and blows < 10:
		_hammer(3.0)
		blows += 1
	assert_int(blows).is_equal(5)
	assert_int(job.good_nails(0)).is_equal(1)


func test_rushing_bends_the_nail_and_the_next_tap_pulls_it() -> void:
	_hammer(1.0)
	assert_int(_hammer(0.1)).is_equal(NailJob.Hit.RUSHED)
	assert_int(_hammer(0.1)).is_equal(NailJob.Hit.BENT)
	assert_int(_hammer(0.5)).is_equal(NailJob.Hit.PULLED)
	assert_array(job.nails).is_empty()


func test_bad_spots_hold_nothing(
	x: float,
	z: float,
	fault: int,
	test_parameters := [
		[0.0, 1.6, NailJob.Fault.SPLIT],
		[1.2, 0.0, NailJob.Fault.MISSED_STUD],
		[0.0, 0.2, NailJob.Fault.SPLIT],
	]
) -> void:
	job.current = 1
	_drive(-0.2)
	job.has_gun = true
	level.tap_nail(job.centers[1] + x, z, clock, true)
	assert_int(job.nails[-1].fault).is_equal(fault)
	assert_int(job.good_nails(1)).is_equal(1)
	assert_int(job.streak).is_equal(0)


func test_taps_off_the_plate_do_nothing() -> void:
	assert_int(_hammer(1.0, 3.0)).is_equal(NailJob.Hit.NOWHERE)
	assert_array(job.nails).is_empty()


func test_gun_arrives_after_two_studs_and_moves_along_at_the_players_own_count() -> void:
	for stud in 2:
		assert_array(level.tools()).not_contains([WallSite.Tool.NAIL_GUN])
		_drive(-0.7)
		_drive(0.7)
		level.move_on()
	assert_array(level.tools()).contains([WallSite.Tool.NAIL_GUN])
	for stud in range(2, 6):
		assert_int(job.current).is_equal(stud)
		for z: float in [-0.7, 0.7]:
			level.tap_nail(job.centers[stud], z, clock, true)
	assert_int(job.streak).is_equal(12)
	level.nail_or_test()
	assert_dict(job.loose()).is_empty()
	assert_bool(level.can_move_on()).is_true()


func test_one_nail_is_not_enough_and_nailing_starts_again_there() -> void:
	job.has_gun = true
	for stud in 6:
		job.current = stud
		for z: float in [-0.7] if stud == 3 else [-0.7, 0.7]:
			level.tap_nail(job.centers[stud], z, clock, true)
	level.nail_or_test()
	assert_dict(job.loose()).is_equal({job.joints[3]: 1})
	assert_str(WindowWallText.message(level)).contains("one nail")
	level.nail_or_test()
	assert_int(job.current).is_equal(3)


func test_rewind_pulls_the_last_nail_and_goes_back_to_it() -> void:
	_drive(-0.7)
	level.move_on()
	level.rewind()
	assert_int(job.current).is_equal(0)
	assert_array(job.nails).is_empty()
	assert_bool(level.can_rewind()).is_false()


func test_a_missing_stud_has_no_joint_to_nail() -> void:
	var fresh := WindowWallLevel.new()
	LevelSteps.reach_explore(fresh)
	fresh.pull(&"beam")
	fresh.rewind()
	fresh.pull(&"stud_left")
	fresh.move_on()
	assert_array(fresh.nails.joints).not_contains([&"stud_left"])
	assert_int(fresh.nails.joints.size()).is_equal(5)


func test_skipping_every_stud_is_allowed_and_earns_no_gun() -> void:
	while level.move_on():
		assert_str(WindowWallText.message(level)).is_not_empty()
	assert_bool(job.is_last()).is_true()
	assert_bool(job.has_gun).is_false()
	level.nail_or_test()
	assert_int(job.loose().size()).is_equal(6)


func test_moving_on_leaves_no_half_driven_nail_behind() -> void:
	_hammer(1.0)
	level.move_on()
	assert_object(job.open_nail()).is_null()
	assert_int(_hammer(NailJob.BEAT)).is_equal(NailJob.Hit.STARTED)
	assert_int(job.nails[-1].joint).is_equal(1)
	level.nail_or_test()
	assert_array(job.nails).is_empty()
