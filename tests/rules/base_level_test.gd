extends GdUnitTestSuite
## Raking, packing and measuring the gravel, and what a rainy year does to it.

var level: BaseLevel


func before_test() -> void:
	level = BaseLevel.new()


func test_the_truck_leaves_it_far_from_level() -> void:
	assert_float(absf(level.pad.rise(level.pad.area.get_center(), true))).is_greater(1.0)
	assert_float(level.pad.roughness()).is_greater(0.5)


func test_raking_never_makes_or_loses_gravel() -> void:
	BaseFloorSteps.rake_flat(level, 1)
	var total := 0.0
	for height in level.pad.heights:
		total += height
	assert_float(total).is_equal_approx(0.0, 0.05)
	assert_float(level.pad.load).is_equal(0.0)


func test_a_few_passes_make_it_level_both_ways() -> void:
	BaseFloorSteps.rake_flat(level)
	var middle := level.pad.area.get_center()
	for along_x: bool in [true, false]:
		assert_bool(BaseLevel.reads_level(level.pad.rise(middle, along_x))).is_true()


func test_the_bubble_floats_to_the_high_side() -> void:
	# The heaps are on the left.
	level.lay_level(level.pad.area.get_center())
	assert_bool(level.reading.along_x).is_true()
	assert_float(BaseLevel.bubble(level.reading.rise)).is_less(0.0)
	assert_str(BaseText.message(level, &"level")).contains("The left is about")


func test_laying_the_level_again_turns_it_and_raking_makes_it_out_of_date() -> void:
	var middle := level.pad.area.get_center()
	level.lay_level(middle)
	level.lay_level(middle)
	assert_bool(level.reading.along_x).is_false()
	assert_bool(level.checked_across and level.checked_deep).is_true()
	level.start_rake(middle)
	level.move_rake(middle + Vector2(20, 0))
	level.end_rake()
	assert_object(level.reading).is_null()
	assert_bool(level.checked_across or level.checked_deep).is_false()


func test_a_flat_packed_base_passes() -> void:
	BaseFloorSteps.finish_base(level)
	assert_int(level.step).is_equal(BaseLevel.Step.PASSED)
	assert_float(level.facts().out_of_level).is_less(BaseLevel.SWINGS_AT)


func test_heaps_left_alone_make_the_door_swing() -> void:
	BaseFloorSteps.pack_all(level)
	BaseFloorSteps.set_skids(level)
	level.test()
	assert_int(level.fault).is_equal(BaseLevel.Fault.TILTED)


func test_loose_gravel_sinks_unevenly_even_when_it_was_level() -> void:
	BaseFloorSteps.rake_flat(level)
	BaseFloorSteps.set_skids(level)
	level.test()
	level.show_result()
	assert_int(level.fault).is_equal(BaseLevel.Fault.SETTLED)
	# Rewinding gives back the gravel from before the rain, with the skids off it.
	level.rewind()
	assert_int(level.step).is_equal(BaseLevel.Step.BUILD)
	assert_int(level.skids_set()).is_equal(0)
	assert_bool(level.can_use(&"rake")).is_true()
	BaseFloorSteps.pack_all(level)
	BaseFloorSteps.set_skids(level)
	level.test()
	assert_int(level.fault).is_equal(BaseLevel.Fault.NONE)


func test_rewinding_past_a_failed_test_never_brings_skids_back() -> void:
	BaseFloorSteps.rake_flat(level, 1)
	BaseFloorSteps.set_skids(level)
	level.test()
	level.show_result()
	while level.rewind():
		assert_int(level.skids_set()).is_equal(0)
	assert_bool(level.can_use(&"rake")).is_true()


func test_a_tap_with_the_rake_leaves_nothing_to_rewind() -> void:
	level.start_rake(Vector2.ZERO)
	level.end_rake()
	assert_bool(level.can_rewind()).is_false()


func test_gravel_dropped_on_a_packed_patch_is_loose() -> void:
	BaseFloorSteps.pack_all(level)
	var spot := level.pad.area.get_center() + Vector2(8, 8)
	level.pad.load = 40.0
	level.pad.drop_load(spot)
	assert_bool(level.pad.packed[level.pad.patch_at(spot)]).is_false()


func test_raking_packed_gravel_loosens_it() -> void:
	BaseFloorSteps.pack_all(level)
	BaseFloorSteps.rake_flat(level, 1)
	assert_int(level.pad.patches_packed()).is_less(level.pad.packed.size())


func test_the_gravel_cannot_be_reached_under_a_skid() -> void:
	level.place_skid(0)
	assert_bool(level.start_rake(Vector2.ZERO)).is_false()
	assert_bool(level.can_test()).is_false()
	level.pull_skid(0)
	assert_bool(level.can_use(&"rake")).is_true()


func test_rewind_takes_back_one_stroke() -> void:
	var before := level.pad.heights.duplicate()
	BaseFloorSteps.rake_flat(level, 1)
	while level.rewind():
		pass
	assert_array(level.pad.heights).is_equal(before)


func test_lengths_are_said_the_way_a_tape_measure_reads(
	amount: float,
	expected: String,
	test_parameters := [[0.05, "a hair"], [0.5, "1/2 inch"], [1.0, "1 inch"], [2.3, "2 1/4 inches"]]
) -> void:
	assert_str(BaseText.inches(amount)).is_equal(expected)
