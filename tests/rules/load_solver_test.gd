extends GdUnitTestSuite
## The weight rules, with no graphics. These protect what the level teaches.

const BigBeam := WallPlan.BeamSize.TWO_2X6
const SmallBeam := WallPlan.BeamSize.ONE_2X4


## The finished wall, with a header of the given size and any parts left out.
func _wall(size := BigBeam, without: Array[StringName] = []) -> Array[WallPart]:
	var beam := WallPlan.front().beam_of(size)
	var parts := WallPlan.front().starting_parts()
	for id: StringName in WallPlan.front().plan_studs + [&"jack_left", &"jack_right"]:
		parts.append(WallPlan.front().vertical(id, beam))
	parts.append(beam)
	return parts.filter(func(part: WallPart) -> bool: return not part.id in without)


func _solve(parts: Array[WallPart]) -> LoadReport:
	return LoadSolver.solve(parts, WallPlan.front().roof_loads())


func test_header_on_jacks_holds() -> void:
	var report := _solve(_wall())
	assert_bool(report.holds()).is_true()
	assert_float(report.ground_pounds).is_equal_approx(1200.0, 0.01)


func test_header_sends_window_weight_to_jacks_not_kings() -> void:
	var report := _solve(_wall())
	assert_float(report.carried_by(&"beam")).is_equal_approx(600.0, 0.01)
	assert_float(report.carried_by(&"jack_left")).is_equal_approx(300.0, 0.01)
	assert_float(report.carried_by(&"jack_right")).is_equal_approx(300.0, 0.01)
	assert_float(report.carried_by(&"king_left")).is_equal_approx(0.0, 0.01)


func test_no_header_strands_the_weight_over_the_window() -> void:
	var report := _solve(_wall(BigBeam, [&"beam"]))
	assert_bool(report.has_cause(LoadReport.Cause.GAP_TOO_WIDE)).is_true()
	assert_float(report.stranded_pounds()).is_equal_approx(600.0, 0.01)
	assert_float(report.max_deflection(&"top_plate")).is_greater(8.0)


func test_header_without_jacks_falls() -> void:
	var report := _solve(_wall(BigBeam, [&"jack_left", &"jack_right"]))
	assert_bool(report.has_cause(LoadReport.Cause.BEAM_NOT_SUPPORTED)).is_true()
	assert_array(report.falling).contains([&"beam"])


func test_header_with_one_jack_falls(
	jack: String, test_parameters := [["jack_left"], ["jack_right"]]
) -> void:
	var report := _solve(_wall(BigBeam, [StringName(jack)]))
	assert_bool(report.has_cause(LoadReport.Cause.BEAM_NOT_SUPPORTED)).is_true()


func test_small_beam_bends_too_far() -> void:
	var report := _solve(_wall(SmallBeam))
	assert_bool(report.has_cause(LoadReport.Cause.BEAM_TOO_SMALL)).is_true()


func test_beam_on_edge_is_stronger_than_the_same_beam_flat() -> void:
	var rect := Rect2(0, 0, 48, 1.5)
	var flat := WallPart.make(&"flat", WallPart.Kind.BEAM, rect, 3.5, 1.5)
	var on_edge := WallPart.make(&"edge", WallPart.Kind.BEAM, rect, 1.5, 3.5)
	assert_float(on_edge.bending_strength()).is_greater(flat.bending_strength() * 2.0)


func test_wall_does_not_need_every_stud(
	spare: String, test_parameters := [["stud_left"], ["stud_right"], ["king_left"], ["cripple_2"]]
) -> void:
	assert_bool(_solve(_wall(BigBeam, [StringName(spare)])).holds()).is_true()


func test_post_in_the_window_holds_the_roof_through_the_sill() -> void:
	var parts := _wall(BigBeam, [&"beam", &"jack_left", &"jack_right"])
	parts.append(WallPlan.front().vertical(&"post_2"))
	var report := _solve(parts)
	assert_bool(report.holds()).is_true()
	assert_float(report.carried_by(&"cripple_2")).is_greater(200.0)


func test_post_breaks_the_sill_when_nothing_is_under_it() -> void:
	var parts := _wall(BigBeam, [&"beam", &"jack_left", &"jack_right", &"cripple_2"])
	parts.append(WallPlan.front().vertical(&"post_2"))
	var report := _solve(parts)
	assert_bool(report.has_cause(LoadReport.Cause.SILL_OVERLOADED)).is_true()
	# The plate follows the sill down through the post.
	assert_float(report.max_deflection(&"top_plate")).is_greater(5.0)


func test_plate_with_almost_nothing_under_it_collapses() -> void:
	var parts := WallPlan.front().starting_parts().filter(
		func(part: WallPart) -> bool: return part.id != &"end_right"
	)
	assert_bool(_solve(parts).has_cause(LoadReport.Cause.COLLAPSE)).is_true()


## Whatever is pulled, weight never appears or disappears.
func test_no_weight_is_lost() -> void:
	for part in _wall():
		if part.id == &"top_plate":
			continue
		var report := _solve(_wall(BigBeam, [part.id]))
		var total := report.ground_pounds + report.stranded_pounds()
		if part.id != &"bottom_plate":
			(
				assert_float(total)
				. override_failure_message("Weight went missing without %s" % part.id)
				. is_equal_approx(1200.0, 0.01)
			)


func test_part_order_does_not_change_the_result() -> void:
	var parts := _wall()
	parts.reverse()
	assert_float(_solve(parts).carried_by(&"jack_left")).is_equal_approx(300.0, 0.01)
