extends GdUnitTestSuite
## The tools and materials each stage needs, and the sums behind them.


func _count(stage: StringName, id: StringName) -> MaterialCount:
	for count in MaterialList.for_stage(stage):
		if count.id == id:
			return count
	return null


func test_every_tool_has_a_use_and_a_model() -> void:
	assert_int(ToolList.TOOLS.size()).is_equal(27)
	for id in ToolList.TOOLS:
		assert_array(ToolList.find(id).stages).is_not_empty()
		assert_bool(ToolModel.SHAPES.has(id)).is_true()
	assert_object(ToolList.find(&"spoon")).is_null()


func test_every_stage_uses_known_tools_and_has_materials() -> void:
	for info in StageList.all():
		assert_array(ToolList.used_in(info.id)).is_not_empty()
		for id in ToolList.used_in(info.id):
			assert_bool(ToolList.TOOLS.has(id)).is_true()
		assert_array(MaterialList.for_stage(info.id)).is_not_empty()


func test_a_tool_belongs_to_the_first_stage_that_needs_it() -> void:
	assert_str(ToolList.find(&"tape").first_stage).is_equal("base")
	assert_str(ToolList.find(&"handsaw").first_stage).is_equal("roof")


func test_counts_match_the_worked_examples(
	stage: StringName,
	id: StringName,
	total: float,
	test_parameters := [
		[&"walls", &"studs", 7.0],
		[&"walls", &"nails", 28.0],
		[&"floor", &"floor_sheets", 2.0],
		[&"floor", &"floor_foam", 6.0],
		[&"weather", &"shingles", 4.0],
		[&"roof", &"clips", 14.0],
	]
) -> void:
	assert_float(_count(stage, id).total).is_equal(total)


func test_each_sum_ends_with_its_answer_and_can_be_guessed() -> void:
	for info in StageList.all():
		for count in MaterialList.for_stage(info.id):
			assert_str(count.steps[-1]).contains(count.amount())
			var guesses := count.guesses()
			assert_array(guesses).contains([count.total])
			assert_float(guesses[0]).is_greater(0.0)
			assert_float(guesses[1]).is_greater(guesses[0])
			assert_float(guesses[2]).is_greater(guesses[1])


func test_nails_are_counted_by_stud_ends() -> void:
	var steps := _count(&"walls", &"nails").steps
	assert_str(steps[-2]).contains("14 stud ends")
	assert_str(steps[-1]).contains("28 nails")


func test_lengths_that_do_not_divide_evenly_round_up() -> void:
	var count := MaterialCount.make(&"x", "X", "stud", "studs").along(100.0, 16.0)
	assert_float(count.total).is_equal(8.0)
	assert_str(count.steps[1]).contains("6.25, rounded up to 7")


func test_counts_match_what_the_stages_build() -> void:
	var plan := FloorPlan.new(OfficeSizes.WIDTH, OfficeSizes.DEPTH)
	var totals := {}
	for stage: StringName in [&"base", &"floor", &"bracing", &"roof"]:
		for count in MaterialList.for_stage(stage):
			totals[count.id] = int(count.total)
	assert_int(totals[&"gravel"]).is_equal(ceili(plan.gravel_yards() * 2.0))
	assert_int(totals[&"skids"]).is_equal(plan.skid_zs().size())
	assert_int(totals[&"joists"]).is_equal(plan.joist_count())
	assert_int(totals[&"floor_sheets"]).is_equal(plan.sheets().size())
	assert_int(totals[&"floor_foam"]).is_equal(plan.joist_count() - 1)
	assert_int(totals[&"wall_panels"]).is_equal(BracingSite.new().spots.size())
	var roof: RoofFrame = auto_free(RoofFrame.new())
	assert_int(totals[&"rafters"]).is_equal(roof.rafters.size())
	assert_int(totals[&"clips"]).is_equal(roof.clips.size())
	assert_int(totals[&"roof_sheets"]).is_equal(roof.sheets.size())
