class_name Cladding
extends Node3D
## The sheets on the outside of the four walls, with holes for the windows and the door.
## They are house wrap while the work goes on, and painted at the end.

const INCH := LumberMesh.INCH
const WRAP := Color("b9c7cf")
const SIDING := Color("7f9c92")
const TRIM := Color("f1efe6")
## Inches from the middle of a wall to its outside face, past the studs and the panels.
const OUT := 2.3
const SIDE_X := 46.25

var _paint := StandardMaterial3D.new()
var _trim := Node3D.new()


func _init() -> void:
	name = "Cladding"
	_paint.roughness = 0.9
	_paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	_paint.albedo_color = WRAP
	var half := OfficeSizes.WIDTH / 2.0 + 0.5
	var depth := OfficeSizes.DEPTH
	var front := WallPlan.front().opening
	front.position.x -= OfficeSizes.WIDTH / 2.0
	_sheet(
		Transform3D(Basis.IDENTITY, Vector3(0, 0, OUT)), Vector2(-half, half), front, Vector2.ZERO
	)
	_sheet(
		Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -depth - OUT)),
		Vector2(-half, half),
		Rect2(),
		Vector2(depth, 0.0)
	)
	# Along the side walls, U is the distance behind the middle of the front wall.
	var window := WallPlan.side().opening
	window.position.x = 41.75 + 40.0 - window.end.x
	_sheet(
		Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-SIDE_X - OUT, 0, 0)),
		Vector2(-OUT, depth + OUT),
		window,
		Vector2(0.0, 1.0)
	)
	_sheet(
		Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(SIDE_X + OUT, 0, 0)),
		Vector2(-OUT, depth + OUT),
		door_hole(),
		Vector2(0.0, 1.0)
	)
	_trim.visible = false
	add_child(_trim)


## The doorway, measured back from the middle of the front wall.
static func door_hole() -> Rect2:
	return Rect2(1.75 + OfficeSizes.DOOR_FROM, 0.0, OfficeSizes.DOOR_WIDE, OfficeSizes.DOOR_TALL)


## The side window and the door, which the crew sets.
static func side_units() -> Array[Node3D]:
	var window := Node3D.new()
	window.add_child(_unit(WallPlan.side()))
	window.position = Vector3(-SIDE_X, 0, -41.75) * INCH
	window.rotation.y = -PI / 2.0
	var plan := WallPlan.new()
	plan.width = OfficeSizes.SIDE_LENGTH
	plan.has_sill = false
	plan.opening = Rect2(OfficeSizes.DOOR_FROM, 0.0, OfficeSizes.DOOR_WIDE, OfficeSizes.DOOR_TALL)
	var door := Node3D.new()
	door.add_child(_unit(plan))
	door.position = Vector3(SIDE_X, 0, -41.75) * INCH
	door.rotation.y = PI / 2.0
	return [window, door]


static func _unit(plan: WallPlan) -> WindowUnit:
	var unit := WindowUnit.new(plan)
	unit.place = WindowUnit.Place.IN_WALL
	unit.snap()
	return unit


## Paint the walls and put boards around the openings.
func paint() -> void:
	_paint.albedo_color = SIDING
	_trim.visible = true


## One wall. Across says how far behind the front wall it is: X is fixed, and Y is how much
## of U to add. The rafters set the height of the wall at every point.
func _sheet(stand: Transform3D, span: Vector2, hole: Rect2, across: Vector2) -> void:
	var top := func(u: float) -> float:
		return OfficeSizes.roof_line(clampf(across.x + across.y * u, 0.0, OfficeSizes.DEPTH))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var low := -1.5
	if hole.has_area():
		_quad(tool, span.x, hole.position.x, low, low, top.call(span.x), top.call(hole.position.x))
		_quad(tool, hole.end.x, span.y, low, low, top.call(hole.end.x), top.call(span.y))
		var left: float = top.call(hole.position.x)
		var right: float = top.call(hole.end.x)
		_quad(tool, hole.position.x, hole.end.x, hole.end.y, hole.end.y, left, right)
		if hole.position.y > 0.0:
			_quad(tool, hole.position.x, hole.end.x, low, low, hole.position.y, hole.position.y)
		_frame(stand, hole)
	else:
		_quad(tool, span.x, span.y, low, low, top.call(span.x), top.call(span.y))
	tool.generate_normals()
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = _paint
	node.transform = Transform3D(stand.basis, stand.origin * INCH)
	add_child(node)


func _quad(
	tool: SurfaceTool, from: float, to: float, a: float, b: float, c: float, d: float
) -> void:
	var corners: Array[Vector3] = [
		Vector3(from, a, 0), Vector3(to, b, 0), Vector3(from, c, 0), Vector3(to, d, 0)
	]
	for index: int in [0, 2, 1, 1, 2, 3]:
		tool.add_vertex(corners[index] * INCH)


func _frame(stand: Transform3D, hole: Rect2) -> void:
	var holder := Node3D.new()
	holder.transform = Transform3D(stand.basis, stand.origin * INCH)
	var wide := 3.5
	var tall := hole.size.y
	var middle := hole.get_center()
	var boards: Array[Array] = [
		[Vector3(wide, tall, 1.0), Vector3(hole.position.x - wide / 2.0, middle.y, 0)],
		[Vector3(wide, tall, 1.0), Vector3(hole.end.x + wide / 2.0, middle.y, 0)],
		[Vector3(hole.size.x + wide * 2.0, wide, 1.2), Vector3(middle.x, hole.end.y + 1.75, 0)],
	]
	if hole.position.y > 0.0:
		var size := Vector3(hole.size.x + wide * 2.0, wide, 1.6)
		boards.append([size, Vector3(middle.x, hole.position.y - 1.75, 0)])
	for board in boards:
		var node := Blueprint.piece(board[0], board[1])
		node.material_override = Blueprint.painted(board[0] * INCH, TRIM)
		holder.add_child(node)
	_trim.add_child(holder)
