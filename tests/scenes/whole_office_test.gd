extends GdUnitTestSuite
## Plays the office from the menu to the last stage, each one on top of what was really built.

const PATH := "user://test_whole_office.dat"

var game: Game


func before_test() -> void:
	DirAccess.remove_absolute(PATH)
	Engine.time_scale = 10.0


func after_test() -> void:
	DirAccess.remove_absolute(PATH)
	Engine.time_scale = 1.0


func test_the_office_can_be_built_from_start_to_finish() -> void:
	game = auto_free(load("res://scenes/game.tscn").instantiate())
	game.save = SaveFile.read(PATH)
	game.save.practiced = true
	game.fade = 0.0
	add_child(game)
	game.menu.start_button.pressed.emit()
	for info in StageList.all():
		var build := game.build
		assert_str(build.hud.header.text).contains(info.title)
		await OfficeSteps.play(build.stage, info.id)
		(
			assert_bool(await _finished(build))
			. override_failure_message("%s cannot be finished" % info.title)
			. is_true()
		)
		assert_bool(SaveFile.read(PATH).build.is_empty()).is_false()
		build.hud.card.next_pressed.emit()
		await await_idle_frame()
	# After the last stage, the game goes back to the menu with the whole office built.
	assert_object(game.menu).is_not_null()
	assert_int(game.menu.office.done.size()).is_equal(StageList.STAGES.size())


## Press Next the way a player would, once anything still moving has come to rest.
func _finished(build: BuildGame) -> bool:
	for try in 40:
		if build.hud.card.visible:
			return true
		build.hud.next_pressed.emit()
		await get_tree().create_timer(0.5).timeout
	return false
