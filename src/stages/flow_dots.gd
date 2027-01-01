class_name FlowDots
extends Node3D
## Drops that run along paths, for water and for power. Ones that go where they should not
## are red, and show through whatever is in front of them.

const WATER := Color("5cc8ff")
const POWER := Color("ffe45c")
const ASTRAY := Color("ff5a6a")

## Meters in a second.
var speed := 0.8

var _paths: Array[PackedVector3Array] = []
var _lengths: Array[float] = []
var _astray: Array[bool] = []
var _dots: Array[int] = []
var _batches: Array[MultiMesh] = []
var _time := 0.0


func _init(color: Color, size := 0.008, see_through := false) -> void:
	for astray: bool in [false, true]:
		var drop := SphereMesh.new()
		drop.radius = size
		drop.height = size * 2.0
		drop.radial_segments = 8
		drop.rings = 4
		var ink := Blueprint.ink(ASTRAY if astray else color)
		ink.no_depth_test = astray or see_through
		ink.render_priority = 2
		drop.material = ink
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = drop
		_batches.append(batch)
		var node := MultiMeshInstance3D.new()
		node.multimesh = batch
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# The dots move without telling the renderer, so give them a box that always fits.
		node.custom_aabb = AABB(Vector3.ONE * -6.0, Vector3.ONE * 12.0)
		add_child(node)


func clear() -> void:
	_paths.clear()
	_lengths.clear()
	_astray.clear()
	_dots.clear()
	_count()


## Send this many dots along a path, spread out evenly. Points are in meters.
func add_path(points: PackedVector3Array, dots: int, astray := false) -> void:
	_paths.append(points)
	_lengths.append(length_of(points))
	_astray.append(astray)
	_dots.append(dots)
	_count()


func path_count(astray: bool) -> int:
	return _astray.count(astray)


static func length_of(points: PackedVector3Array) -> float:
	var total := 0.0
	for index in range(1, points.size()):
		total += points[index - 1].distance_to(points[index])
	return total


## The start of a path, cut off after this many meters.
static func cut(points: PackedVector3Array, length: float) -> PackedVector3Array:
	var found := PackedVector3Array([points[0]])
	for index in range(1, points.size()):
		var step := points[index - 1].distance_to(points[index])
		if length <= step:
			found.append(points[index - 1].lerp(points[index], length / maxf(step, 0.0001)))
			break
		found.append(points[index])
		length -= step
	return found


func _count() -> void:
	for astray: bool in [false, true]:
		var total := 0
		for index in _paths.size():
			if _astray[index] == astray:
				total += _dots[index]
		_batches[int(astray)].instance_count = total
	_move()


func _process(delta: float) -> void:
	if not _paths.is_empty() and is_visible_in_tree():
		_time += delta
		_move()


func _move() -> void:
	var next: Array[int] = [0, 0]
	for index in _paths.size():
		# Neighboring paths start out of step, so the drops do not fall in rows.
		var start := fposmod(index * 0.618, 1.0)
		for dot in _dots[index]:
			var along := fposmod(
				(start + dot) / _dots[index] + _time * speed / maxf(_lengths[index], 0.01), 1.0
			)
			var batch := int(_astray[index])
			_batches[batch].set_instance_transform(next[batch], _place(index, along))
			next[batch] += 1


func _place(index: int, along: float) -> Transform3D:
	var points := _paths[index]
	var left := along * _lengths[index]
	for end in range(1, points.size()):
		var step := points[end - 1].distance_to(points[end])
		if left <= step or end == points.size() - 1:
			var way := (points[end] - points[end - 1]).normalized()
			var turn := Basis(Quaternion(Vector3.UP, way)) if way.y > -0.999 else Basis.IDENTITY
			var at := points[end - 1].lerp(points[end], clampf(left / maxf(step, 0.0001), 0.0, 1.0))
			return Transform3D(turn.scaled_local(Vector3(1.0, 2.2, 1.0)), at)
		left -= step
	return Transform3D(Basis.IDENTITY, points[0])
