extends GdUnitTestSuite
## Cutting boards to length and tilting walls up.


func _lift_for(job: RaiseJob, seconds: float) -> void:
	job.hold()
	_wait(job, seconds)


func _wait(job: RaiseJob, seconds: float) -> void:
	for frame in int(seconds * 60.0):
		job.step(1.0 / 60.0)


func _lift_until_plumb(job: RaiseJob) -> void:
	job.hold()
	while not job.is_plumb():
		job.step(1.0 / 60.0)
	job.let_go()


func test_a_long_board_can_be_trimmed() -> void:
	var job := CutJob.new(96.0, 78.5)
	job.move_mark(80.0)
	assert_int(job.cut()).is_equal(CutJob.Result.LONG)
	job.move_mark(78.6)
	assert_int(job.cut()).is_equal(CutJob.Result.FITS)
	assert_int(job.scrap).is_equal(0)


func test_a_short_board_is_scrap() -> void:
	var job := CutJob.new(96.0, 37.0)
	job.move_mark(34.0)
	assert_int(job.cut()).is_equal(CutJob.Result.SHORT)
	assert_float(job.error()).is_equal(-3.0)
	job.move_mark(37.0)
	assert_int(job.cut()).is_equal(CutJob.Result.SHORT)
	job.take_new_board()
	assert_float(job.board).is_equal(96.0)
	assert_int(job.scrap).is_equal(1)


func test_cutting_without_a_mark_does_nothing() -> void:
	assert_int(CutJob.new(96.0, 37.0).cut()).is_equal(CutJob.Result.UNCUT)


func test_a_side_wall_is_held_by_the_corner_it_meets() -> void:
	var job := RaiseJob.new()
	assert_bool(job.choose(&"left")).is_true()
	_lift_until_plumb(job)
	assert_array(job.standing).contains([&"left"])


func test_the_back_wall_cannot_stand_alone() -> void:
	var job := RaiseJob.new()
	job.choose(&"back")
	_lift_until_plumb(job)
	assert_bool(job.fell_alone).is_true()
	_wait(job, 3.0)
	assert_int(job.state).is_equal(RaiseJob.State.FLAT)
	assert_bool(job.add_brace()).is_true()
	_lift_until_plumb(job)
	assert_array(job.standing).contains([&"back"])


func test_letting_go_early_or_late_drops_the_wall() -> void:
	var job := RaiseJob.new()
	job.choose(&"left")
	_lift_for(job, 1.0)
	job.let_go()
	assert_int(job.state).is_equal(RaiseJob.State.SINKING)
	_lift_for(job, 10.0)
	assert_bool(job.went_over).is_true()
	assert_array(job.standing).not_contains([&"left"])


func test_there_is_time_to_let_go_when_it_is_upright() -> void:
	var seconds := RaiseJob.PLUMB * 2.0 / RaiseJob.CAREFUL_SPEED
	assert_float(seconds).is_greater(0.4)


func test_every_wall_can_go_up_in_the_sensible_order() -> void:
	var job := RaiseJob.new()
	for id: StringName in [&"left", &"back", &"right"]:
		job.choose(id)
		_lift_until_plumb(job)
	assert_bool(job.is_done()).is_true()
