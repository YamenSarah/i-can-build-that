extends GdUnitTestSuite
## Holes, cable, wires and the light's loop, and how stage 7 plays from start to end.

const DRILLED := StudRun.Drilled
const WIRE := OutletWiring.Wire
const SCREW := OutletWiring.Screw
const READING := OutletWiring.Reading
const PART := LightLoop.Part
const MIDDLE := StudRun.DEPTH / 2.0

var job: PowerJob


func before_test() -> void:
	job = PowerJob.new()


func _drill_all(depth := MIDDLE) -> void:
	for stud in StudRun.STUDS:
		job.drill(stud, depth)


func _reach_wires() -> void:
	_drill_all()
	job.move_on()
	job.pull_cable(10.0)
	job.pull_cable(1.6)
	job.move_on()


func _wire_up() -> void:
	job.flip_breaker()
	job.use_tester()
	for wire: OutletWiring.Wire in OutletWiring.RIGHT:
		job.join(wire, OutletWiring.RIGHT[wire])
	job.flip_breaker()
	job.use_tester()


func _reach_light() -> void:
	_reach_wires()
	_wire_up()
	job.move_on()


func test_where_a_hole_is_safe(
	depth: float,
	expected: int,
	test_parameters := [
		[1.75, DRILLED.CENTERED],
		[1.45, DRILLED.CENTERED],
		[2.05, DRILLED.CENTERED],
		[1.0, DRILLED.NEAR_ROOM],
		[0.0, DRILLED.NEAR_ROOM],
		[2.6, DRILLED.NEAR_OUTSIDE],
		[-0.5, DRILLED.NOWHERE],
		[4.0, DRILLED.NOWHERE],
	]
) -> void:
	assert_int(job.drill(0, depth)).is_equal(expected)


func test_a_hole_near_the_outside_has_to_be_drilled_again() -> void:
	_drill_all(2.8)
	assert_bool(job.can_move_on()).is_false()
	while job.rewind():
		pass
	_drill_all()
	assert_bool(job.can_move_on()).is_true()


func test_a_plate_needs_a_hole_and_covers_a_bare_stud() -> void:
	assert_bool(job.add_plate(1)).is_false()
	job.drill(1, 0.9)
	assert_array(job.run.bare_studs()).is_equal([1])
	assert_bool(job.add_plate(1)).is_true()
	assert_array(job.run.bare_studs()).is_empty()
	assert_bool(job.can_rewind()).is_true()
	job.rewind()
	assert_array(job.run.bare_studs()).is_equal([1])


func test_cable_has_to_stick_out_far_enough() -> void:
	_drill_all()
	job.move_on()
	job.hold_cable(true)
	job.pull_cable(10.0)
	job.pull_cable(0.8)
	job.hold_cable(false)
	assert_bool(job.can_move_on()).is_false()
	job.pull_cable(0.8)
	assert_bool(job.can_move_on()).is_true()
	job.pull_cable(3.0)
	assert_str(PowerText.message(job)).contains("trim")
	job.move_on()
	assert_float(job.run.spare()).is_equal(8.0)


func test_wires_stay_out_of_reach_until_they_are_tested_dead() -> void:
	_reach_wires()
	assert_bool(job.join(WIRE.HOT, SCREW.BRASS)).is_false()
	assert_str(PowerText.message(job)).contains("breaker is still on")
	job.use_tester()
	assert_bool(job.join(WIRE.HOT, SCREW.BRASS)).is_false()
	job.flip_breaker()
	assert_bool(job.join(WIRE.HOT, SCREW.BRASS)).is_false()
	job.use_tester()
	assert_bool(job.join(WIRE.HOT, SCREW.BRASS)).is_true()
	job.flip_breaker()
	job.flip_breaker()
	assert_bool(job.join(WIRE.NEUTRAL, SCREW.SILVER)).is_false()


func test_what_the_tester_reads(
	joined: Dictionary,
	expected: int,
	lit: bool,
	test_parameters := [
		[{}, READING.NOTHING, false],
		[{WIRE.HOT: SCREW.BRASS}, READING.NO_WAY_BACK, false],
		[{WIRE.HOT: SCREW.BRASS, WIRE.NEUTRAL: SCREW.SILVER}, READING.NO_SAFETY, true],
		[OutletWiring.RIGHT, READING.GOOD, true],
		[
			{WIRE.HOT: SCREW.SILVER, WIRE.NEUTRAL: SCREW.BRASS, WIRE.GROUND: SCREW.GREEN},
			READING.SWAPPED,
			true
		],
		[{WIRE.HOT: SCREW.GREEN, WIRE.NEUTRAL: SCREW.SILVER}, READING.LIVE_METAL, false],
		[
			{WIRE.HOT: SCREW.BRASS, WIRE.NEUTRAL: SCREW.GREEN, WIRE.GROUND: SCREW.SILVER},
			READING.MIXED,
			false
		],
	]
) -> void:
	var outlet := OutletWiring.new()
	for wire: OutletWiring.Wire in joined:
		outlet.join(wire, joined[wire])
	assert_int(outlet.reading()).is_equal(expected)
	assert_bool(outlet.lights_a_lamp()).is_equal(lit)


func test_a_screw_holds_one_wire() -> void:
	var outlet := OutletWiring.new()
	outlet.join(WIRE.HOT, SCREW.BRASS)
	outlet.join(WIRE.NEUTRAL, SCREW.BRASS)
	assert_dict(outlet.joined).is_equal({WIRE.NEUTRAL: SCREW.BRASS})


func test_the_light_needs_the_whole_loop_but_not_the_bare_wire() -> void:
	_reach_light()
	assert_bool(job.light.is_lit()).is_false()
	job.flip_switch()
	assert_bool(job.light.is_lit()).is_true()
	for part: LightLoop.Part in LightLoop.LOOP:
		job.pull_part(part)
		assert_bool(job.light.is_lit()).is_false()
		job.rewind()
	assert_bool(job.can_move_on()).is_false()
	job.pull_part(PART.GROUND)
	assert_bool(job.light.is_lit()).is_true()
	assert_bool(job.can_move_on()).is_true()


func test_power_stops_at_the_first_gap() -> void:
	var light := LightLoop.new()
	assert_array(light.live()).is_equal([PART.HOT])
	light.switch_on = true
	light.pull(PART.NEUTRAL)
	assert_array(light.live()).is_equal([PART.HOT, PART.SWITCHED])


func test_a_screw_finds_bare_cable_and_a_plate_stops_it() -> void:
	job.phase = PowerJob.Phase.CHECK
	job.run.drill(0, MIDDLE)
	job.run.drill(2, 0.8)
	job.try_screws()
	assert_str(PowerText.message(job)).contains("hit the cable")
	assert_bool(job.can_move_on()).is_false()
	job.add_plate(2)
	assert_bool(job.screws_in).is_false()
	job.try_screws()
	assert_bool(job.can_move_on()).is_true()


func test_bare_cable_can_be_sealed_in_and_is_passed_on() -> void:
	job.phase = PowerJob.Phase.CHECK
	job.run.drill(2, 0.8)
	assert_bool(job.move_on()).is_true()
	assert_array(job.facts().bare_studs).is_equal([2])


func test_the_whole_stage_plays_through_with_words_at_every_step() -> void:
	job.changed.connect(func() -> void: assert_str(PowerText.message(job)).is_not_empty())
	_reach_light()
	job.flip_switch()
	job.pull_part(PART.NEUTRAL)
	job.rewind()
	job.pull_part(PART.GROUND)
	job.move_on()
	assert_bool(job.light.is_lit()).is_true()
	job.try_screws()
	job.move_on()
	assert_int(job.phase).is_equal(PowerJob.Phase.DONE)
	assert_bool(job.facts().circuit_works).is_true()


func test_the_bare_wire_is_never_blamed_for_the_gap() -> void:
	_reach_light()
	job.flip_switch()
	job.pull_part(PART.NEUTRAL)
	job.pull_part(PART.GROUND)
	assert_str(PowerText.message(job)).contains("white wire")


func test_a_bare_wire_on_a_power_screw_is_called_out_first() -> void:
	var outlet := OutletWiring.new()
	outlet.join(WIRE.HOT, SCREW.BRASS)
	outlet.join(WIRE.GROUND, SCREW.SILVER)
	assert_int(outlet.reading()).is_equal(READING.MIXED)
