class_name RoofView
extends Node3D
## Rafters and boards. The front edge rides on the top plate, so it sags when the plate does.
## It is a chalk drawing until it is set on the wall, and turns into lumber on the way down.
## Drawn as two or three batches, because a phone slows down with hundreds of separate pieces.

signal landed
## How much of it is real now, from 0 for a drawing to 1.
signal built_changed(amount: float)

const INCH := LumberMesh.INCH
const OVERHANG := 12.0
const RAFTER_HEIGHT := 5.5
const BOARD_STEP := 14.0
const LIFTED := 0.95

var on_wall := false
## How far the wall under the front edge has leaned over, in meters.
var sideways := 0.0

var _plan: WallPlan
var _depth: float
var _back_height: float
var _height := LIFTED
var _speed := 0.0
var _built := 0.0
var _batches: Array[MultiMeshInstance3D] = []
var _boards_per_bay: int
var _rafters: MultiMesh
var _boards: MultiMesh
var _snow: MultiMesh
var _last_shape := PackedFloat32Array()


func _init(plan: WallPlan, depth: float, back_height: float, snowy: bool) -> void:
	name = "Roof"
	_plan = plan
	_depth = depth
	_back_height = back_height
	var count := plan.rafter_spots.size()
	_boards_per_bay = int((_length() - 4.0) / BOARD_STEP)
	var boards := (count - 1) * _boards_per_bay
	_rafters = _batch(Vector3(1.5, RAFTER_HEIGHT, _length()), count)
	_boards = _batch(Vector3(1, 0.75, 5.5), boards)
	if snowy:
		_snow = _batch(Vector3(1, 4.0, BOARD_STEP), boards, Color(0.93, 0.96, 1.0))


func has_landed() -> bool:
	return on_wall and _height < 0.01


func snap() -> void:
	_height = 0.0 if on_wall else LIFTED
	_show_built(1.0 if on_wall else 0.0)


func follow(plate_drop: Callable, delta: float) -> void:
	var target := 1.0 if on_wall else 0.0
	if _built != target:
		_show_built(move_toward(_built, target, delta * Blueprint.BUILD_SPEED))
	if on_wall:
		var was_up := _height >= 0.01
		_speed += 5.0 * delta
		_height = maxf(0.0, _height - _speed * delta)
		if was_up and _height < 0.01:
			landed.emit()
	else:
		_speed = 0.0
		_height = lerpf(_height, LIFTED, 1.0 - exp(-5.0 * delta))
	var shape := PackedFloat32Array([snappedf(_height, 0.0005)])
	shape.append(snappedf(sideways, 0.0005))
	for x in _plan.rafter_spots:
		shape.append(snappedf(plate_drop.call(x), 0.005) if _height < 0.01 else 0.0)
	if shape != _last_shape:
		_last_shape = shape
		_draw(shape)


func _show_built(amount: float) -> void:
	_built = amount
	for batch in _batches:
		Blueprint.show_built(batch, amount)
	built_changed.emit(amount)


func _length() -> float:
	return Vector2(_depth, _plan.plate_top() - _back_height).length() + OVERHANG * 2.0


func _batch(size: Vector3, count: int, paint := Color.TRANSPARENT) -> MultiMesh:
	var box := BoxMesh.new()
	box.size = size * INCH
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = box
	batch.instance_count = count
	var node := MultiMeshInstance3D.new()
	node.multimesh = batch
	var material := Blueprint.lumber(box.size, float(_batches.size()), Blueprint.BATCHED)
	material.set_shader_parameter(&"paint", paint)
	if size.x == 1.0:
		# The stretched ones run along the wall, whatever shape the unstretched box is.
		material.set_shader_parameter(&"axis", 0)
	node.material_override = material
	_batches.append(node)
	# The batch moves without telling the renderer, so give it a box that always fits.
	var reach := Vector3(_plan.width + 24.0, 90.0, _length() + 24.0) * INCH
	node.custom_aabb = AABB(
		Vector3(-reach.x / 2.0, _back_height * INCH - 0.5, OVERHANG * 2.0 * INCH - reach.z), reach
	)
	add_child(node)
	return batch


## Place everything. The first numbers are how high the roof is and how far its front edge
## has moved sideways. The rest are the drop at each rafter.
func _draw(shape: PackedFloat32Array) -> void:
	var lift := Vector3(0, shape[0], 0)
	var slopes: Array[Transform3D] = []
	for index in _plan.rafter_spots.size():
		var x := _plan.rafter_spots[index]
		var top := Vector2(x, _plan.plate_top() - shape[index + 2])
		var front := LumberMesh.to_local_point(_plan, top) + Vector3(shape[1], 0, 0)
		var back := LumberMesh.to_local_point(_plan, Vector2(x, _back_height), -_depth)
		var slope := Transform3D(Basis.looking_at(front - back, Vector3.UP), front + lift)
		slopes.append(slope)
		var middle := Vector3(0, RAFTER_HEIGHT / 2.0, _length() / 2.0 - OVERHANG) * INCH
		_rafters.set_instance_transform(index, slope * Transform3D(Basis.IDENTITY, middle))
	for bay in slopes.size() - 1:
		for index in _boards_per_bay:
			var along := 2.0 + BOARD_STEP * (index + 0.5) - OVERHANG
			var number := bay * _boards_per_bay + index
			_boards.set_instance_transform(number, _across(slopes, bay, along, 0.4))
			if _snow:
				_snow.set_instance_transform(number, _across(slopes, bay, along, 2.8))


## A board from one rafter to the next, so the roof follows a sagging plate.
func _across(slopes: Array[Transform3D], bay: int, along: float, above: float) -> Transform3D:
	var spot := Vector3(0, RAFTER_HEIGHT + above, along) * INCH
	var left := slopes[bay] * spot
	var right := slopes[bay + 1] * spot
	var across := right - left
	var forward := across.cross(slopes[bay].basis.y).normalized()
	var up := forward.cross(across).normalized()
	return Transform3D(Basis(across / INCH, up, forward), (left + right) / 2.0)
