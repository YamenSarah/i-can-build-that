extends GdUnitTestSuite
## Plays the close up stage without graphics.

const Tool := CloseUpLevel.Tool
const Phase := CloseUpLevel.Phase
const Result := PanelScrews.Result

const PLAIN := 5
const CABLE := 1


func _level(office := OpenOffice.sound()) -> CloseUpLevel:
	return CloseUpLevel.new(office)


func _insulate(level: CloseUpLevel, plain_cut := 1.5, split := true) -> void:
	level.unroll(PLAIN, plain_cut)
	level.unroll(CABLE, 1.5)
	if split:
		level.split(CABLE)
	level.move_on()


func _seal_all(level: CloseUpLevel) -> void:
	for gap in level.shell.gaps:
		for point in gap.points:
			level.seal(gap.wall, point, point)


func _screw(level: CloseUpLevel, stud: int, height: float, seconds := 0.9) -> Result:
	level.start_screw(Vector2(RoomPlan.stud(stud), height))
	return level.finish_screw(seconds)


func _close(level: CloseUpLevel, seconds := 0.9) -> void:
	while level.phase != Phase.PANEL:
		level.move_on()
	for spot: Array in [[1, 10.0], [1, 40.0], [2, 10.0], [2, 40.0]]:
		_screw(level, spot[0], spot[1], seconds)
	level.move_on()


func test_careful_work_keeps_the_office_warm() -> void:
	var level := _level()
	_insulate(level)
	level.move_on()
	_seal_all(level)
	_close(level)
	assert_int(level.phase).is_equal(Phase.WINTER)
	assert_float(level.temperature).is_equal(OfficeShell.WARM)
	assert_int(level.troubles()).is_equal(0)
	assert_bool(level.has_power()).is_true()
	level.move_on()
	assert_int(level.phase).is_equal(Phase.DONE)


func test_a_strip_cut_short_leaves_a_gap_and_one_too_long_gets_squashed() -> void:
	var batt := Batt.new(false)
	batt.fill(12.0)
	assert_int(batt.fit()).is_equal(Batt.Fit.SHORT)
	batt.fill(-5.0)
	assert_int(batt.fit()).is_equal(Batt.Fit.SQUASHED)
	batt.fill(2.5)
	assert_int(batt.fit()).is_equal(Batt.Fit.SNUG)
	assert_float(batt.leak()).is_equal(0.0)


func test_a_bigger_gap_leaks_more_and_an_empty_bay_leaks_most() -> void:
	var batt := Batt.new(false)
	assert_float(batt.leak()).is_equal(1.0)
	batt.fill(8.0)
	var small := batt.leak()
	batt.fill(40.0)
	assert_float(batt.leak()).is_greater(small)
	assert_float(batt.leak()).is_less(1.0)


func test_insulation_over_a_cable_leaks_until_it_is_split() -> void:
	var level := _level()
	level.unroll(CABLE, 1.5)
	assert_int(level.shell.batts[CABLE].fit()).is_equal(Batt.Fit.OVER_CABLE)
	assert_bool(level.split(CABLE)).is_true()
	assert_int(level.shell.batts[CABLE].fit()).is_equal(Batt.Fit.SNUG)
	level.unroll(PLAIN, 1.5)
	assert_bool(level.split(PLAIN)).is_false()


func test_the_crew_copies_both_kinds_of_bay_mistakes_included() -> void:
	var level := _level()
	assert_bool(level.can_move_on()).is_false()
	_insulate(level, 14.0, false)
	assert_int(level.shell.batts[4].fit()).is_equal(Batt.Fit.SHORT)
	assert_int(level.shell.batts[0].fit()).is_equal(Batt.Fit.OVER_CABLE)
	assert_array(level.shell.cold_bays()).has_size(6)


func test_the_crew_leaves_bays_the_player_filled_alone() -> void:
	var level := _level()
	level.unroll(4, 1.5)
	_insulate(level, 20.0)
	assert_int(level.shell.batts[4].fit()).is_equal(Batt.Fit.SNUG)


func test_sealing_follows_the_finger_along_the_crack() -> void:
	var level := _level()
	_insulate(level)
	level.move_on()
	level.seal(AirGap.Wall.BACK, Vector2(0, 1), Vector2(48, 1))
	var gap := level.shell.gap_at(AirGap.Wall.BACK, Vector2(20, 1))
	assert_str(gap.id).is_equal("floor")
	assert_float(gap.amount()).is_between(0.45, 0.6)
	assert_bool(level.seal(AirGap.Wall.BACK, Vector2(48, 1), Vector2(92, 1))).is_true()
	assert_bool(gap.is_sealed()).is_true()
	assert_object(level.shell.gap_at(AirGap.Wall.SIDE, Vector2(20, 1))).is_null()


func test_a_screw_needs_a_stud_and_the_right_depth() -> void:
	var screws := PanelScrews.new(RoomPlan.CABLE_STUDS.duplicate())
	var hit := func(x: float, y: float, seconds: float) -> Result:
		screws.start(Vector2(x, y))
		return screws.release(seconds)
	assert_int(hit.call(24.0, 40.0, 0.9)).is_equal(Result.MISSED_STUD)
	assert_int(hit.call(RoomPlan.stud(1), 40.0, 0.9)).is_equal(Result.GOOD)
	assert_int(hit.call(RoomPlan.stud(1), 50.0, 2.0)).is_equal(Result.TORN)
	assert_int(hit.call(RoomPlan.stud(1), 60.0, 0.5)).is_equal(Result.PROUD)
	assert_int(screws.screws.size()).is_equal(3)
	assert_bool(screws.start(Vector2(70, 40))).is_false()


func test_a_screw_that_sticks_out_can_be_driven_further() -> void:
	var screws := PanelScrews.new([])
	var at := Vector2(RoomPlan.stud(1), 40.0)
	screws.start(at)
	screws.release(0.5)
	screws.start(at + Vector2(0.5, 1.0))
	assert_int(screws.release(0.4)).is_equal(Result.GOOD)
	assert_int(screws.screws.size()).is_equal(1)
	assert_array(screws.flaws()).is_empty()


func test_a_steel_plate_stops_a_screw_and_a_bare_cable_does_not() -> void:
	var screws := PanelScrews.new([1])
	screws.start(Vector2(RoomPlan.stud(1), RoomPlan.CABLE_HEIGHT))
	assert_int(screws.release(0.9)).is_equal(Result.HIT_PLATE)
	screws.start(Vector2(RoomPlan.stud(2), RoomPlan.CABLE_HEIGHT))
	assert_int(screws.release(0.9)).is_equal(Result.HIT_CABLE)
	assert_array(screws.cable_hits).contains_exactly([2])


func test_a_forgotten_plate_can_be_added_before_closing() -> void:
	var level := _level(OpenOffice.stand_in())
	_insulate(level)
	level.move_on()
	assert_array(level.studs_to_repair()).contains_exactly([2])
	assert_bool(level.plate(2)).is_true()
	_seal_all(level)
	_close(level)
	assert_bool(level.has_power()).is_true()


func test_a_forgotten_plate_kills_the_outlet_until_the_wall_is_cut_open() -> void:
	var level := _level(OpenOffice.stand_in())
	_insulate(level)
	level.move_on()
	_seal_all(level)
	_close(level)
	assert_bool(level.has_power()).is_false()
	assert_bool(level.plate(2)).is_false()
	# A wrong guess costs a patch and shows nothing to fix.
	level.cut_open(4)
	assert_array(level.studs_to_repair()).is_empty()
	level.cut_open(2)
	assert_bool(level.plate(2)).is_true()
	assert_bool(level.has_power()).is_true()
	assert_array(level.patches).contains_exactly([4, 2])
	level.move_on()
	assert_int(level.phase).is_equal(Phase.WINTER)
	level.move_on()
	assert_int(level.phase).is_equal(Phase.DONE)


func test_bad_insulation_makes_january_cold_and_can_be_fixed_through_the_wall() -> void:
	var level := _level()
	_insulate(level, 20.0)
	level.move_on()
	_seal_all(level)
	_close(level)
	var cold := level.temperature
	assert_float(cold).is_less(OfficeShell.SNUG)
	assert_bool(level.unroll(PLAIN, 1.5)).is_false()
	for bay in level.shell.cold_bays():
		level.cut_open(bay)
		assert_bool(level.unroll(bay, 1.5)).is_true()
	assert_float(level.temperature).is_equal(cold)
	level.move_on()
	assert_float(level.temperature).is_equal(OfficeShell.WARM)


func test_cracks_can_still_be_sealed_after_the_panels_go_up() -> void:
	var level := _level()
	_insulate(level)
	_close(level)
	assert_array(level.shell.open_gaps()).has_size(3)
	_seal_all(level)
	assert_array(level.shell.open_gaps()).is_empty()
	assert_array(level.patches).is_empty()


func test_the_crew_copies_how_deep_the_player_drives() -> void:
	var level := _level()
	_insulate(level)
	_close(level, 2.0)
	assert_int(level.screws.flaws().size()).is_equal(level.screws.screws.size())
	var careful := _level()
	_insulate(careful)
	_close(careful)
	assert_array(careful.screws.flaws()).is_empty()


func test_an_earlier_mistake_is_sealed_in_and_found_again() -> void:
	var office := OpenOffice.from_facts([], true, ["roof", "side_window"])
	var roof := office.faults[0]
	var window := office.faults[1]
	var level := _level(office)
	_insulate(level)
	assert_array(level.faults_to_repair()).has_size(2)
	assert_array(level.stains()).is_empty()
	level.move_on()
	_seal_all(level)
	_close(level)
	assert_array(level.faults_to_repair()).is_empty()
	assert_array(level.stains()).has_size(2)
	assert_bool(level.repair_fault(roof)).is_false()
	level.cut_at_stain(roof)
	assert_array(level.opened).contains_exactly([roof.bay()])
	assert_bool(level.repair_fault(roof)).is_true()
	level.cut_at_stain(window)
	assert_bool(level.repair_fault(window)).is_true()
	assert_array(level.office.faults_left()).is_empty()


func test_facts_from_a_saved_game_arrive_as_decimals() -> void:
	var office := OpenOffice.from_facts([2.0, 3.0], false, ["unknown"])
	assert_array(office.plated_studs).contains_exactly([0, 1])
	assert_array(office.faults).is_empty()
	assert_bool(_level(office).has_power()).is_false()


func test_the_player_may_leave_problems_sealed_in() -> void:
	var level := _level()
	_insulate(level, 20.0, false)
	_close(level)
	assert_bool(level.move_on()).is_true()
	assert_int(level.phase).is_equal(Phase.DONE)
	assert_int(level.troubles()).is_greater(0)
