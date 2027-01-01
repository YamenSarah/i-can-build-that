class_name FinishStage
extends Stage
## Stage 9: connects the rules for finishing to the room, the finger and the buttons.

const Tool := FinishLevel.Tool
const Phase := FinishLevel.Phase
const Item := Furnishing.Item
const Surface := RoomView.Surface
const INCH := Blueprint.INCH
## A finger this many pixels from the end of the row still grabs it.
const GRAB := 90.0
## Rows follow the finger at this share of its speed, for finer control.
const FINE := 0.4
const COLOR := &"color"

var level: FinishLevel
var tool := Tool.ROLLER
var item := Item.DESK
var room: RoomView

var _walls: RoomFinishView
var _floor: FinishFloorView
var _furniture: FurnitureView
var _last := Vector2.INF
var _sliding_right := false
## The row's place when the finger landed, before it snaps to anything.
var _row_from := 0.0
var _finger_from := 0.0


func begin() -> void:
	var rough := PaintWall.rough_spots(
		state.fact(&"close_up", "screw_bumps", []), state.fact(&"close_up", "patches", [])
	)
	level = FinishLevel.new(rough, state.fact(&"close_up", "outlet_works", true))
	if not rough.is_empty():
		tool = Tool.FILLER
	earlier.visible = false
	room = RoomView.new()
	add_child(room)
	_walls = RoomFinishView.new(level)
	room.add_child(_walls)
	_floor = FinishFloorView.new(level)
	room.add_child(_floor)
	_furniture = FurnitureView.new(level.furnishing)
	room.add_child(_furniture)
	level.changed.connect(_refresh)
	level.happened.connect(_on_happened)
	_look_at_wall()
	_refresh()


func choose_tool(id: StringName) -> void:
	if id == COLOR:
		level.next_color()
		return
	for each in FinishText.TOOLS:
		if FinishText.TOOLS[each][0] == id:
			tool = each
			if tool == Tool.FLOOR:
				_look_at_row()
			else:
				_look_at_wall()
	for each in FinishText.ITEMS:
		if FinishText.ITEMS[each][0] == id:
			item = each
	_refresh()


func tap(at: Vector2) -> void:
	if level.wipe(_on_floor(at)):
		return
	match level.phase:
		Phase.TRIM:
			var id := Picker.pick(camera, at, room.global_transform, _walls.trim_boxes())
			if id:
				level.put_up(StringName(String(id).get_slice("/", 0)))
		Phase.FURNISH:
			var spot := _on_floor(at)
			if spot != Vector2.INF and Furnishing.ROOM.grow(12.0).has_point(spot):
				level.place(item, spot)


func wants_stroke(at: Vector2) -> bool:
	if level.phase != Phase.WORK:
		return false
	if tool == Tool.FLOOR:
		return not level.floor_job.laid and _nearest_end(at) < GRAB
	var spot := room.touch(camera, at, Surface.BACK, RoomPlan.PANEL_THICK)
	return Rect2(0, 0, RoomPlan.WIDTH, RoomPlan.BACK_HEIGHT).has_point(spot)


func stroke_started(at: Vector2) -> void:
	if tool == Tool.FLOOR:
		_sliding_right = _is_right_end(at)
		var job := level.floor_job
		_row_from = job.right if _sliding_right else job.left
		_finger_from = _on_floor(at).y
		return
	level.wall.dip()
	_last = room.touch(camera, at, Surface.BACK, RoomPlan.PANEL_THICK)
	_work_to(_last)


func stroke_moved(at: Vector2) -> void:
	if tool == Tool.FLOOR:
		var spot := _on_floor(at)
		if spot != Vector2.INF:
			level.slide_row(_sliding_right, _row_from + (spot.y - _finger_from) * FINE)
		return
	_work_to(room.touch(camera, at, Surface.BACK, RoomPlan.PANEL_THICK))


func stroke_ended(_at: Vector2) -> void:
	_last = Vector2.INF
	_walls.hide_tool()
	_refresh()


func test() -> void:
	if tool == Tool.FLOOR:
		level.lay_floor()
	else:
		level.call_painters()


func next() -> void:
	if level.phase == Phase.DONE:
		finish(_facts())
	else:
		level.move_on()


## Lift the floor to lay it again.
func rewind() -> void:
	level.lift_floor()


func _work_to(spot: Vector2) -> void:
	if spot == Vector2.INF or _last == Vector2.INF:
		return
	_walls.show_tool(spot, tool == Tool.ROLLER)
	if tool == Tool.ROLLER:
		level.roll(_last, spot)
	else:
		level.fill(_last, spot)
	_last = spot


## Inches from the left wall and out from the back wall.
func _on_floor(at: Vector2) -> Vector2:
	var spot := room.touch(camera, at, Surface.FLOOR, FinishFloorView.THICK)
	if spot == Vector2.INF:
		return spot
	var back := RoomView.SIDE_START - RoomView.BACK_FACE
	return Vector2(spot.x, back - spot.y)


func _is_right_end(at: Vector2) -> bool:
	return _pixels_to_end(at, true) < _pixels_to_end(at, false)


func _nearest_end(at: Vector2) -> float:
	return minf(_pixels_to_end(at, true), _pixels_to_end(at, false))


func _pixels_to_end(at: Vector2, right_end: bool) -> float:
	return camera.unproject_position(_floor.end_of_row(right_end)).distance_to(at)


func _facts() -> Dictionary:
	var things := []
	for each in level.furnishing.placed:
		var spot := level.furnishing.placed[each]
		things.append([String(FinishText.ITEMS[each][0]), spot.at.x, spot.at.y])
	return {"color": String(level.color), "furniture": things}


func _on_happened(what: FinishLevel.Happening) -> void:
	match what:
		FinishLevel.Happening.FILLED, FinishLevel.Happening.WIPED:
			sounds.play(&"place", 1.3)
		FinishLevel.Happening.PAINTED:
			sounds.play(&"goal")
		FinishLevel.Happening.FLOOR_LAID:
			sounds.play(&"hammer")
			_look_around()
		FinishLevel.Happening.FLOOR_LIFTED:
			sounds.play(&"rewind")
			tool = Tool.FLOOR
			_look_at_row()
		FinishLevel.Happening.TRIMMED:
			sounds.play(&"gun")
		FinishLevel.Happening.PLACED:
			sounds.play(&"right" if item == Item.LAMP and level.lamp_is_lit() else &"place")
		FinishLevel.Happening.REFUSED:
			sounds.play(&"wrong")
		FinishLevel.Happening.MOVED_ON:
			_look_around()
		FinishLevel.Happening.MOVED_IN:
			sounds.play(&"passed")
			_look_around()


func _look_at_wall() -> void:
	camera.go_to(Vector3(0, 41, -82.0) * INCH, 0.0, deg_to_rad(6.0), 3.3)


func _look_at_row() -> void:
	camera.go_to(Vector3(0, 6, -74.0) * INCH, 0.0, 0.0, 2.9, deg_to_rad(42.0))


func _look_around() -> void:
	camera.go_to(
		Vector3(-6.0, 30.0, -52.0) * INCH,
		0.0,
		deg_to_rad(28.0),
		RoomView.fit(camera, 4.1),
		deg_to_rad(24.0)
	)


func _refresh() -> void:
	_walls.sync()
	_floor.sync()
	_furniture.sync(level.lamp_is_lit())
	hud.set_message(FinishText.message(level, tool))
	hud.set_goals(FinishText.goals(level))
	hud.set_tools(_choices(), _chosen())
	hud.set_main(FinishText.main_button(level, tool))
	hud.set_next(FinishText.next_button(level))
	hud.set_rewind(level.phase == Phase.WORK and level.floor_job.laid)
	hud.set_notes(FinishText.notes(level), FinishText.NOTHING_YET)


func _choices() -> Array[ToolChoice]:
	var choices: Array[ToolChoice] = []
	if level.phase == Phase.FURNISH:
		for each in FinishText.ITEMS:
			choices.append(ToolChoice.make(FinishText.ITEMS[each][0], FinishText.ITEMS[each][1]))
	if level.phase == Phase.WORK:
		choices.append(ToolChoice.make(COLOR, "Color: " + level.color))
	for each in level.tools():
		choices.append(ToolChoice.make(FinishText.TOOLS[each][0], FinishText.TOOLS[each][1]))
	return choices


func _chosen() -> StringName:
	return FinishText.ITEMS[item][0] if level.phase == Phase.FURNISH else FinishText.TOOLS[tool][0]
