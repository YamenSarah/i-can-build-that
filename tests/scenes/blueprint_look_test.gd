extends GdUnitTestSuite
## What is only planned is a drawing, and what is built is real.

var game: WallsStage


func before_test() -> void:
	game = StageSteps.open(self, &"walls") as WallsStage
	await await_idle_frame()


## Let things settle, faster than a player would see it.
func _settle(seconds := 2.0) -> void:
	Engine.time_scale = 6.0
	await get_tree().create_timer(seconds).timeout
	Engine.time_scale = 1.0


func _built(node: GeometryInstance3D) -> float:
	return (node.material_override as ShaderMaterial).get_shader_parameter(&"built")


func test_a_placed_piece_turns_from_chalk_into_lumber() -> void:
	game.level.place(WallSite.Tool.STUD, &"stud_left")
	var stud := game.wall.frame.get_node("stud_left") as LumberMesh
	assert_float(_built(stud)).is_less(0.5)
	await _settle()
	assert_float(_built(stud)).is_equal(1.0)


func test_the_roof_and_back_wall_are_only_real_while_the_roof_is_set() -> void:
	var back_wall := game.back_wall.pieces[0]
	assert_float(_built(back_wall)).is_equal(0.0)
	game.level.set_roof()
	await _settle()
	assert_float(_built(back_wall)).is_equal(1.0)
	game.level.rewind()
	await _settle()
	assert_float(_built(back_wall)).is_equal(0.0)


func test_starting_over_rubs_out_the_back_wall_even_while_it_is_being_built() -> void:
	game.level.set_roof()
	await get_tree().create_timer(0.2).timeout
	(game.get_parent() as BuildGame).play_again()
	game = (game.get_parent() as BuildGame).stage as WallsStage
	await _settle(0.5)
	assert_float(_built(game.back_wall.pieces[0])).is_equal(0.0)


func test_sizes_are_written_the_way_a_plan_does(
	inches: float,
	expected: String,
	test_parameters := [[96.0, "8'-0\""], [97.125, "8'-1 1/8\""], [30.5, "2'-6 1/2\""]]
) -> void:
	assert_str(Blueprint.feet(inches)).is_equal(expected)
