extends GdUnitTestSuite
## From the menu, through the practice bench, into the office and back.

const PATH := "user://test_flow.dat"

var game: Game


func before_test() -> void:
	DirAccess.remove_absolute(PATH)
	await _open()


func after_test() -> void:
	DirAccess.remove_absolute(PATH)


## Open the game the way a returning player does, from whatever was saved.
func _open() -> void:
	if is_instance_valid(game):
		game.free()
	game = auto_free(load("res://scenes/game.tscn").instantiate())
	game.save = SaveFile.read(PATH)
	game.fade = 0.0
	add_child(game)
	await await_idle_frame()


func _click(at: Vector2) -> void:
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = at
		event.global_position = at
		get_viewport().push_input(event, true)


func _press(button: Button) -> void:
	assert_bool(button.is_visible_in_tree() and not button.disabled).is_true()
	_click(button.get_global_rect().get_center())


## Tap the middle of a piece of the bench, or the front left leg for the left legs.
func _tap_bench(id: StringName) -> void:
	var job := game.build.stage as FirstJob
	var box: AABB = job.bench._boards[id][-1 if id == BenchJob.SHELF else 1]
	_click(job.camera.unproject_position(job.bench.global_transform * box.get_center()))


func _practice() -> BenchJob:
	_press(game.menu.start_button)
	await await_idle_frame()
	return (game.build.stage as FirstJob).job


func test_the_practice_bench_plays_from_start_to_office_with_taps() -> void:
	var job := await _practice()
	game.build.camera.orbit(Vector2(70, 0))
	await await_idle_frame()
	await await_idle_frame()
	for id in BenchJob.PIECES:
		_tap_bench(id)
	assert_int(job.step).is_equal(BenchJob.Step.LOAD)
	await await_idle_frame()
	_press(game.build.hud.main_button)
	await await_idle_frame()
	_press(game.build.hud.flow_button)
	assert_int(job.step).is_equal(BenchJob.Step.PULL)
	_tap_bench(BenchJob.LEFT_LEGS)
	assert_bool(job.has_fallen()).is_true()
	await await_idle_frame()
	_press(game.build.hud.rewind_button)
	await await_idle_frame()
	_press(game.build.hud.next_button)
	await await_idle_frame()
	assert_bool(game.build.stage is FirstJob).is_false()
	assert_bool(SaveFile.read(PATH).practiced).is_true()


func test_skipping_the_bench_starts_the_office_and_it_is_not_asked_again() -> void:
	await _practice()
	_press((game.build.stage as FirstJob).skip_button)
	await await_idle_frame()
	assert_str(game.build._info.id).is_equal(StageList.next_ready().id)
	await _open()
	_press(game.menu.start_button)
	await await_idle_frame()
	assert_bool(game.build.stage is FirstJob).is_false()


func test_a_bench_played_from_settings_leads_back_to_the_menu() -> void:
	game.menu.show_page(MainMenu.Page.SETTINGS)
	await await_idle_frame()
	_press(game.menu.practice_button)
	await await_idle_frame()
	_press((game.build.stage as FirstJob).skip_button)
	assert_object(game.build).is_null()
	assert_object(game.menu).is_not_null()


func test_a_finished_stage_is_still_built_after_reopening() -> void:
	var first := StageList.next_ready()
	game.play(first.id)
	game.build.stage.finish({"tilt": 2.0})
	await _open()
	assert_array(game.menu.office.done).contains_exactly([first.number])
	assert_float(game.menu.office.built_amount(first.number)).is_equal(1.0)
	game.play(first.id)
	assert_float(game.build.state.fact(first.id, "tilt", 0.0)).is_equal(2.0)


func test_choosing_a_stage_shows_the_office_as_it_finds_it() -> void:
	_press(game.menu.stages_button)
	var walls := StageList.find(&"walls")
	game.menu.choose(walls)
	assert_array(game.menu.office.done).contains_exactly([1, 2])
	assert_int(game.menu.office.chosen).is_equal(3)
	await await_idle_frame()
	_press(game.menu.build_button)
	await await_idle_frame()
	assert_str(game.build._info.id).is_equal(&"walls")


func test_a_stage_that_is_not_ready_cannot_be_started() -> void:
	var later := StageInfo.make(9, &"nothing_here", ["Later", "Not yet.", ""])
	game.menu.choose(later)
	assert_bool(game.menu.build_button.disabled).is_true()


func test_sound_stays_off_everywhere() -> void:
	game.menu.show_page(MainMenu.Page.SETTINGS)
	await await_idle_frame()
	_press(game.menu.sound_button)
	await _open()
	game.play(StageList.next_ready().id)
	assert_bool(game.build.sounds.muted).is_true()
	game.build.hud.sound_button.button_pressed = true
	assert_bool(SaveFile.read(PATH).sound).is_true()


func test_starting_over_takes_two_taps() -> void:
	game.play(StageList.next_ready().id)
	game.build.stage.finish()
	game.show_menu()
	game.menu.show_page(MainMenu.Page.SETTINGS)
	await await_idle_frame()
	_press(game.menu.start_over_button)
	assert_dict(SaveFile.read(PATH).build).is_not_empty()
	_press(game.menu.start_over_button)
	assert_dict(SaveFile.read(PATH).build).is_empty()
	assert_array(game.menu.office.done).is_empty()


func test_a_second_tap_while_the_page_turns_does_nothing() -> void:
	game.fade = 0.1
	game.play(StageList.next_ready().id)
	game.show_menu()
	await get_tree().create_timer(0.4).timeout
	assert_object(game.build).is_not_null()
	assert_object(game.menu).is_null()


func test_a_piece_put_back_at_once_stays_on_the_bench() -> void:
	var job := await _practice()
	job.look(1.0)
	for id in BenchJob.PIECES:
		job.place(id)
	job.set_toolbox()
	job.show_weight()
	job.pull(BenchJob.LEFT_LEGS)
	await await_idle_frame()
	job.rewind()
	await get_tree().create_timer(0.9).timeout
	var legs := (game.build.stage as FirstJob).bench._pieces[BenchJob.LEFT_LEGS]
	assert_bool(legs.visible).is_true()
	assert_vector(legs.position).is_equal_approx(Vector3.ZERO, Vector3.ONE * 0.001)
