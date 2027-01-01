class_name FloorStage
extends Stage
## Stage 2, the floor: connects its rules to the 3D floor, the camera and the buttons.

const AIM_HELP := 5.5

var level := FloorLevel.new()
var tool := &"joist"
var view: FloorView

## Game time, the same clock the ring around a nail follows.
var _clock := 0.0
var _glue_from := Vector2.INF
var _driving := false
var _first_walk := true


func _process(delta: float) -> void:
	_clock += delta
	if _driving:
		level.hold_screw(delta)


func begin() -> void:
	view = FloorView.new(level)
	add_child(view)
	view.test_over.connect(level.show_result)
	view.complained.connect(_on_complaint)
	view.sheet_landed.connect(func() -> void: sounds.play(&"roof", 1.3))
	level.changed.connect(_refresh)
	level.happened.connect(_on_happened)
	_look(1.0)
	_refresh()


func tap(at: Vector2) -> void:
	match tool:
		&"joist":
			level.place_joist(_pick(at, _ids(&"joist", level.spots_for(&"joist"))).y)
		&"foam":
			level.place_foam(_pick(at, _ids(&"foam", level.spots_for(&"foam"))).y)
		&"pull":
			_pull(at)


func press(at: Vector2) -> void:
	if level.step == FloorLevel.Step.NAIL:
		var spot := view.nailing.plate_point(camera, at)
		level.tap_nail(spot.x, spot.y, _clock)


func wants_stroke(at: Vector2) -> bool:
	if not tool in level.tools():
		return false
	match tool:
		&"caulk_gun":
			var spot := view.point_at(camera, at, FloorPlan.JOIST_TOP)
			return level.glue.sheet.grow(3.0).has_point(spot)
		&"drill":
			return level.screws.sheet.has_point(view.point_at(camera, at, 0.0))
	return false


func stroke_started(at: Vector2) -> void:
	if tool == &"caulk_gun":
		_glue_from = view.point_at(camera, at, FloorPlan.JOIST_TOP)
		stroke_moved(at)
	elif tool == &"drill":
		_driving = level.start_screw(_steady(view.point_at(camera, at, 0.0)))


func stroke_moved(at: Vector2) -> void:
	if tool != &"caulk_gun":
		return
	var to := view.point_at(camera, at, FloorPlan.JOIST_TOP)
	if to != Vector2.INF:
		level.run_glue(_glue_from, to)
		_glue_from = to
		view.hold_gun(to)


func stroke_ended(_at: Vector2) -> void:
	view.hold_gun(Vector2.INF)
	if _driving:
		_driving = false
		level.let_go_of_screw()


func choose_tool(id: StringName) -> void:
	tool = id
	_refresh()


func test() -> void:
	_first_walk = level.step != FloorLevel.Step.PASSED
	level.test()


func rewind() -> void:
	level.rewind()


func next() -> void:
	if level.step == FloorLevel.Step.PASSED:
		finish(level.facts())
	else:
		level.move_on()


func show_flow(on: bool) -> void:
	view.show_flow(on)


## A finger is wider than a joist, so a tap near one lands on it. Halfway between two still misses.
func _steady(spot: Vector2) -> Vector2:
	for x in level.screws.joists:
		if absf(spot.x - x) < AIM_HELP:
			return Vector2(x + (spot.x - x) * 0.1, spot.y)
	return spot


func _pull(at: Vector2) -> void:
	var numbers: Array[int] = []
	for index in level.joists.size():
		if level.can_pull(index):
			numbers.append(index)
	var open := _ids(&"joist", numbers)
	if level.step == FloorLevel.Step.FILL:
		for index in level.foam.size():
			if level.foam[index]:
				open.append(StringName("foam_%d" % index))
	var found := _pick(at, open)
	if found.x == 1:
		level.pull_foam(found.y)
	else:
		level.pull_joist(found.y)


## What is under the tap: 0 for a joist or 1 for foam, and its number, or -1.
func _pick(at: Vector2, open: Array[StringName]) -> Vector2i:
	var boxes: Dictionary[StringName, AABB] = {}
	for id in open:
		boxes[id] = view.boxes[id]
	var found := String(Picker.pick(camera, at, view.global_transform, boxes))
	if found == "":
		return Vector2i(0, -1)
	return Vector2i(int(found.begins_with("foam")), int(found.get_slice("_", 1)))


func _ids(kind: StringName, numbers: Array[int]) -> Array[StringName]:
	var found: Array[StringName] = []
	for index in numbers:
		found.append(StringName("%s_%d" % [kind, index]))
	return found


func _on_happened(what: FloorLevel.Happening) -> void:
	match what:
		FloorLevel.Happening.PLACED:
			sounds.play(&"place")
			if level.step == FloorLevel.Step.NAIL:
				_look()
		FloorLevel.Happening.PULLED:
			sounds.play(&"pull")
		FloorLevel.Happening.REWOUND:
			sounds.play(&"rewind")
			if view.nailing:
				view.nailing.put_tools_away()
			_look()
		FloorLevel.Happening.MOVED_ON:
			_look()
			if level.step == FloorLevel.Step.SCREW:
				view.lay_first_sheet()
			elif level.step == FloorLevel.Step.FILL:
				sounds.play(&"hammer")
		FloorLevel.Happening.NAIL_TAPPED:
			view.nailing.show_hit(level.last_hit)
			_play_hit()
		FloorLevel.Happening.GLUED:
			sounds.play(&"glue", randf_range(0.9, 1.15))
		FloorLevel.Happening.SCREW_STARTED:
			sounds.play(&"drill")
		FloorLevel.Happening.SCREWED:
			_play_screw()
		FloorLevel.Happening.SHEETS_DOWN:
			view.lay_second_sheet()
		FloorLevel.Happening.TESTED:
			_look()
			view.sync()
			view.play_test(_first_walk)


func _play_hit() -> void:
	var nail: NailJob.Nail = null if level.nails.nails.is_empty() else level.nails.nails[-1]
	match level.last_hit:
		NailJob.Hit.STARTED, NailJob.Hit.CLEAN, NailJob.Hit.WEAK:
			sounds.play(&"hit", 1.35 - 0.45 * nail.sunk)
		NailJob.Hit.RUSHED:
			sounds.play(&"hit", 1.6)
		NailJob.Hit.BENT:
			sounds.play(&"bend")
		NailJob.Hit.PULLED:
			sounds.play(&"pull")
		NailJob.Hit.SUNK:
			sounds.play(&"right" if nail.holds() else &"split")
	if level.last_hit != NailJob.Hit.NOWHERE:
		Input.vibrate_handheld(15)


func _play_screw() -> void:
	sounds.stop(&"drill")
	match level.last_screw:
		ScrewJob.Result.FLUSH:
			sounds.play(&"right", 1.0 + 0.06 * level.screw_pattern().size())
		ScrewJob.Result.TOO_DEEP:
			sounds.play(&"split")
		ScrewJob.Result.MISSED_JOIST:
			sounds.play(&"wrong")


func _on_complaint() -> void:
	sounds.play(
		&"wrong" if level.fault == FloorLevel.Fault.COLD else &"creak", randf_range(0.9, 1.2)
	)


## Look at whatever this step is about.
func _look(seconds := OrbitCamera.GLIDE) -> void:
	var inch := Blueprint.INCH
	var upright := camera.keep_aspect == Camera3D.KEEP_WIDTH
	camera.held_still = level.step == FloorLevel.Step.NAIL
	match level.step:
		FloorLevel.Step.NAIL:
			var x := level.plan.joist_xs()[level.first_joist]
			var spot := Vector3(x, FloorPlan.JOIST_TOP - 2.0, level.plan.front) * inch
			# From a little to the side, so that the joist behind the board shows too.
			camera.go_to(
				spot, 0.0, 0.32, 0.62 if upright else 0.5, deg_to_rad(26.0), minf(seconds, 1.1)
			)
		FloorLevel.Step.GLUE, FloorLevel.Step.SCREW:
			var middle := level.plan.sheets()[0].get_center().y * inch
			camera.go_to(Vector3(0, 0, middle), 0.0, 0.0, 3.1, deg_to_rad(54.0), seconds)
		FloorLevel.Step.TESTING:
			var middle := level.plan.middle() * inch
			camera.go_to(Vector3(0, 0.45, middle), 0.0, deg_to_rad(-12.0), 4.7, deg_to_rad(25.0))
		FloorLevel.Step.PASSED, FloorLevel.Step.FAILED:
			pass
		_:
			var middle := level.plan.middle() * inch
			camera.go_to(
				Vector3(0, -0.15, middle + 0.1),
				0.0,
				deg_to_rad(-11.0),
				4.0,
				deg_to_rad(42.0),
				seconds
			)


func _refresh() -> void:
	var tools := level.tools()
	if not tool in tools and not tools.is_empty():
		# The finished floor stays whole until the player asks to take it apart.
		tool = &"" if level.step == FloorLevel.Step.PASSED else tools[0]
	if level.step == FloorLevel.Step.FILL and tool != &"pull" and level.spots_for(tool).is_empty():
		tool = &"foam" if not level.spots_for(&"foam").is_empty() else &"joist"
	var offered: Array[StringName] = []
	if tool in [&"joist", &"foam"]:
		offered = _ids(tool, level.spots_for(tool))
	view.offer(offered)
	view.look_under(tool == &"pull")
	view.sync()
	hud.set_flow("Weight view" if level.step >= FloorLevel.Step.TESTING else "")
	if level.step == FloorLevel.Step.TESTING:
		hud.wait_with(FloorText.message(level) if _first_walk else "Here goes.")
		return
	hud.set_message(FloorText.message(level))
	hud.set_goals(FloorText.goals(level))
	var choices: Array[ToolChoice] = []
	for id in tools:
		choices.append(ToolChoice.make(id, FloorText.TOOL_NAMES[id], _is_useful(id)))
	hud.set_tools(choices, tool)
	hud.set_main(FloorText.main_button(level))
	hud.set_next(FloorText.next_button(level))
	hud.set_rewind(level.step != FloorLevel.Step.FIRST, level.can_rewind())
	var learned: Array = FloorText.NOTES if level.step == FloorLevel.Step.PASSED else []
	hud.set_notes(learned, "What you learn about the floor gets written down here.")


func _is_useful(id: StringName) -> bool:
	if id in [&"joist", &"foam"]:
		return not level.spots_for(id).is_empty()
	return id != &"pull" or level.joists.has(true)
