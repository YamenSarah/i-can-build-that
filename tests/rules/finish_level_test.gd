extends GdUnitTestSuite
## Plays the finishing stage without graphics.

const Phase := FinishLevel.Phase
const Item := Furnishing.Item


func _roll_everything(level: FinishLevel) -> void:
	for column in 12:
		var x := 4.0 + column * 8.0
		level.wall.dip()
		level.roll(Vector2(x, 2), Vector2(x, 76))


func _lay_straight(level: FinishLevel) -> void:
	level.slide_row(false, FloorJob.CHALK_LINE)
	level.slide_row(true, FloorJob.CHALK_LINE)
	level.lay_floor()


func test_a_whole_finish() -> void:
	var level := FinishLevel.new()
	_roll_everything(level)
	assert_bool(level.call_painters()).is_true()
	assert_bool(level.can_move_on()).is_false()
	_lay_straight(level)
	assert_int(level.floor_job.result()).is_equal(FloorJob.Result.GOOD)
	assert_array(level.drips).is_empty()
	assert_bool(level.move_on()).is_true()
	for piece in FinishLevel.TRIM:
		level.put_up(piece)
	assert_bool(level.move_on()).is_true()
	assert_bool(level.place(Item.DESK, Vector2(30, 5))).is_true()
	assert_bool(level.place(Item.CHAIR, Vector2(30, 40))).is_true()
	assert_bool(level.can_move_on()).is_false()
	assert_bool(level.place(Item.LAMP, Vector2(64, 6))).is_true()
	assert_bool(level.lamp_is_lit()).is_true()
	level.move_on()
	assert_int(level.phase).is_equal(Phase.DONE)


func test_a_roller_runs_dry_until_it_is_dipped_again() -> void:
	var wall := PaintWall.new()
	for pass_number in 4:
		wall.roll(Vector2(10, 2), Vector2(10, 76))
	assert_float(wall.paint_left).is_equal(0.0)
	assert_bool(wall.roll(Vector2(50, 2), Vector2(50, 76))).is_false()
	wall.dip()
	assert_bool(wall.roll(Vector2(50, 2), Vector2(50, 76))).is_true()


func test_painting_first_keeps_the_floor_clean_and_painting_last_drips() -> void:
	var level := FinishLevel.new()
	_lay_straight(level)
	_roll_everything(level)
	assert_array(level.drips).is_not_empty()
	var drip := level.drips[0]
	assert_bool(level.wipe(drip)).is_true()
	assert_array(level.drips).not_contains([drip])


func test_bumps_show_through_paint_unless_filled_first() -> void:
	var wall := PaintWall.new([Vector2(20, 40), Vector2(50, 40)] as Array[Vector2])
	assert_bool(wall.fill(Vector2(18, 40), Vector2(24, 40))).is_true()
	wall.roll(Vector2(20, 20), Vector2(20, 60))
	assert_array(wall.showing).is_empty()
	wall.roll(Vector2(50, 20), Vector2(50, 60))
	assert_array(wall.showing).contains_exactly([Vector2(50, 40)])


func test_fixing_a_bump_after_painting_takes_the_paint_off() -> void:
	var level := FinishLevel.new([Vector2(50, 40)] as Array[Vector2])
	_roll_everything(level)
	var covered := level.wall.covered()
	level.fill(Vector2(50, 40), Vector2(50, 41))
	assert_array(level.wall.showing).is_empty()
	assert_float(level.wall.covered()).is_less(covered)


func test_rough_spots_come_from_screws_and_patches() -> void:
	var spots := PaintWall.rough_spots([[16.5, 30.0]], [2.0])
	assert_array(spots).contains([Vector2(16.5, 30.0)])
	assert_int(spots.size()).is_equal(11)


func test_following_the_crooked_wall_makes_a_crooked_floor() -> void:
	var job := FloorJob.new()
	assert_int(job.result()).is_equal(FloorJob.Result.NOT_LAID)
	assert_int(job.outcome()).is_equal(FloorJob.Result.CROOKED)
	job.slide(false, 1.1)
	job.slide(true, 1.4)
	assert_float(job.left).is_equal_approx(FloorJob.CHALK_LINE, 0.001)
	assert_int(job.outcome()).is_equal(FloorJob.Result.GOOD)


func test_a_floor_needs_room_to_swell_but_not_more_than_trim_hides() -> void:
	var job := FloorJob.new()
	job.left = 1.0
	assert_int(job.outcome()).is_equal(FloorJob.Result.TIGHT)
	job.left = 3.0
	job.right = 3.0
	assert_int(job.outcome()).is_equal(FloorJob.Result.WIDE)


func test_a_laid_floor_can_be_lifted_and_tried_again() -> void:
	var level := FinishLevel.new()
	level.lay_floor()
	assert_bool(level.slide_row(false, 1.25)).is_false()
	assert_bool(level.lift_floor()).is_true()
	assert_bool(level.slide_row(false, 1.25)).is_true()


func test_furniture_keeps_out_of_walls_the_doorway_and_itself() -> void:
	var room := Furnishing.new()
	assert_int(room.place(Item.DESK, Vector2(0, 0))).is_equal(Furnishing.Refusal.NONE)
	var desk := room.area_of(Item.DESK, room.placed[Item.DESK])
	assert_bool(Furnishing.ROOM.encloses(desk)).is_true()
	assert_int(room.place(Item.CHAIR, desk.get_center())).is_equal(Furnishing.Refusal.NO_ROOM)
	assert_int(room.place(Item.PLANT, Vector2(85, 70))).is_equal(Furnishing.Refusal.NO_ROOM)
	assert_int(room.place(Item.RUG, desk.get_center())).is_equal(Furnishing.Refusal.NONE)


func test_things_turn_their_back_to_the_nearest_wall() -> void:
	var room := Furnishing.new()
	room.place(Item.SHELF, Vector2(3, 40))
	assert_int(room.placed[Item.SHELF].turns).is_equal(1)
	room.place(Item.SHELF, Vector2(40, 3))
	assert_int(room.placed[Item.SHELF].turns).is_equal(0)


func test_a_lamp_needs_a_live_outlet_within_reach() -> void:
	var level := FinishLevel.new([] as Array[Vector2], false)
	level.furnishing.place(Item.LAMP, Vector2(60, 5))
	assert_bool(level.lamp_is_lit()).is_false()
	level.outlet_works = true
	assert_bool(level.lamp_is_lit()).is_true()
	level.furnishing.place(Item.LAMP, Vector2(5, 78))
	assert_bool(level.furnishing.cord_reaches()).is_false()


func test_a_bump_fixed_after_the_crew_painted_needs_another_coat() -> void:
	var level := FinishLevel.new([Vector2(50, 40)] as Array[Vector2])
	_roll_everything(level)
	level.call_painters()
	level.fill(Vector2(50, 40), Vector2(50, 41))
	assert_bool(level.painted).is_false()
	assert_bool(level.can_call_painters()).is_true()


func test_filling_bare_wall_leaves_the_paint_beside_it_alone() -> void:
	var wall := PaintWall.new([Vector2(50, 40)] as Array[Vector2])
	wall.roll(Vector2(42, 20), Vector2(42, 60))
	var before := wall.covered()
	wall.fill(Vector2(50, 40), Vector2(51, 40))
	assert_array(wall.bumps).is_empty()
	assert_float(wall.covered()).is_equal(before)
