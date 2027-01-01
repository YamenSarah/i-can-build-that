extends GdUnitTestSuite
## Panels, nail spacing and sideways wind.


func _panelled(spacing: float) -> BracingSite:
	var site := BracingSite.new()
	site.panels.assign(site.spots.keys())
	site.spacing = spacing
	return site


func test_bare_studs_fold_every_way() -> void:
	assert_array(BracingSite.new().folding()).contains_exactly_in_any_order(
		[&"front", &"back", &"left", &"right"]
	)


func test_a_nail_every_six_inches_holds() -> void:
	assert_array(_panelled(6.0).folding()).is_empty()


func test_wide_spacing_fails_at_the_walls_with_openings() -> void:
	var folding := _panelled(12.0).folding()
	assert_array(folding).contains([&"front"])
	assert_array(folding).not_contains([&"back"])
	var fixed := PanelNailing.closer(12.0)
	assert_array(_panelled(fixed).folding()).is_empty()


func test_any_spacing_can_be_fixed_by_adding_nails() -> void:
	var gap := PanelNailing.MAX_SPACING
	while not _panelled(gap).folding().is_empty():
		assert_float(PanelNailing.closer(gap)).is_less(gap)
		gap = PanelNailing.closer(gap)


func test_the_back_wall_can_spare_a_panel_and_the_front_cannot() -> void:
	var site := _panelled(6.0)
	site.panels.erase(&"back_1")
	assert_array(site.folding()).is_empty()
	site.panels.erase(&"front_1")
	assert_array(site.folding()).is_equal([&"front"])


func test_wind_from_the_side_is_stopped_by_the_front_and_back() -> void:
	var results := BracingSite.new().blow(BracingSite.Wind.FROM_SIDE)
	assert_array(results.keys()).is_equal([&"front", &"back"])


func test_a_weaker_wall_leans_further() -> void:
	var bare := BracingSite.new().blow(BracingSite.Wind.FROM_SIDE)[&"front"].lean()
	var wide := _panelled(12.0).blow(BracingSite.Wind.FROM_SIDE)[&"front"].lean()
	var held := _panelled(6.0).blow(BracingSite.Wind.FROM_SIDE)[&"front"].lean()
	assert_float(bare).is_greater(wide)
	assert_float(wide).is_greater(held * 5.0)


func test_two_nails_set_the_spacing() -> void:
	var job := PanelNailing.new(Vector2(24, 97))
	job.tap(40.2)
	assert_float(job.spacing).is_equal(0.0)
	assert_bool(job.tap(41.0)).is_false()
	job.tap(46.0)
	assert_float(job.spacing).is_equal(6.0)
	assert_bool(job.tap(60.0)).is_false()
	job.undo()
	assert_float(job.spacing).is_equal(0.0)


func test_nails_stay_on_the_panel_and_close_enough() -> void:
	var size := Vector2(48, 97)
	var nails := PanelNailing.nails_for(size, 6.0)
	var edge: Array[float] = []
	for nail in nails:
		assert_bool(Rect2(Vector2.ZERO, size).has_point(nail)).is_true()
		if is_equal_approx(nail.x, PanelNailing.INSET):
			edge.append(nail.y)
	edge.sort()
	for index in edge.size() - 1:
		assert_float(edge[index + 1] - edge[index]).is_less_equal(6.01)
	assert_int(nails.size()).is_greater(PanelNailing.nails_for(size, 12.0).size())
