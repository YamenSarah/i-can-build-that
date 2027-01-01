extends GdUnitTestSuite
## The bracing stage, played without a screen.

var level: BracingLevel


func before_test() -> void:
	level = BracingLevel.new()


func _nail_every(gap: float) -> void:
	level.test()
	level.move_on()
	level.tap_nail(40.0)
	level.tap_nail(40.0 + gap)
	level.move_on()


func test_the_whole_stage_can_be_played() -> void:
	_nail_every(6.0)
	level.test()
	assert_int(level.phase).is_equal(BracingLevel.Phase.EXPLORE)
	level.pull(&"back_1")
	level.test()
	level.rewind()
	level.pull(&"front_2")
	level.test()
	assert_bool(level.is_folded()).is_true()
	assert_bool(level.move_on()).is_true()
	assert_int(level.site.panels.size()).is_equal(level.site.spots.size())
	level.answer(&"front")
	assert_int(level.phase).is_equal(BracingLevel.Phase.ASK)
	level.answer(&"left")
	assert_int(level.phase).is_equal(BracingLevel.Phase.DONE)


func test_the_stage_opens_with_bare_walls_folding() -> void:
	assert_bool(level.can_move_on()).is_false()
	level.test()
	assert_bool(level.is_folded()).is_true()
	assert_bool(level.can_move_on()).is_true()


func test_sparse_nails_fold_until_there_are_enough() -> void:
	_nail_every(20.0)
	level.test()
	assert_str(BracingText.message(level)).contains("front wall")
	while level.can_tighten():
		level.tighten()
		level.test()
	assert_int(level.phase).is_equal(BracingLevel.Phase.EXPLORE)


func test_a_braced_office_asks_for_a_panel_to_come_off() -> void:
	_nail_every(6.0)
	level.test()
	assert_str(BracingText.message(level)).contains("Tap a panel")
	level.pull(&"back_1")
	level.test()
	assert_str(BracingText.message(level)).contains("Still standing")


func test_a_folded_wall_has_to_be_rewound_first() -> void:
	_nail_every(6.0)
	level.test()
	level.pull(&"front_1")
	level.test()
	level.pull(&"back_1")
	assert_array(level.site.panels).contains([&"back_1"])
	level.rewind()
	assert_bool(level.is_folded()).is_false()
