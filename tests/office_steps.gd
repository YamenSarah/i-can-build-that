class_name OfficeSteps
## Plays each stage of the office to its end through its rules, the careful way, for tests that
## go from one stage to the next.


## Play the open stage until it is ready to finish. The caller presses Next.
static func play(stage: Stage, id: StringName) -> void:
	match id:
		&"base":
			BaseFloorSteps.finish_base((stage as BaseStage).level)
		&"floor":
			BaseFloorSteps.finish_floor((stage as FloorStage).level)
		&"walls":
			_walls(stage as WallsStage)
		&"bracing":
			await _bracing(stage as BracingStage)
		&"roof":
			_roof((stage as RoofStage).level)
		&"weather":
			_weather((stage as WeatherStage).job)
		&"power":
			_power((stage as PowerStage).job)
		&"close_up":
			_close_up((stage as CloseUpStage).level)
		&"finish":
			_finish((stage as FinishStage).level)
		_:
			assert(false, "Nobody has said how to play %s" % id)


static func _walls(stage: WallsStage) -> void:
	LevelSteps.reach_inspector(stage.level)
	stage.shortcut()
	var raise := stage.raising.level
	for length: float in [78.5, 37.0]:
		raise.move_mark(length)
		raise.cut()
		raise.move_on()
	for wall: StringName in [&"left", &"back", &"right"]:
		raise.choose(wall)
		raise.hold()
		raise.raising.angle = RaiseJob.UPRIGHT
		raise.let_go()
	raise.cut_doorway()


static func _bracing(stage: BracingStage) -> void:
	var level := stage.level
	level.test()
	await _gust_over(stage)
	level.move_on()
	level.tap_nail(40.0)
	level.tap_nail(46.0)
	level.move_on()
	level.test()
	await _gust_over(stage)
	# One panel the office can spare, then one it needs.
	level.pull(&"back_1")
	level.test()
	await _gust_over(stage)
	level.rewind()
	level.pull(&"front_2")
	level.test()
	await _gust_over(stage)
	level.move_on()
	level.answer(&"left")


static func _gust_over(stage: BracingStage) -> void:
	await stage._gust.finished


static func _roof(level: RoofLevel) -> void:
	level.move_notch(0.0, 0.75)
	level.act()
	level.move_on()
	level.act()
	level.act()
	level.move_on()
	for index in 5:
		level.tap_hole(index)
		level.tap_hole(RoofClips.HOLES + index)
	level.move_on()
	level.act()
	level.pull_clip(3)
	level.act()
	level.move_on()
	for piece in RoofLevel.CHAIN:
		level.trace(piece)


static func _weather(job: WeatherJob) -> void:
	for layer: Flashing.Layer in Flashing.Layer.values():
		job.add_layer(layer)
	job.move_on()
	job.lay_row(0, ShingleRoof.Cut.SIX_OFF)
	job.lay_row(1, ShingleRoof.Cut.WHOLE)
	job.lay_row(2, ShingleRoof.Cut.HALF)
	job.act()
	job.act()


static func _power(job: PowerJob) -> void:
	for stud in StudRun.STUDS:
		job.drill(stud, StudRun.DEPTH / 2.0)
	job.move_on()
	job.pull_cable(10.0)
	job.pull_cable(1.6)
	job.move_on()
	job.flip_breaker()
	job.use_tester()
	for wire: OutletWiring.Wire in OutletWiring.RIGHT:
		job.join(wire, OutletWiring.RIGHT[wire])
	job.flip_breaker()
	job.use_tester()
	job.move_on()
	job.flip_switch()
	for part: LightLoop.Part in [LightLoop.Part.NEUTRAL, LightLoop.Part.GROUND]:
		job.pull_part(part)
		job.rewind()
	job.move_on()
	job.try_screws()


static func _close_up(level: CloseUpLevel) -> void:
	level.unroll(5, 1.5)
	level.unroll(1, 1.5)
	level.split(1)
	level.move_on()
	level.move_on()
	for gap in level.shell.gaps:
		for point in gap.points:
			level.seal(gap.wall, point, point)
	level.move_on()
	level.move_on()
	for stud: int in [1, 2]:
		for height: float in [10.0, 40.0]:
			level.start_screw(Vector2(RoomPlan.stud(stud), height))
			level.finish_screw(0.9)
	level.move_on()


static func _finish(level: FinishLevel) -> void:
	for column in 12:
		var x := 4.0 + column * 8.0
		level.wall.dip()
		level.roll(Vector2(x, 2), Vector2(x, 76))
	level.call_painters()
	level.slide_row(false, FloorJob.CHALK_LINE)
	level.slide_row(true, FloorJob.CHALK_LINE)
	level.lay_floor()
	level.move_on()
	for piece in FinishLevel.TRIM:
		level.put_up(piece)
	level.move_on()
	level.place(Furnishing.Item.DESK, Vector2(30, 5))
	level.place(Furnishing.Item.CHAIR, Vector2(30, 40))
	level.place(Furnishing.Item.LAMP, Vector2(64, 6))
