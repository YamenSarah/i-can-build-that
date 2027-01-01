class_name BaseStage
extends Stage
## Stage 1, the gravel base: connects its rules to the 3D gravel, the camera and the buttons.

var level := BaseLevel.new()
var tool := &"rake"
var view: BaseView

var _stroke_from := Vector2.INF
## When a shovel of gravel was last heard, so that raking sounds like strokes.
var _quiet_for := 0.0


func _process(delta: float) -> void:
	_quiet_for += delta


func begin() -> void:
	_look_at_gravel()
	view = BaseView.new(level)
	add_child(view)
	view.test_over.connect(level.show_result)
	view.door_moved.connect(_on_door_moved)
	_deliver()
	level.changed.connect(_refresh)
	level.happened.connect(_on_happened)
	_refresh()


func wants_stroke(at: Vector2) -> bool:
	if not tool in [&"rake", &"tamper"] or not level.can_use(tool):
		return false
	return level.pad.area.has_point(view.gravel_point(camera, at))


func stroke_started(at: Vector2) -> void:
	_stroke_from = _inside(view.gravel_point(camera, at))
	if tool == &"tamper":
		_tamp(_stroke_from)
	elif level.start_rake(_stroke_from):
		view.move_rake(_stroke_from, Vector2.ZERO)


func stroke_moved(at: Vector2) -> void:
	var to := _inside(view.gravel_point(camera, at))
	if tool == &"tamper":
		_tamp(to)
	else:
		level.move_rake(to)
		view.move_rake(to, to - _stroke_from)
	_stroke_from = to


func stroke_ended(_at: Vector2) -> void:
	level.end_rake()
	view.put_rake_away()
	_stroke_from = Vector2.INF


func tap(at: Vector2) -> void:
	match tool:
		&"level":
			var spot := view.gravel_point(camera, at)
			if spot != Vector2.INF:
				level.lay_level(spot)
		&"skid":
			level.place_skid(_pick_skid(at, false))
		&"pull":
			level.pull_skid(_pick_skid(at, true))


func choose_tool(id: StringName) -> void:
	tool = id
	_refresh()


func test() -> void:
	var before := level.pad.heights.duplicate()
	if level.test():
		_look_at_door()
		view.play_test(before)


func rewind() -> void:
	if level.step == BaseLevel.Step.FAILED:
		_look_at_gravel()
	level.rewind()


func next() -> void:
	finish(level.facts())


## An upright phone is narrow, so step back until the whole pad fits across it.
func _far(distance: float) -> float:
	return distance * (1.22 if camera.keep_aspect == Camera3D.KEEP_WIDTH else 1.0)


func _look_at_gravel() -> void:
	var middle := level.plan.middle() * Blueprint.INCH
	camera.go_to(
		Vector3(0.0, -0.3, middle + 0.12), 0.0, deg_to_rad(-9.0), _far(4.5), deg_to_rad(41.0)
	)


## Step back far enough to see the whole door.
func _look_at_door() -> void:
	var middle := level.plan.middle() * Blueprint.INCH
	camera.go_to(Vector3(0.0, 0.75, middle), 0.0, deg_to_rad(-20.0), 5.9, deg_to_rad(17.0))


## The truck has been, and the plan fills up with stones.
func _deliver() -> void:
	view.gravel.show_built(0.0)
	var pour := create_tween()
	pour.tween_method(view.gravel.show_built, 0.0, 1.0, 1.4).set_delay(0.5)


func _tamp(at: Vector2) -> void:
	if level.tamp(at):
		view.thump(at)


func _inside(spot: Vector2) -> Vector2:
	if spot == Vector2.INF:
		return _stroke_from
	return spot.clamp(level.pad.area.position, level.pad.area.end - Vector2.ONE * 0.1)


func _pick_skid(at: Vector2, is_set: bool) -> int:
	var open: Dictionary[StringName, AABB] = {}
	for index in BaseLevel.SKIDS:
		if level.skids[index] == is_set:
			var id := StringName("skid_%d" % index)
			open[id] = view.boxes[id]
	var found := Picker.pick(camera, at, view.global_transform, open)
	return -1 if found == &"" else int(String(found).get_slice("_", 1))


func _on_happened(what: BaseLevel.Happening) -> void:
	match what:
		BaseLevel.Happening.RAKED:
			if _quiet_for > 0.28:
				_quiet_for = 0.0
				sounds.play(&"rake", randf_range(0.9, 1.1))
		BaseLevel.Happening.PACKED:
			sounds.play(&"tamp", 1.0 + 0.02 * level.pad.patches_packed())
			Input.vibrate_handheld(15)
		BaseLevel.Happening.MEASURED:
			sounds.play(&"right" if BaseLevel.reads_level(level.reading.rise) else &"place")
		BaseLevel.Happening.PLACED:
			sounds.play(&"place")
		BaseLevel.Happening.PULLED:
			sounds.play(&"pull")
		BaseLevel.Happening.REWOUND:
			sounds.play(&"rewind")
		BaseLevel.Happening.TESTED:
			sounds.play(&"rain")


func _on_door_moved() -> void:
	sounds.play(&"goal" if level.fault == BaseLevel.Fault.NONE else &"creak")


func _refresh() -> void:
	# Once the skids are all down there is nothing left to do with one but pull it up again.
	if level.step == BaseLevel.Step.BUILD and not level.can_use(tool):
		if level.skids_set() == 0:
			tool = &"rake"
		else:
			tool = &"skid" if level.can_use(&"skid") else &"pull"
	view.show_level(tool == &"level")
	view.offer_skids(tool == &"skid" and level.can_use(&"skid"))
	view.sync()
	if level.step == BaseLevel.Step.TESTING:
		hud.wait_with(BaseText.message(level, tool))
		return
	hud.set_message(BaseText.message(level, tool))
	hud.set_goals(BaseText.goals(level))
	var choices: Array[ToolChoice] = []
	if level.step == BaseLevel.Step.BUILD:
		for id in BaseLevel.TOOLS:
			if level.can_use(id) or id == &"skid":
				choices.append(ToolChoice.make(id, BaseText.TOOL_NAMES[id], level.can_use(id)))
	hud.set_tools(choices, tool)
	hud.set_main(BaseText.main_button(level))
	hud.set_next(BaseText.next_button(level))
	hud.set_rewind(level.step != BaseLevel.Step.PASSED, level.can_rewind())
	var learned: Array = BaseText.NOTES if level.step == BaseLevel.Step.PASSED else []
	hud.set_notes(learned, "What you learn about the base gets written down here.")
