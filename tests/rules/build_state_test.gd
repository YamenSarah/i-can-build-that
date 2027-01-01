extends GdUnitTestSuite
## What stages hand to each other, and the list of stages.


func test_a_stage_hands_facts_to_the_next() -> void:
	var state := BuildState.new()
	assert_int(state.fact(&"base", "tilt", 0)).is_equal(0)
	state.record(&"base", {"tilt": 2})
	assert_bool(state.is_done(&"base")).is_true()
	assert_int(state.fact(&"base", "tilt", 0)).is_equal(2)
	assert_str(state.fact(&"base", "unknown", "fine")).is_equal("fine")


func test_playing_again_replaces_facts_and_keeps_one_of_each_note() -> void:
	var state := BuildState.new()
	state.record(&"walls", {"left_out": ["a"]}, [["Header", "old"], ["Sill", "flat"]])
	state.record(&"walls", {}, [["Header", "new"]])
	assert_array(state.fact(&"walls", "left_out", [])).is_empty()
	assert_array(state.notes).is_equal([["Header", "new"], ["Sill", "flat"]])


func test_state_survives_being_saved_as_text() -> void:
	var state := BuildState.new()
	state.record(&"walls", {"left_out": ["stud_right"], "safe": true}, [["Header", "A beam."]])
	var text := JSON.stringify(state.to_dict())
	var back := BuildState.from_dict(JSON.parse_string(text))
	assert_dict(back.to_dict()).is_equal(state.to_dict())


func test_a_damaged_save_is_ignored_where_it_is_damaged(
	data: Dictionary,
	test_parameters := [
		[{}],
		[{"facts": 3, "notes": "x"}],
		[{"facts": {"walls": 3, "moon": {}}, "notes": [1, ["one"], [1, 2]]}],
	]
) -> void:
	assert_dict(BuildState.from_dict(data).to_dict()).is_equal({"facts": {}, "notes": []})


func test_nine_stages_in_building_order() -> void:
	var stages := StageList.all()
	assert_int(stages.size()).is_equal(9)
	for index in stages.size():
		assert_int(stages[index].number).is_equal(index + 1)
		assert_str(stages[index].title).is_not_empty()
	assert_bool(StageList.find(&"walls").is_ready()).is_true()
	assert_object(StageList.find(&"moon")).is_null()


func test_finished_stages_are_not_offered_again() -> void:
	var state := BuildState.new()
	for info in StageList.all():
		state.record(info.id, {})
	assert_object(state.next_stage()).is_null()


func test_every_ready_stage_can_be_made() -> void:
	for info in StageList.all():
		if info.is_ready():
			var stage: Stage = auto_free(info.new_stage())
			assert_object(stage).is_not_null()
