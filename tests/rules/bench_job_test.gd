extends GdUnitTestSuite
## The first job, played without a screen.

var job: BenchJob


func before_test() -> void:
	job = BenchJob.new()


func _build() -> void:
	job.look(BenchJob.ENOUGH_TURN)
	for id in BenchJob.PIECES:
		job.place(id)


func _reach_pulling() -> void:
	_build()
	job.set_toolbox()
	job.show_weight()


func test_looking_around_takes_more_than_a_nudge() -> void:
	job.look(0.1)
	assert_int(job.step).is_equal(BenchJob.Step.LOOK)
	job.look(-0.4)
	assert_int(job.step).is_equal(BenchJob.Step.BUILD)


func test_the_top_and_shelf_wait_for_both_pairs_of_legs() -> void:
	job.look(1.0)
	assert_bool(job.place(BenchJob.TOP)).is_false()
	job.place(BenchJob.LEFT_LEGS)
	assert_array(job.spots()).contains_exactly([BenchJob.RIGHT_LEGS])
	job.place(BenchJob.RIGHT_LEGS)
	assert_array(job.spots()).contains_exactly([BenchJob.TOP, BenchJob.SHELF])


func test_the_legs_share_the_toolbox() -> void:
	_build()
	assert_float(job.carried_by(BenchJob.LEFT_LEGS)).is_equal(0.0)
	job.set_toolbox()
	assert_float(job.carried_by(BenchJob.LEFT_LEGS)).is_equal(40.0)
	assert_float(job.carried_by(BenchJob.SHELF)).is_equal(0.0)


func test_pulling_the_shelf_changes_nothing() -> void:
	_reach_pulling()
	assert_bool(job.pull(BenchJob.SHELF)).is_true()
	assert_bool(job.has_fallen()).is_false()
	assert_int(job.step).is_equal(BenchJob.Step.PULL)
	job.rewind()
	assert_int(job.step).is_equal(BenchJob.Step.PULL)


func test_pulling_what_carries_weight_drops_it_and_rewind_finishes(
	id: StringName,
	test_parameters := [[BenchJob.TOP], [BenchJob.LEFT_LEGS], [BenchJob.RIGHT_LEGS]]
) -> void:
	_reach_pulling()
	job.pull(BenchJob.SHELF)
	job.pull(id)
	assert_bool(job.has_fallen()).is_true()
	assert_bool(job.pull(BenchJob.TOP)).is_false()
	job.rewind()
	assert_bool(job.has_fallen()).is_false()
	assert_int(job.step).is_equal(BenchJob.Step.DONE)
