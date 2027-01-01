class_name StageSteps
## Opens one stage by itself, the way the game does, for tests.


static func open(suite: GdUnitTestSuite, id: StringName, state: BuildState = null) -> Stage:
	return game(suite, id, state).stage


static func game(suite: GdUnitTestSuite, id: StringName, state: BuildState = null) -> BuildGame:
	var made: BuildGame = suite.auto_free(load("res://scenes/build.tscn").instantiate())
	suite.add_child(made)
	made.play(id, state if state else BuildState.new())
	return made
