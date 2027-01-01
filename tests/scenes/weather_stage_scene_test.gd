extends GdUnitTestSuite
## Stage 6 in the real game, played by taps.

var stage: WeatherStage


func before_test() -> void:
	stage = StageSteps.open(self, &"weather") as WeatherStage
	await _settle()


## Let the camera arrive, without waiting for it.
func _settle() -> void:
	await await_idle_frame()
	stage.camera._travel.custom_step(5.0)
	stage.camera._swing.custom_step(5.0)


func _tap_box(holder: Node3D, box: AABB) -> void:
	stage.tap(stage.camera.unproject_position(holder.global_transform * box.get_center()))


func _add(layer: Flashing.Layer) -> void:
	stage.choose_tool(StringName(str(layer)))
	_tap_box(stage.flashing_view, stage.flashing_view.boxes([layer]).values()[0])


func _reach_shingles() -> void:
	for layer: Flashing.Layer in Flashing.Layer.values():
		stage.job.add_layer(layer)
	stage.next()
	await _settle()


func test_tapping_builds_up_the_layers_and_rain_stays_out() -> void:
	for layer: Flashing.Layer in Flashing.Layer.values():
		_add(layer)
	assert_array(stage.job.flashing.order).is_equal(Flashing.Layer.values())
	stage.test()
	assert_int(stage.rain.path_count(true)).is_equal(0)
	assert_str(stage.hud.next_button.text).is_empty()
	stage._process(10.0)
	assert_str(stage.hud.next_button.text).is_not_empty()


func test_a_bad_lap_shows_drops_going_astray_until_it_is_peeled_off() -> void:
	_add(Flashing.Layer.WINDOW)
	_add(Flashing.Layer.SILL)
	stage.test()
	stage._process(10.0)
	assert_int(stage.rain.path_count(true)).is_greater(0)
	stage.choose_tool(WeatherStage.PULL)
	_tap_box(stage.flashing_view, stage.flashing_view.boxes([Flashing.Layer.SILL])[&"0_0"])
	assert_array(stage.job.flashing.order).is_equal([Flashing.Layer.WINDOW])
	assert_int(stage.rain.path_count(true)).is_equal(0)


func test_the_next_tool_does_not_give_the_order_away() -> void:
	_add(Flashing.Layer.WINDOW)
	assert_str(String(stage.layer_tool)).is_not_equal(str(Flashing.Layer.SIDES))


func test_rows_go_where_they_are_tapped() -> void:
	await _reach_shingles()
	for row: int in [0, 1, 2]:
		stage.choose_tool(StringName(str(row)))
		_tap_box(stage.shingles, stage.shingles.row_boxes(false)[StringName(str(row))])
		assert_array(stage.job.roof.laid).contains([row])
	assert_int(stage.job.roof.cuts[2]).is_equal(ShingleRoof.Cut.HALF)
	stage.choose_tool(WeatherStage.PULL)
	_tap_box(stage.shingles, stage.shingles.row_boxes(true)[&"2"])
	assert_array(stage.job.roof.laid).is_equal([0, 1])


func test_a_dry_office_finishes_the_stage() -> void:
	var left: Array[Dictionary] = []
	stage.finished.connect(func(facts: Dictionary) -> void: left.append(facts))
	await _reach_shingles()
	stage.job.lay_row(0, ShingleRoof.Cut.SIX_OFF)
	stage.job.lay_row(1, ShingleRoof.Cut.WHOLE)
	stage.job.lay_row(2, ShingleRoof.Cut.HALF)
	stage.test()
	stage.test()
	stage._process(10.0)
	stage.next()
	assert_array(left).is_equal([{"leaks": []}])


func test_lined_up_joints_stain_the_roof() -> void:
	await _reach_shingles()
	for row in 3:
		stage.job.lay_row(row, ShingleRoof.Cut.WHOLE)
	stage.test()
	stage.test()
	stage._process(10.0)
	assert_int(stage.rain.path_count(true)).is_greater(20)
	stage.test()
	assert_int(stage.job.phase).is_equal(WeatherJob.Phase.SHINGLE)


func test_every_row_is_drawn_over_the_one_below() -> void:
	await _reach_shingles()
	for row in 3:
		stage.job.lay_row(row, ShingleRoof.Cut.HALF)
	for row: int in [1, 2]:
		var lower := stage.shingles._spot(row - 1, 0.0)
		var upper := stage.shingles._spot(row, 0.0)
		var low_edge := upper * Vector3(0, 0, 5.9 * LumberMesh.INCH)
		assert_float((lower.affine_inverse() * low_edge).y).is_greater(0.0)


func test_the_storm_shows_the_window_first_when_both_leak() -> void:
	_add(Flashing.Layer.WINDOW)
	for layer: Flashing.Layer in Flashing.Layer.values():
		stage.job.add_layer(layer)
	stage.next()
	for row in 3:
		stage.job.lay_row(row, ShingleRoof.Cut.WHOLE)
	stage.test()
	stage.test()
	assert_float(stage.camera.facing).is_equal(0.0)
	assert_int(stage.rain.path_count(true)).is_equal(7)
