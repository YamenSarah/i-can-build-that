extends GdUnitTestSuite
## Which way rain runs over flashing and shingles, and how stage 6 plays from start to end.

const LAYER := Flashing.Layer
const JOINT := Flashing.Joint
const CUT := ShingleRoof.Cut

var stage: WeatherJob


func before_test() -> void:
	stage = WeatherJob.new()


func _flash(order: Array) -> void:
	for layer: Flashing.Layer in order:
		stage.add_layer(layer)


func _reach_shingles() -> void:
	_flash(LAYER.values())
	stage.act()
	stage.move_on()


func _lay(rows: Array, cuts: Array) -> void:
	for index in rows.size():
		stage.lay_row(rows[index], cuts[index])


func test_layers_from_the_bottom_up_keep_rain_out() -> void:
	_flash(LAYER.values())
	assert_array(stage.flashing.leaks()).is_empty()
	stage.act()
	assert_bool(stage.can_move_on()).is_true()


func test_only_one_order_sheds_water() -> void:
	var dry := 0
	var orders := _orders(LAYER.values())
	assert_int(orders.size()).is_equal(120)
	for order: Array in orders:
		var flashing := Flashing.new()
		flashing.order.assign(order)
		dry += int(flashing.leaks().is_empty())
	assert_int(dry).is_equal(1)


func _orders(left: Array) -> Array:
	if left.is_empty():
		return [[]]
	var found := []
	for item: Variant in left:
		var others := left.duplicate()
		others.erase(item)
		for tail: Array in _orders(others):
			found.append([item] + tail)
	return found


func test_wrong_laps_leak_where_they_are(
	order: Array,
	joint: int,
	test_parameters := [
		[[LAYER.WINDOW, LAYER.SILL, LAYER.SIDES, LAYER.HEAD, LAYER.FLAP], JOINT.UNDER_WINDOW],
		[[LAYER.SILL, LAYER.SIDES, LAYER.WINDOW, LAYER.HEAD, LAYER.FLAP], JOINT.SIDE_EDGES],
		[[LAYER.SILL, LAYER.WINDOW, LAYER.HEAD, LAYER.SIDES, LAYER.FLAP], JOINT.TOP_CORNERS],
		[[LAYER.SILL, LAYER.WINDOW, LAYER.SIDES, LAYER.FLAP, LAYER.HEAD], JOINT.ABOVE_WINDOW],
	]
) -> void:
	_flash(order)
	stage.act()
	assert_array(stage.flashing.leaks()).contains_exactly([joint])
	assert_bool(stage.can_move_on()).is_false()


func test_rain_needs_a_window_and_a_missing_layer_leaks() -> void:
	assert_bool(stage.act()).is_false()
	_flash([LAYER.WINDOW])
	assert_bool(stage.act()).is_true()
	assert_int(stage.flashing.leaks().size()).is_equal(4)


func test_peeling_takes_off_what_went_over_it_and_rewind_brings_it_back() -> void:
	_flash(LAYER.values())
	stage.act()
	stage.peel_layer(LAYER.SIDES)
	assert_array(stage.flashing.order).is_equal([LAYER.SILL, LAYER.WINDOW])
	assert_bool(stage.rained).is_false()
	stage.rewind()
	assert_int(stage.flashing.order.size()).is_equal(5)


func test_different_cuts_keep_joints_apart() -> void:
	_reach_shingles()
	_lay([0, 1, 2], [CUT.SIX_OFF, CUT.WHOLE, CUT.HALF])
	assert_array(stage.roof.leaks()).is_empty()
	stage.act()
	assert_array(stage.roof.leaks()).is_empty()
	stage.act()
	assert_bool(stage.move_on()).is_true()
	assert_int(stage.phase).is_equal(WeatherJob.Phase.DONE)


func test_lined_up_joints_leak_and_the_crew_copies_them() -> void:
	_reach_shingles()
	_lay([0, 1, 2], [CUT.SIX_OFF, CUT.WHOLE, CUT.WHOLE])
	assert_int(stage.roof.leaks().size()).is_equal(2)
	stage.act()
	assert_int(stage.roof.leaks().size()).is_equal(2 * (ShingleRoof.ROWS - 2))
	stage.act()
	assert_bool(stage.can_move_on()).is_false()
	stage.act()
	assert_int(stage.phase).is_equal(WeatherJob.Phase.SHINGLE)
	assert_bool(stage.roof.is_laid(5)).is_false()
	assert_array(stage.roof.laid).is_equal([0, 1, 2])


func test_a_row_laid_before_the_one_below_it_catches_water() -> void:
	_reach_shingles()
	_lay([0, 2, 1], [CUT.SIX_OFF, CUT.HALF, CUT.WHOLE])
	var leaks := stage.roof.leaks()
	assert_int(leaks.size()).is_equal(1)
	assert_bool(leaks[0].tucked).is_true()
	assert_int(leaks[0].row).is_equal(2)


func test_lifting_a_row_lifts_what_is_nailed_over_it() -> void:
	_reach_shingles()
	_lay([0, 1, 2], [CUT.SIX_OFF, CUT.WHOLE, CUT.HALF])
	stage.lift_row(1)
	assert_array(stage.roof.laid).is_equal([0])
	assert_bool(stage.can_act()).is_false()
	stage.rewind()
	assert_array(stage.roof.laid).is_equal([0, 1, 2])
	assert_float(stage.roof.joints(2)[0]).is_equal(18.0)


func test_an_untested_window_can_be_left_and_the_crew_copies_it() -> void:
	_flash([LAYER.WINDOW, LAYER.SILL, LAYER.SIDES, LAYER.HEAD, LAYER.FLAP])
	assert_bool(stage.move_on()).is_true()
	_lay([0, 1, 2], [CUT.SIX_OFF, CUT.WHOLE, CUT.HALF])
	stage.act()
	assert_array(stage.facts().leaks).is_equal(["front_window", "side_window", "door"])
	assert_bool(stage.can_move_on()).is_true()
	stage.act()
	assert_bool(stage.can_move_on()).is_false()
	stage.act()
	assert_int(stage.phase).is_equal(WeatherJob.Phase.FLASH)
	stage.peel_layer(LAYER.WINDOW)
	_flash(LAYER.values())
	stage.move_on()
	assert_bool(stage.roof.is_ready_for_crew()).is_true()
	assert_array(stage.facts().leaks).is_empty()


func test_every_step_has_something_to_say() -> void:
	assert_str(WeatherText.message(stage)).is_not_empty()
	_flash([LAYER.WINDOW, LAYER.SILL, LAYER.SIDES, LAYER.HEAD, LAYER.FLAP])
	stage.act()
	assert_str(WeatherText.message(stage)).contains("bottom")
	while stage.rewind():
		pass
	_reach_shingles()
	assert_str(WeatherText.message(stage)).is_not_empty()
	_lay([0, 1, 2], [CUT.WHOLE, CUT.WHOLE, CUT.HALF])
	stage.act()
	stage.act()
	assert_str(WeatherText.message(stage)).contains("joints")


func test_the_crew_is_only_blamed_for_what_it_copied() -> void:
	_reach_shingles()
	_lay([0, 1, 2], [CUT.WHOLE, CUT.WHOLE, CUT.HALF])
	stage.act()
	stage.act()
	assert_int(stage.roof.copied_leaks()).is_equal(0)
	assert_str(WeatherText.message(stage)).not_contains("crew")
	stage.act()
	stage.lift_row(0)
	_lay([0, 1, 2], [CUT.HALF, CUT.WHOLE, CUT.WHOLE])
	stage.act()
	assert_int(stage.roof.copied_leaks()).is_equal(ShingleRoof.ROWS - ShingleRoof.BY_HAND)
