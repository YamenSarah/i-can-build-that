extends GdUnitTestSuite
## The roof stage, played without a screen.

var level: RoofLevel


func before_test() -> void:
	level = RoofLevel.new()


func _cut(offset: float, depth: float) -> void:
	level.move_notch(offset, depth)
	level.act()


func _to_clip() -> void:
	_cut(0.0, 0.75)
	level.move_on()
	level.act()
	level.act()
	level.move_on()


func _nail(upper: int, lower: int) -> void:
	for index in upper:
		level.tap_hole(index)
	for index in lower:
		level.tap_hole(RoofClips.HOLES + index)
	level.move_on()
	level.act()


func test_the_whole_stage_can_be_played() -> void:
	_to_clip()
	assert_int(level.phase).is_equal(RoofLevel.Phase.CLIP)
	_nail(5, 5)
	assert_int(level.phase).is_equal(RoofLevel.Phase.EXPLORE)
	level.pull_clip(3)
	level.act()
	assert_bool(level.lifted).is_false()
	assert_bool(level.move_on()).is_true()
	level.trace(&"stud")
	assert_int(level.traced).is_equal(0)
	for piece in RoofLevel.CHAIN:
		level.trace(piece)
	assert_int(level.phase).is_equal(RoofLevel.Phase.DONE)


func test_a_bad_pattern_can_be_copied_and_every_rafter_fails() -> void:
	_cut(5.0, 0.75)
	assert_bool(level.move_on()).is_true()
	assert_str(RoofText.message(level)).contains("all seven fail")
	level.act()
	assert_int(level.phase).is_equal(RoofLevel.Phase.NOTCH)
	assert_bool(level.job.is_cut).is_false()


func test_trying_a_bad_rafter_stops_it_being_copied() -> void:
	_cut(0.0, 2.5)
	level.act()
	assert_bool(level.can_move_on()).is_false()
	assert_str(RoofText.message(level)).contains("split")


func test_nails_in_one_half_do_not_tie_the_roof_down() -> void:
	_to_clip()
	_nail(5, 0)
	assert_bool(level.lifted).is_true()
	assert_str(RoofText.message(level)).contains("one half")
	level.move_on()
	_nail(0, 5)
	assert_int(level.phase).is_equal(RoofLevel.Phase.EXPLORE)


func test_a_roof_with_few_nails_unzips_when_a_clip_is_gone() -> void:
	_to_clip()
	_nail(3, 3)
	level.pull_clip(3)
	level.act()
	assert_bool(level.lifted).is_true()
	level.rewind()
	assert_bool(level.can_call_storm()).is_true()


func test_sizes_read_like_a_tape_measure() -> void:
	assert_str(RoofText.eighths(0.75)).is_equal("3/4")
	assert_str(RoofText.eighths(1.5)).is_equal("1 1/2")
	assert_str(RoofText.eighths(3.0)).is_equal("3")
