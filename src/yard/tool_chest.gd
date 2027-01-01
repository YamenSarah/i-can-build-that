class_name ToolChest
extends Node3D
## The rolling tool chest. Every tool has its own spot for the whole build: the ones this stage
## uses are there, and the rest are outlines.

const INCH := LumberMesh.INCH
const WIDE := 54.0
const DEEP := 24.0
const TOP := 28.0
const TILT := deg_to_rad(-38.0)
const COLUMNS := 6
const ROWS := 4
const SPOT := Vector2(8.6, 7.6)
## The long ones hang on the board behind.
const HUNG: Array[StringName] = [&"shovel", &"rake", &"ladder", &"tamper", &"level"]
const BODY := Color("35517c")
const TRIM := Color("22375a")

var tools: Dictionary[StringName, ToolModel] = {}
## Where each tool rests, in the chest's own space.
var places: Dictionary[StringName, Transform3D] = {}
## What is in the chest for this stage.
var stocked: Array[StringName] = []

var _drop: Tween


func _init() -> void:
	name = "ToolChest"
	_body()
	var tray := Transform3D(Basis(Vector3.RIGHT, TILT), Vector3(0, TOP + 12.0, 1) * INCH)
	_panel(Vector3(WIDE, ROWS * SPOT.y + 3.0, 1.0), tray, TRIM)
	var board := Transform3D(Basis.IDENTITY, Vector3(0, TOP + 44.0, -DEEP / 2.0) * INCH)
	_panel(Vector3(WIDE, 42.0, 1.0), board, TRIM)
	var index := 0
	for id in ToolList.TOOLS:
		if id in HUNG:
			var across := (HUNG.find(id) - 2) * 10.4
			_add(id, board, Vector3(across, 0, 1.8), Vector2(9.6, 38.0))
		else:
			var x := (index % COLUMNS - (COLUMNS - 1) / 2.0) * SPOT.x
			var y := ((ROWS - 1) / 2.0 - floorf(float(index) / COLUMNS)) * SPOT.y
			_add(id, tray, Vector3(x, y, 1.6), SPOT - Vector2(1.0, 0.8))
			index += 1


## Fill the chest for a stage. New tools drop into their spots.
func stock(ids: Array[StringName], fresh: Array[StringName] = []) -> void:
	stocked = ids
	if _drop:
		_drop.kill()
		_drop = null
	for id in tools:
		tools[id].transform = places[id]
		tools[id].show_built(1.0 if id in ids else 0.0)
	if fresh.is_empty():
		return
	_drop = create_tween().set_parallel()
	for index in fresh.size():
		var tool := tools[fresh[index]]
		var wait := 0.5 + 0.18 * index
		tool.show_built(0.0)
		_drop.tween_method(tool.show_built, 0.0, 1.0, 0.35).set_delay(wait)
		var above := places[tool.id].origin + Vector3(0, 0.16, 0.10)
		_drop.tween_method(_slide.bind(tool, above), 0.0, 1.0, 0.35).set_delay(wait)


func boxes() -> Dictionary[StringName, AABB]:
	var found: Dictionary[StringName, AABB] = {}
	for id in tools:
		var size := tools[id].extent * INCH
		found[id] = places[id] * AABB(-size / 2.0, size)
	return found


## The whole chest, for a tap from across the site.
func outline() -> AABB:
	return AABB(
		Vector3(-WIDE / 2.0, 0, -DEEP / 2.0) * INCH, Vector3(WIDE, TOP + 65.0, DEEP + 8.0) * INCH
	)


func _slide(along: float, tool: ToolModel, above: Vector3) -> void:
	tool.position = above.lerp(places[tool.id].origin, ease(along, 2.0))


func _add(id: StringName, board: Transform3D, at: Vector3, space: Vector2) -> void:
	var tool := ToolModel.new(id)
	tool.fit(space)
	tool.transform = board * Transform3D(tool.basis, at * INCH)
	tools[id] = tool
	places[id] = tool.transform
	add_child(tool)


func _body() -> void:
	_panel(Vector3(WIDE, TOP - 4.0, DEEP), _at(Vector3(0, TOP / 2.0 + 2.0, 0)), BODY)
	for row in 3:
		var y := 8.5 + row * 7.6
		_panel(Vector3(WIDE - 4.0, 6.6, 0.8), _at(Vector3(0, y, DEEP / 2.0 + 0.4)), BODY)
		_panel(Vector3(20, 0.9, 1.0), _at(Vector3(0, y + 1.8, DEEP / 2.0 + 1.3)), ToolModel.STEEL)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var at := Vector3(x * (WIDE / 2.0 - 4.0), 2.0, z * (DEEP / 2.0 - 4.0))
			_panel(Vector3(1.8, 4.0, 4.0), _at(at), ToolModel.DARK)


func _at(spot: Vector3) -> Transform3D:
	return Transform3D(Basis.IDENTITY, spot * INCH)


func _panel(size: Vector3, where: Transform3D, color: Color) -> void:
	var node := Blueprint.piece(size, Vector3.ZERO)
	node.material_override = Blueprint.painted(size * INCH, color)
	node.transform = where
	add_child(node)
