extends GdUnitTestSuite
## The rafter's notch, and clips against a storm.

const SPOTS: Array[float] = [0.75, 16.0, 32.0, 48.0, 64.0, 80.0, 95.25]


func _notch(offset: float, depth: float) -> RafterJob:
	var job := RafterJob.new()
	job.move_notch(offset, depth)
	job.cut()
	return job


func _clips(upper: int, lower: int) -> RoofClips:
	var clips := RoofClips.new(PackedFloat32Array(SPOTS))
	clips.upper = upper
	clips.lower = lower
	clips.clip_all()
	return clips


func test_a_notch_in_the_right_place_sits_flat() -> void:
	assert_int(_notch(0.0, 0.75).fit()).is_equal(RafterJob.Fit.SITS)
	assert_float(_notch(0.0, 0.875).seat()).is_equal(OfficeSizes.WALL_THICK)


func test_notches_that_are_wrong_each_fail_their_own_way() -> void:
	assert_int(_notch(5.0, 0.75).fit()).is_equal(RafterJob.Fit.MISSES_WALL)
	assert_int(_notch(0.0, 0.25).fit()).is_equal(RafterJob.Fit.PERCHED)
	assert_int(_notch(0.0, 2.0).fit()).is_equal(RafterJob.Fit.CRACKS)


func test_a_rafter_with_no_notch_cannot_be_cut() -> void:
	assert_int(_notch(0.0, 0.0).fit()).is_equal(RafterJob.Fit.UNCUT)


func test_a_cut_notch_stays_put_until_there_is_a_new_board() -> void:
	var job := _notch(5.0, 0.75)
	job.move_notch(0.0, 0.75)
	assert_float(job.offset).is_equal(5.0)
	job.take_new_board()
	job.move_notch(0.0, 0.75)
	job.cut()
	assert_bool(job.holds()).is_true()


func test_every_notch_that_can_be_cut_leaves_a_whole_rafter() -> void:
	for offset: float in [-RafterJob.FARTHEST, 0.0, RafterJob.FARTHEST]:
		for depth: float in [RafterJob.STEP, 0.75, RafterJob.MOST_CUT]:
			var outline := RafterShape.outline(offset, depth)
			assert_int(Geometry2D.triangulate_polygon(outline).size()).is_equal(
				(outline.size() - 2) * 3
			)


func test_slanted_nails_alone_lose_the_roof() -> void:
	assert_bool(RoofClips.new(PackedFloat32Array(SPOTS)).roof_lifts()).is_true()


func test_a_clip_is_only_as_strong_as_its_weaker_half() -> void:
	assert_bool(_clips(5, 1).roof_lifts()).is_true()
	assert_bool(_clips(1, 5).roof_lifts()).is_true()
	assert_bool(_clips(3, 3).roof_lifts()).is_false()
	assert_array(_clips(3, 3).storm()).is_empty()


func test_full_clips_cover_for_a_missing_neighbor() -> void:
	var clips := _clips(5, 5)
	clips.clipped[3] = false
	assert_int(clips.storm().size()).is_equal(1)
	assert_bool(clips.roof_lifts()).is_false()


func test_sparse_clips_let_go_one_after_another() -> void:
	var clips := _clips(3, 3)
	clips.clipped[3] = false
	assert_int(clips.storm().size()).is_greater(2)
	assert_bool(clips.roof_lifts()).is_true()


func test_the_end_rafters_hold_half_as_much() -> void:
	var clips := _clips(5, 5)
	assert_float(clips.pull_on(0)).is_between(clips.pull_on(3) * 0.4, clips.pull_on(3) * 0.6)
