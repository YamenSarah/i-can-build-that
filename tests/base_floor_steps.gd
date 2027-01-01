class_name BaseFloorSteps
## Plays the base and floor through their rules, for tests that start partway.


## Rake the whole pad both ways, there and back, the way a person would.
static func rake_flat(level: BaseLevel, passes := 2) -> void:
	var area := level.pad.area
	for pass_number in passes:
		for lane in 5:
			var z := area.position.y + (lane + 0.5) * area.size.y / 5.0
			_rake(level, Vector2(area.position.x + 3.0, z), Vector2(area.end.x - 3.0, z))
		for lane in 5:
			var x := area.position.x + (lane + 0.5) * area.size.x / 5.0
			_rake(level, Vector2(x, area.position.y + 3.0), Vector2(x, area.end.y - 3.0))


static func pack_all(level: BaseLevel) -> void:
	var patch := level.pad.area.size / Vector2(GravelPad.PATCHES)
	for row in GravelPad.PATCHES.y:
		for column in GravelPad.PATCHES.x:
			level.tamp(level.pad.area.position + Vector2(column + 0.5, row + 0.5) * patch)


static func set_skids(level: BaseLevel) -> void:
	for index in BaseLevel.SKIDS:
		level.place_skid(index)


static func finish_base(level: BaseLevel) -> void:
	rake_flat(level)
	pack_all(level)
	set_skids(level)
	level.test()
	level.show_result()


static func nail_joist(level: FloorLevel, count := 3) -> void:
	level.place_joist(0)
	var clock := 0.0
	for y: float in [-1.6, 0.0, 1.6].slice(0, count):
		for blow in 4:
			clock += NailJob.BEAT
			level.tap_nail(level.nails.centers[0], y, clock)
	level.move_on()


static func fill_floor(level: FloorLevel, left_out: Array[int] = [], foam := true) -> void:
	for index in level.joists.size():
		if not index in left_out:
			level.place_joist(index)
	if foam:
		for index in level.foam.size():
			level.place_foam(index)
	level.move_on()


static func glue_joists(level: FloorLevel) -> void:
	var sheet := level.glue.sheet
	for x: float in level.glue.joists.values():
		level.run_glue(Vector2(x, sheet.end.y - 1.0), Vector2(x, sheet.position.y + 1.0))


static func screw_joist(level: FloorLevel, spots: Array[float] = [5.0, 17.0, 29.0, 42.0]) -> void:
	for inches in spots:
		drive(level, Vector2(level.plan.joist_xs()[0], level.plan.front - inches), 1.0)


static func drive(level: FloorLevel, at: Vector2, seconds: float) -> void:
	level.start_screw(at)
	level.hold_screw(seconds)
	level.let_go_of_screw()


static func finish_floor(level: FloorLevel) -> void:
	nail_joist(level)
	fill_floor(level)
	glue_joists(level)
	level.move_on()
	screw_joist(level)
	level.test()
	level.show_result()


static func _rake(level: BaseLevel, from: Vector2, to: Vector2) -> void:
	level.start_rake(from)
	for step in 20:
		level.move_rake(from.lerp(to, (step + 1) / 20.0))
	for step in 20:
		level.move_rake(to.lerp(from, (step + 1) / 20.0))
	level.end_rake()
