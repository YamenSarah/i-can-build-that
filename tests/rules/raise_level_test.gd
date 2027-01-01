extends GdUnitTestSuite
## The second half of the walls stage, played without a screen.

var level: RaiseLevel


func before_test() -> void:
	level = RaiseLevel.new()


func _cut_to(length: float) -> void:
	level.move_mark(length)
	level.cut()


func _raise(wall: StringName) -> void:
	level.choose(wall)
	level.hold()
	while level.raising.state == RaiseJob.State.LIFTING and not level.raising.is_plumb():
		level.step(1.0 / 60.0)
	level.let_go()


func _settle() -> void:
	for frame in 240:
		level.step(1.0 / 60.0)


func test_the_whole_part_can_be_played() -> void:
	_cut_to(78.5)
	assert_bool(level.move_on()).is_true()
	_cut_to(37.0)
	assert_bool(level.move_on()).is_true()
	for wall: StringName in [&"left", &"right", &"back"]:
		_raise(wall)
	assert_int(level.phase).is_equal(RaiseLevel.Phase.DOORWAY)
	level.cut_doorway()
	assert_int(level.phase).is_equal(RaiseLevel.Phase.DONE)
	assert_int(RaiseText.notes(level).size()).is_equal(3)


func test_forgetting_the_plate_makes_the_stud_too_long() -> void:
	_cut_to(80.0)
	assert_bool(level.can_move_on()).is_false()
	assert_str(RaiseText.message(level)).contains("1 1/2 inches too long")
	level.cut()
	assert_bool(level.is_at_bench()).is_true()
	_cut_to(78.5)
	assert_bool(level.can_move_on()).is_true()


func test_forgetting_the_jack_studs_makes_the_header_too_short() -> void:
	_cut_to(78.5)
	level.move_on()
	_cut_to(34.0)
	assert_str(RaiseText.message(level)).contains("3 inches short")
	assert_str(RaiseText.main_button(level)).is_equal("New board")
	level.cut()
	assert_float(level.cutting.board).is_equal(60.0)


func test_the_back_wall_needs_a_brace_if_it_goes_first() -> void:
	_cut_to(78.5)
	level.move_on()
	_cut_to(37.0)
	level.move_on()
	_raise(&"back")
	_settle()
	assert_str(RaiseText.message(level)).contains("nothing to lean on")
	level.brace()
	_raise(&"back")
	assert_array(level.raising.standing).contains([&"back"])
