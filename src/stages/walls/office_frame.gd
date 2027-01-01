class_name OfficeFrame
extends Node3D
## The lumber of all four walls. Walls can be a drawing, lie on the ground, stand, or fold in
## the wind. Each wall's own X runs from its left end, seen from outside.

const INCH := Blueprint.INCH
## The finished walls are in this group, for stages that move them.
const GROUP := &"office_frame"
const WALLS: Array[StringName] = [&"front", &"back", &"left", &"right"]
const PLATES := 3.0
## The rafters sit this far below the line through the walls' middles.
const UNDER_ROOF := 0.6


class Piece:
	var at: Vector3
	var size: Vector3
	var tilt: float

	func _init(piece_at: Vector3, piece_size: Vector3, turned := 0.0) -> void:
		at = piece_at
		size = piece_size
		tilt = turned


class Batch:
	var wall: StringName
	var node: MultiMeshInstance3D
	var pieces: Array[Piece] = []


## How long the door's jack studs and header were cut.
var jack_length := OfficeSizes.DOOR_TALL - OfficeSizes.LUMBER
var header_length := OfficeSizes.DOOR_WIDE + OfficeSizes.LUMBER * 2.0
var has_jacks := true
var has_header := true
## The bottom plate runs across the doorway until the wall is up.
var doorway_cut := true
## Pieces the player pulled out of the front and left walls and never put back.
var left_out: Dictionary[StringName, Array] = {}

var _batches: Array[Batch] = []
## Degrees from flat on the ground.
var _angles: Dictionary[StringName, float] = {}
var _built: Dictionary[StringName, float] = {}
## How far each wall leans along its own length, in radians.
var _leans: Dictionary[StringName, float] = {}


func _init() -> void:
	name = "OfficeFrame"
	for wall in WALLS:
		_angles[wall] = 90.0
		_built[wall] = 1.0
		_leans[wall] = 0.0
	for wall in WALLS:
		rebuild(wall)


static func length_of(wall: StringName) -> float:
	return OfficeSizes.WIDTH if wall in [&"front", &"back"] else OfficeSizes.SIDE_LENGTH


## From a wall's own space to the office's, in meters.
static func place_of(wall: StringName) -> Transform3D:
	var side_x := OfficeSizes.WIDTH / 2.0 - OfficeSizes.WALL_THICK / 2.0
	match wall:
		&"back":
			return _place(PI, Vector3(0, 0, -OfficeSizes.DEPTH))
		&"left":
			return _place(-PI / 2.0, Vector3(-side_x, 0, -OfficeSizes.DEPTH / 2.0))
		&"right":
			return _place(PI / 2.0, Vector3(side_x, 0, -OfficeSizes.DEPTH / 2.0))
	return _place(0.0, Vector3.ZERO)


static func _place(turn: float, at: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, turn), at * INCH)


## The height of a wall at a point along it.
static func top_at(wall: StringName, x: float) -> float:
	match wall:
		&"front":
			return OfficeSizes.FRONT_TOP
		&"back":
			return OfficeSizes.BACK_TOP
		&"left":
			x = OfficeSizes.SIDE_LENGTH - x
	return OfficeSizes.roof_line(x + OfficeSizes.WALL_THICK / 2.0) - UNDER_ROOF


func rebuild(wall: StringName) -> void:
	for batch in _batches.filter(func(each: Batch) -> bool: return each.wall == wall):
		batch.node.queue_free()
		_batches.erase(batch)
	var sorted: Dictionary[int, Batch] = {}
	for piece in _pieces(wall):
		var axis := piece.size.max_axis_index()
		if not sorted.has(axis):
			sorted[axis] = _new_batch(wall, axis)
		sorted[axis].pieces.append(piece)
	for batch: Batch in sorted.values():
		batch.node.multimesh.instance_count = batch.pieces.size()
		_batches.append(batch)
	show_built(wall, _built[wall])
	_place_wall(wall)


## From a drawing, at 0, to lumber, at 1.
func show_built(wall: StringName, amount: float) -> void:
	_built[wall] = amount
	for batch in _batches:
		if batch.wall == wall:
			Blueprint.show_built(batch.node, amount)


func set_angle(wall: StringName, degrees: float) -> void:
	_angles[wall] = degrees
	_place_wall(wall)


func set_leans(leans: Dictionary[StringName, float]) -> void:
	for wall in WALLS:
		_leans[wall] = leans.get(wall, 0.0)
	for wall in WALLS:
		_place_wall(wall)


## Anything on the walls moves with them: multiply its own transform by this one.
func sway_at(at: Vector3) -> Transform3D:
	var back := clampf(-at.z / (OfficeSizes.DEPTH * INCH), 0.0, 1.0)
	var right := clampf(at.x / (OfficeSizes.WIDTH * INCH) + 0.5, 0.0, 1.0)
	var across := lerpf(tan(_leans[&"front"]), tan(_leans[&"back"]), back)
	var along := lerpf(tan(_leans[&"left"]), tan(_leans[&"right"]), right)
	return Transform3D(Basis(Vector3.RIGHT, Vector3(across, 1, -along), Vector3.BACK), Vector3.ZERO)


## Where a wall is now: tipped outward over its foot, or standing.
func wall_transform(wall: StringName) -> Transform3D:
	var tip := (90.0 - _angles[wall]) / 90.0
	var foot := Transform3D(Basis(Vector3.RIGHT, tip * PI / 2.0), Vector3(0, tip * 0.05, 0))
	return place_of(wall) * foot


## Boxes for tapping, in the wall's own space and in meters.
static func box_of(wall: StringName) -> AABB:
	var tall := maxf(top_at(wall, 0.0), top_at(wall, length_of(wall)))
	var size := Vector3(length_of(wall), tall, OfficeSizes.WALL_THICK) * INCH
	return AABB(Vector3(-size.x / 2.0, 0, -size.z / 2.0), size)


func _new_batch(wall: StringName, axis: int) -> Batch:
	var batch := Batch.new()
	batch.wall = wall
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = BoxMesh.new()
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	# Every instance stretches the same one meter box to its own size.
	var material := Blueprint.lumber(Vector3.ONE, float(hash(wall) % 50) / 7.0, Blueprint.BATCHED)
	material.set_shader_parameter(&"axis", axis)
	node.material_override = material
	node.custom_aabb = AABB(Vector3(-5, -1, -7), Vector3(10, 5, 12))
	add_child(node)
	batch.node = node
	return batch


func _place_wall(wall: StringName) -> void:
	var stands := wall_transform(wall)
	for batch in _batches:
		if batch.wall != wall:
			continue
		for index in batch.pieces.size():
			var piece := batch.pieces[index]
			var at := piece.at - Vector3(length_of(wall) / 2.0, 0, 0)
			var shape := Basis(Vector3.BACK, piece.tilt).scaled_local(piece.size * INCH)
			var spot := stands * Transform3D(shape, at * INCH)
			batch.node.multimesh.set_instance_transform(index, sway_at(spot.origin) * spot)


func _pieces(wall: StringName) -> Array[Piece]:
	match wall:
		&"front":
			return _from_plan(WallPlan.front(), left_out.get(&"front", []))
		&"left":
			return _left()
		&"right":
			return _right()
	return _back()


## A wall from the window wall level, finished the way that works.
func _from_plan(plan: WallPlan, missing: Array) -> Array[Piece]:
	var parts := plan.starting_parts()
	var beam := plan.beam_of(WallPlan.BeamSize.TWO_2X6)
	parts.append(beam)
	for id: StringName in [&"jack_left", &"jack_right"] + plan.plan_studs:
		if not id in plan.built:
			parts.append(plan.vertical(id, beam))
	var found: Array[Piece] = []
	for part in parts:
		if String(part.id) in missing:
			continue
		# One box for each board of a doubled plate.
		var boards := part.layers if part.kind == WallPart.Kind.TOP_PLATE else 1
		for index in boards:
			var tall := part.rect.size.y / boards
			var y := part.rect.position.y + tall * (index + 0.5)
			var size := Vector3(part.rect.size.x, tall - 0.06, part.depth)
			found.append(Piece.new(Vector3(part.middle().x, y, 0), size))
	return found


func _left() -> Array[Piece]:
	var plan := WallPlan.side()
	var found := _from_plan(plan, left_out.get(&"left", []))
	for x in plan.rafter_spots:
		var tall := top_at(&"left", x) - plan.plate_top()
		if tall > 1.0:
			var at := Vector3(x, plan.plate_top() + tall / 2.0, 0)
			found.append(Piece.new(at, Vector3(1.5, tall, 3.5)))
	return found


func _back() -> Array[Piece]:
	var found := _flat_plates(OfficeSizes.WIDTH, OfficeSizes.BACK_TOP)
	found.append(_flat(0.0, OfficeSizes.WIDTH, 0.75))
	for index in 7:
		var x := clampf(index * 16.0, 0.75, OfficeSizes.WIDTH - 0.75)
		found.append(_upright(x, 1.5, OfficeSizes.BACK_TOP - PLATES))
	return found


## The door wall. Its top follows the slope of the roof.
func _right() -> Array[Piece]:
	var long := OfficeSizes.SIDE_LENGTH
	var door_left := OfficeSizes.DOOR_FROM
	var door_right := door_left + OfficeSizes.DOOR_WIDE
	var found: Array[Piece] = []
	if doorway_cut:
		found.append(_flat(0.0, door_left, 0.75))
		found.append(_flat(door_right, long, 0.75))
	else:
		found.append(_flat(0.0, long, 0.75))
	var jack_top := 1.5 + jack_length
	if has_jacks:
		found.append(_upright(door_left - 0.75, 1.5, jack_top))
		found.append(_upright(door_right + 0.75, 1.5, jack_top))
	if has_header:
		var middle := door_left - 1.5 + header_length / 2.0
		var at := Vector3(middle, OfficeSizes.DOOR_TALL + 1.75, 0)
		found.append(Piece.new(at, Vector3(header_length, 3.5, 3.0)))
	for x: float in [0.75, door_left - 2.25, door_right + 2.25, 57.0, 73.0, long - 0.75]:
		found.append(_upright(x, 1.5, top_at(&"right", x) - PLATES - 0.2))
	var from := Vector2(0, top_at(&"right", 0.0))
	var to := Vector2(long, top_at(&"right", long))
	for under: float in [0.75, 2.25]:
		var middle := (from + to) / 2.0
		var size := Vector3(from.distance_to(to), 1.44, 3.5)
		found.append(Piece.new(Vector3(middle.x, middle.y - under, 0), size, (to - from).angle()))
	return found


func _flat_plates(long: float, top: float) -> Array[Piece]:
	return [_flat(0.0, long, top - 0.75), _flat(0.0, long, top - 2.25)]


func _flat(from: float, to: float, y: float) -> Piece:
	return Piece.new(Vector3((from + to) / 2.0, y, 0), Vector3(to - from, 1.44, 3.5))


func _upright(x: float, from: float, to: float) -> Piece:
	return Piece.new(Vector3(x, (from + to) / 2.0, 0), Vector3(1.5, to - from, 3.5))
