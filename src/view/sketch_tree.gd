class_name SketchTree
extends MeshInstance3D
## A bare tree drawn in faint chalk. It grows from a seed, so it always looks the same.

const SIDES := 5
const DEEPEST := 5

var _random := RandomNumberGenerator.new()
var _tool := SurfaceTool.new()


func _init(number: int, tall: float) -> void:
	_random.seed = number
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_branch(Vector3.ZERO, Vector3.UP, tall * 0.30, tall * 0.027, 0)
	mesh = _tool.commit()
	material_override = Blueprint.ink(Blueprint.FAINT)
	cast_shadow = SHADOW_CASTING_SETTING_OFF


func _branch(from: Vector3, toward: Vector3, long: float, thick: float, depth: int) -> void:
	# Each branch is a few short pieces, so it can wander.
	for index in 3:
		var drift := Vector3(_spread(), _spread() * 0.5, _spread()) * (0.10 + depth * 0.05)
		var next := (toward + drift + Vector3.UP * 0.05).normalized()
		var to := from + next * long / 3.0
		_tube(from, to, thick * (1.0 - index * 0.12), thick * (0.88 - index * 0.12))
		from = to
		toward = next
		if depth > 0 and depth < DEEPEST - 1 and _random.randf() < 0.25:
			_fork(from, toward, long * 0.6, thick * 0.45, depth + 2)
	if depth >= DEEPEST:
		return
	var turn := _random.randf() * TAU
	var forks := 3 if depth == 0 else 2
	for index in forks:
		_fork(from, toward, long * _random.randf_range(0.68, 0.9), thick * 0.62, depth + 1, turn)
		turn += TAU / forks


func _fork(
	from: Vector3, toward: Vector3, long: float, thick: float, depth: int, turn := -1.0
) -> void:
	if depth > DEEPEST:
		return
	var spin := turn if turn >= 0.0 else _random.randf() * TAU
	var side := toward.cross(Vector3(0.3, 0.2, 1.0)).normalized().rotated(toward, spin)
	_branch(from, toward.rotated(side, _random.randf_range(0.35, 0.75)), long, thick, depth)


func _spread() -> float:
	return _random.randf_range(-1.0, 1.0)


func _tube(from: Vector3, to: Vector3, wide: float, narrow: float) -> void:
	var side := (to - from).cross(Vector3(0.31, 0.17, 0.94)).normalized()
	var other := side.cross((to - from).normalized())
	for index in SIDES:
		var a := side.rotated(other.cross(side).normalized(), TAU * index / SIDES)
		var b := side.rotated(other.cross(side).normalized(), TAU * (index + 1) / SIDES)
		for corner: Vector3 in [
			from + a * wide,
			from + b * wide,
			to + b * narrow,
			from + a * wide,
			to + b * narrow,
			to + a * narrow
		]:
			_tool.add_vertex(corner)
