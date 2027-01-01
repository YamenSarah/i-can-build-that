extends GdUnitTestSuite
## Progress survives closing the game, and a damaged file never stops it from opening.

const PATH := "user://test_save.dat"


func after_test() -> void:
	DirAccess.remove_absolute(PATH)


func _store(text: String) -> void:
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func test_what_is_written_comes_back_with_its_types() -> void:
	var save := SaveFile.read(PATH)
	save.practiced = true
	save.sound = false
	save.build = {"done": [&"base"], "facts": {"level": 0.5, "nails": 3}}
	save.write()
	var again := SaveFile.read(PATH)
	assert_bool(again.practiced).is_true()
	assert_bool(again.sound).is_false()
	assert_dict(again.build).is_equal(save.build)
	assert_int(typeof(again.build.facts.nails)).is_equal(TYPE_INT)


func test_a_missing_or_damaged_file_is_a_fresh_start(
	text: String, test_parameters := [[""], ["{\"practiced\": tr"], ["[1, 2]"], ["{\"build\": 7}"]]
) -> void:
	_store(text)
	var save := SaveFile.read(PATH)
	assert_bool(save.practiced).is_false()
	assert_bool(save.sound).is_true()
	assert_dict(save.build).is_empty()


func test_starting_over_keeps_the_sound_setting() -> void:
	var save := SaveFile.read(PATH)
	save.practiced = true
	save.sound = false
	save.build = {"done": [&"base"]}
	save.start_over()
	var again := SaveFile.read(PATH)
	assert_dict(again.build).is_empty()
	assert_bool(again.practiced).is_false()
	assert_bool(again.sound).is_false()
