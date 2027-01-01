class_name RoomFinishView
extends Node3D
## The wall panels as the finish goes on: paint under the roller, the bumps it shows, and trim.

const INCH := Blueprint.INCH
const BOARD := PanelView.BOARD
const THICK := RoomPlan.PANEL_THICK
const TRIM_WHITE := Color("dcdcd6")
const BASE_TALL := 4.5

var _level: FinishLevel
var _back := Node3D.new()
var _side := Node3D.new()
var _floor := Node3D.new()
var _bumps := Node3D.new()
var _trim: Dictionary[StringName, Array] = {}
var _paint := ShaderMaterial.new()
var _thickness: ImageTexture
var _side_paint: Array[MeshInstance3D] = []
var _roller := Node3D.new()
var _knife := Node3D.new()
var _light: MeshInstance3D
var _bump_count := -1


func _init(level: FinishLevel) -> void:
	_level = level
	_back.transform = RoomView.place_of(RoomView.Surface.BACK)
	_side.transform = RoomView.place_of(RoomView.Surface.SIDE)
	_floor.transform = RoomView.place_of(RoomView.Surface.FLOOR)
	for node: Node3D in [_back, _side, _floor]:
		add_child(node)
	_back.add_child(
		RoomView.painted(
			Rect2(0, 0.5, RoomPlan.WIDTH, RoomPlan.BACK_HEIGHT - 0.5), 0.0, THICK, BOARD
		)
	)
	for rect in RoomView.around_hole():
		_side.add_child(RoomView.painted(rect, 0.0, THICK, BOARD))
		var coat := RoomView.painted(rect, THICK, 0.04, BOARD)
		_side.add_child(coat)
		_side_paint.append(coat)
	_build_paint()
	_back.add_child(_bumps)
	_build_roller()
	_build_covers()
	_build_trim()
	sync()


## A paint color as it looks on site. Full daylight would wash the lighter ones out to white.
static func shade_of(color: StringName) -> Color:
	return FinishLevel.COLORS[color].darkened(0.16)


func sync() -> void:
	_show_paint()
	_show_bumps()
	for id in _trim:
		for piece: MeshInstance3D in _trim[id]:
			piece.visible = _level.phase >= FinishLevel.Phase.TRIM
			Blueprint.show_built(piece, 1.0 if id in _level.trimmed else 0.0)
	var live := Color("48d17a") if _level.outlet_works else Color("20242b")
	(_light.material_override as StandardMaterial3D).albedo_color = live


## Show the roller under the finger, or the filling knife.
func show_tool(at: Vector2, rolling: bool) -> void:
	_roller.visible = rolling
	_knife.visible = not rolling
	_knife.position = Vector3(at.x, at.y - 2.0, THICK + 0.8) * INCH
	_roller.position = Vector3(at.x, at.y, THICK + 1.0) * INCH


func hide_tool() -> void:
	_roller.visible = false
	_knife.visible = false


## Boxes around the trim for picking, in the room's own space.
func trim_boxes() -> Dictionary[StringName, AABB]:
	var boxes: Dictionary[StringName, AABB] = {}
	for id in _trim:
		if id in _level.trimmed:
			continue
		for piece: MeshInstance3D in _trim[id]:
			var place := (piece.get_parent() as Node3D).transform * piece.transform
			var box := place * piece.mesh.get_aabb()
			boxes[StringName("%s/%d" % [id, _trim[id].find(piece)])] = box
	return boxes


func _build_paint() -> void:
	var image := Image.create(PaintWall.COLUMNS, PaintWall.ROWS, false, Image.FORMAT_R8)
	_thickness = ImageTexture.create_from_image(image)
	var quad := QuadMesh.new()
	quad.size = Vector2(RoomPlan.WIDTH, RoomPlan.BACK_HEIGHT - 0.5) * INCH
	_paint.shader = preload("res://shaders/paint.gdshader")
	_paint.set_shader_parameter(&"thickness", _thickness)
	_paint.set_shader_parameter(&"size", quad.size)
	var coat := MeshInstance3D.new()
	coat.mesh = quad
	coat.material_override = _paint
	coat.position = Vector3(RoomPlan.WIDTH / 2.0, RoomPlan.BACK_HEIGHT / 2.0, THICK + 0.06) * INCH
	coat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_back.add_child(coat)


func _show_paint() -> void:
	var bytes := PackedByteArray()
	for thickness in _level.wall.cells:
		bytes.append(roundi(thickness * 255.0))
	_thickness.update(
		Image.create_from_data(PaintWall.COLUMNS, PaintWall.ROWS, false, Image.FORMAT_R8, bytes)
	)
	var color := shade_of(_level.color)
	_paint.set_shader_parameter(&"color", color)
	for coat in _side_paint:
		coat.visible = _level.painted
		(coat.material_override as ShaderMaterial).set_shader_parameter(&"paint", color)


## Rough spots are plain to see before painting, and throw a shadow through the paint after.
func _show_bumps() -> void:
	var count := _level.wall.bumps.size() * 1000 + _level.wall.showing.size()
	if count == _bump_count:
		return
	_bump_count = count
	RoomView.clear(_bumps)
	for bump in _level.wall.bumps:
		var spot := Rect2(bump - Vector2.ONE * 1.3, Vector2.ONE * 2.6)
		_bumps.add_child(RoomView.blotch(spot, THICK + 0.12, Color(0.36, 0.32, 0.28, 0.9)))
	for bump in _level.wall.showing:
		var shadow := Rect2(bump - Vector2(1.6, 2.1), Vector2.ONE * 3.2)
		_bumps.add_child(RoomView.blotch(shadow, THICK + 0.12, Color(0.1, 0.12, 0.18, 0.5)))
		var shine := Rect2(bump - Vector2(1.2, 0.5), Vector2.ONE * 2.0)
		_bumps.add_child(RoomView.blotch(shine, THICK + 0.14, Color(1, 1, 1, 0.5)))


func _build_roller() -> void:
	var tube := MeshInstance3D.new()
	var shape := CylinderMesh.new()
	shape.top_radius = 1.1 * INCH
	shape.bottom_radius = shape.top_radius
	shape.height = PaintWall.ROLLER * INCH
	tube.mesh = shape
	tube.rotation.z = PI / 2.0
	tube.material_override = Blueprint.painted(Vector3(0.06, 0.23, 0.06), Color("e9e4d4"))
	_roller.add_child(tube)
	var handle := Blueprint.piece(Vector3(0.7, 9.0, 0.7), Vector3(0, -6.0, 2.6))
	handle.material_override = Blueprint.painted(Vector3(0.7, 9.0, 0.7) * INCH, Color("2f6fb5"))
	handle.rotation.x = -0.35
	_roller.add_child(handle)
	_roller.visible = false
	_back.add_child(_roller)
	var blade := RoomView.painted(Rect2(-5, -0.5, 10, 4), 0.0, 0.2, Color("c3ccd2"))
	var grip := RoomView.painted(Rect2(-1, -6, 2, 5.5), 0.0, 1.0, Color("2f6fb5"))
	_knife.add_child(blade)
	_knife.add_child(grip)
	_knife.rotation.x = -0.3
	_knife.visible = false
	_back.add_child(_knife)


func _build_covers() -> void:
	for at: Vector2 in [RoomPlan.OUTLET, RoomPlan.SWITCH]:
		var cover := Rect2(at - Vector2(1.8, 2.6), Vector2(3.6, 5.2))
		_back.add_child(RoomView.painted(cover, THICK + 0.1, 0.3, Color.WHITE))
	_light = RoomView.box(
		Rect2(RoomPlan.OUTLET + Vector2(0.5, -0.4), Vector2(0.8, 0.8)), 0.92, 0.05
	)
	_light.material_override = Blueprint.ink(Color.BLACK)
	_back.add_child(_light)


## Baseboard with a strip at its foot, and a frame around the side window.
func _build_trim() -> void:
	var wide := RoomPlan.WIDTH
	var deep := RoomPlan.DEPTH - RoomPlan.STUD_DEPTH / 2.0 + RoomView.SIDE_START
	_add_trim(&"base_back", _back, Rect2(0, 0.7, wide, BASE_TALL), THICK, 0.6)
	_add_trim(&"base_back", _back, Rect2(0, 0.7, wide, 0.8), THICK + 0.6, 0.9)
	_add_trim(&"base_side", _side, Rect2(0, 0.7, deep, BASE_TALL), THICK, 0.6)
	_add_trim(&"base_side", _side, Rect2(0, 0.7, deep, 0.8), THICK + 0.6, 0.9)
	_add_trim(&"base_right", _floor, Rect2(wide - 0.6, 0, 0.6, deep), 0.7, BASE_TALL)
	var hole := RoomPlan.SIDE_WINDOW
	var board := 3.0
	for rect: Rect2 in [
		Rect2(hole.position.x - board, hole.end.y, hole.size.x + board * 2.0, board),
		Rect2(
			hole.position.x - board - 1.0,
			hole.position.y - board,
			hole.size.x + board * 2.0 + 2.0,
			board
		),
		Rect2(hole.position.x - board, hole.position.y, board, hole.size.y),
		Rect2(hole.end.x, hole.position.y, board, hole.size.y),
	]:
		_add_trim(&"casing", _side, rect, THICK, 0.7)


func _add_trim(id: StringName, on: Node3D, rect: Rect2, depth: float, thick: float) -> void:
	var piece := RoomView.painted(rect, depth, thick, TRIM_WHITE)
	on.add_child(piece)
	if not _trim.has(id):
		_trim[id] = []
	_trim[id].append(piece)
