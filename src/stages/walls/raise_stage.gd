class_name RaiseStage
extends Stage
## The second half of stage 3: cutting the door's pieces and tilting the walls up.
## The walls stage runs it once the window wall has passed.

const INCH := Blueprint.INCH
const JACK_WIDE := 3.5
## The camera's spot for each wall: what to look at, and which way that is facing. Walls are
## watched from their ends, where the tilt shows.
const VIEWS: Dictionary[StringName, Array] = {
	&"left": [Vector3(-1.9, 0.9, 0.0), 0.0],
	&"right": [Vector3(1.9, 0.9, 0.0), 0.0],
	&"back": [Vector3(-1.2, 0.9, -2.7), -PI / 2.0],
}

var level := RaiseLevel.new()
var frame: OfficeFrame
var bench: CuttingView
## What the notebook already says about the window wall.
var window_notes: Array = []

var _bubble: BubbleLevel
var _glows: Node3D
var _braces: Dictionary[StringName, Node3D] = {}
var _board_before := 0.0


func begin() -> void:
	frame = OfficeFrame.new()
	bench = CuttingView.new()
	_bubble = BubbleLevel.new()
	_glows = Node3D.new()
	frame.left_out = {
		&"front": state.fact(&"walls", "front_left_out", []),
		&"left": state.fact(&"walls", "side_left_out", ["beam"]),
	}
	frame.has_jacks = false
	frame.has_header = false
	frame.doorway_cut = false
	for wall in OfficeFrame.WALLS:
		frame.rebuild(wall)
		if wall != &"front":
			frame.set_angle(wall, 0.0)
	for node: Node3D in [frame, bench, _bubble, _glows]:
		add_child(node)
	_bubble.visible = false
	level.changed.connect(_refresh)
	level.happened.connect(_on_happened)
	_to_bench()
	_refresh()


func _process(delta: float) -> void:
	var wall := level.raising.current
	level.step(delta)
	if wall and level.phase == RaiseLevel.Phase.RAISE:
		frame.set_angle(wall, level.raising.angle)
		_bubble.show_angle(level.raising.angle)
		_refresh_words()


func tap(at: Vector2) -> void:
	match level.phase:
		RaiseLevel.Phase.RAISE:
			level.choose(_wall_under(at))
		RaiseLevel.Phase.DOORWAY:
			var boxes: Dictionary[StringName, AABB] = {&"plate": _doorway()}
			if Picker.pick(camera, at, Transform3D.IDENTITY, boxes):
				level.cut_doorway()


func wants_stroke(at: Vector2) -> bool:
	if level.is_at_bench():
		return not is_nan(bench.along_tape(camera, at))
	if level.phase != RaiseLevel.Phase.RAISE or not level.raising.current:
		return false
	# A touch on another wall chooses that one instead.
	return _wall_under(at) in [&"", level.raising.current]


func stroke_started(at: Vector2) -> void:
	if level.is_at_bench():
		stroke_moved(at)
	else:
		level.hold()


func stroke_moved(at: Vector2) -> void:
	if level.is_at_bench():
		var along := bench.along_tape(camera, at)
		if not is_nan(along):
			level.move_mark(along)


func stroke_ended(_at: Vector2) -> void:
	level.let_go()


func choose_tool(id: StringName) -> void:
	match id:
		&"less":
			level.move_mark(level.cutting.mark - CutJob.STEP)
		&"more":
			level.move_mark(level.cutting.mark + CutJob.STEP)
		&"brace":
			level.brace()
	_refresh()


func test() -> void:
	_board_before = level.cutting.board
	level.cut()


func next() -> void:
	if level.phase == RaiseLevel.Phase.DONE:
		finish()
	else:
		level.move_on()


func _on_happened(what: RaiseLevel.Happening) -> void:
	match what:
		RaiseLevel.Happening.MARKED:
			bench.sync()
		RaiseLevel.Happening.CUT:
			sounds.play(&"split")
			bench.sync()
			bench.drop_offcut(_board_before)
			_show_in_wall()
		RaiseLevel.Happening.NEW_BOARD:
			sounds.play(&"place")
			_to_bench()
		RaiseLevel.Happening.MOVED_ON:
			sounds.play(&"goal")
			if level.phase == RaiseLevel.Phase.RAISE:
				bench.visible = false
				camera.go_to(Vector3(0, 0.5, -1.0), 0.0, deg_to_rad(-20.0), 7.4, deg_to_rad(32.0))
			else:
				_to_bench()
		RaiseLevel.Happening.CHOSEN:
			sounds.play(&"place")
			_look_at_wall()
		RaiseLevel.Happening.BRACED:
			sounds.play(&"hammer")
			_add_brace(level.raising.current)
		RaiseLevel.Happening.DROPPED:
			if level.raising.state == RaiseJob.State.FALLING:
				sounds.play(&"creak")
		RaiseLevel.Happening.UP:
			sounds.play(&"roof")
			_stand_up()
		RaiseLevel.Happening.DOOR_CUT:
			sounds.play(&"passed")
			frame.doorway_cut = true
			frame.rebuild(&"right")
			camera.go_to(Vector3(0, 1.2, -1.0), 0.0, deg_to_rad(35.0), 6.2)


func _to_bench() -> void:
	bench.visible = true
	bench.show_job(level.cutting, JACK_WIDE)
	var away := 3.9 if _is_upright() else 2.3
	camera.go_to(CuttingView.AT, 0.0, 0.0, away, deg_to_rad(48.0))


## Set the cut piece in the door wall, which is lying on the ground.
func _show_in_wall() -> void:
	if level.phase == RaiseLevel.Phase.JACK:
		frame.has_jacks = true
		frame.jack_length = level.cutting.board
		# The header is not cut yet, but the plan shows where it goes.
		frame.has_header = true
	else:
		frame.header_length = level.cutting.board
	frame.rebuild(&"right")
	var spot := Vector3(2.9, 0.0, -0.6)
	camera.go_to(spot, 0.0, 0.0, 3.4 if _is_upright() else 2.5, deg_to_rad(62.0))


func _is_upright() -> bool:
	return camera.keep_aspect == Camera3D.KEEP_WIDTH


func _look_at_wall() -> void:
	var view: Array = VIEWS[level.raising.current]
	camera.go_to(view[0], view[1], deg_to_rad(8.0), 4.6, deg_to_rad(12.0))
	var toward := Vector3.BACK.rotated(Vector3.UP, view[1])
	_bubble.visible = true
	_bubble.rotation.y = view[1]
	_bubble.position = (view[0] as Vector3) + Vector3(0, -1.0, 0) + toward * 1.0


func _stand_up() -> void:
	for wall in level.raising.standing:
		frame.set_angle(wall, RaiseJob.UPRIGHT)
	_bubble.visible = false
	if level.phase == RaiseLevel.Phase.DOORWAY:
		for brace: Node3D in _braces.values():
			brace.queue_free()
		_braces.clear()
		camera.go_to(Vector3(1.2, 0.8, -0.8), PI / 2.0, deg_to_rad(-18.0), 3.6)
	else:
		camera.go_to(Vector3(0, 0.5, -1.0), 0.0, deg_to_rad(-20.0), 7.4, deg_to_rad(32.0))


## A board from the top of the wall down to the floor inside.
func _add_brace(wall: StringName) -> void:
	var brace := Blueprint.piece(Vector3(1.5, 78.0, 3.5), Vector3.ZERO)
	var place := OfficeFrame.place_of(wall)
	brace.transform = (
		place * Transform3D(Basis(Vector3.RIGHT, 0.62), Vector3(0.3, 31.5 * INCH, -24.0 * INCH))
	)
	add_child(brace)
	_braces[wall] = brace


func _wall_under(at: Vector2) -> StringName:
	var boxes: Dictionary[StringName, AABB] = {}
	for wall in level.raising.waiting():
		boxes[wall] = frame.wall_transform(wall) * OfficeFrame.box_of(wall)
	return Picker.pick(camera, at, Transform3D.IDENTITY, boxes)


func _doorway() -> AABB:
	var from := OfficeSizes.DOOR_FROM - OfficeSizes.SIDE_LENGTH / 2.0
	var box := AABB(Vector3(from, 0, -1.75) * INCH, Vector3(OfficeSizes.DOOR_WIDE, 1.5, 3.5) * INCH)
	return OfficeFrame.place_of(&"right") * box


func _refresh() -> void:
	for child in _glows.get_children():
		child.queue_free()
	if level.phase == RaiseLevel.Phase.DOORWAY:
		_glows.add_child(SpotGlow.new(_doorway()))
	elif level.phase == RaiseLevel.Phase.RAISE and not level.raising.current:
		for wall in level.raising.waiting():
			var box := frame.wall_transform(wall) * OfficeFrame.box_of(wall)
			_glows.add_child(SpotGlow.new(box, 0.3))
	_refresh_words()
	_write_notes()


func _refresh_words() -> void:
	hud.set_message(RaiseText.message(level))
	hud.set_goals(RaiseText.goals(level))
	var tools: Array[ToolChoice] = []
	if level.is_at_bench():
		tools = [
			ToolChoice.make(&"less", "Half an inch\nshorter"),
			ToolChoice.make(
				&"more", "Half an inch\nlonger", level.cutting.mark < level.cutting.board
			),
		]
	elif level.can_brace():
		tools = [ToolChoice.make(&"brace", "Nail on\na brace")]
	hud.set_tools(tools, &"")
	hud.set_main(RaiseText.main_button(level))
	hud.set_next(RaiseText.next_button(level))
	hud.set_rewind(false)
	hud.set_flow("")
	hud.set_shortcut("")


func _write_notes() -> void:
	hud.set_notes(window_notes + RaiseText.notes(level))
