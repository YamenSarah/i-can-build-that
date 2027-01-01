class_name FloorFlow
extends Node3D
## Draws how a person's weight gets to the ground: across the sheet to the nearest joists,
## along those to the skids, and down into the gravel.

const INCH := Blueprint.INCH
const FLOW := preload("res://shaders/flow.gdshader")
const ABOVE := 0.4

var _plan: FloorPlan
var _lines: Array[MeshInstance3D] = []
var _used := 0


func _init(plan: FloorPlan) -> void:
	name = "Flow"
	_plan = plan
	visible = false


## Show the weight of someone standing here, in inches, on these joists.
func show_weight(at: Vector2, joists: Array[float]) -> void:
	_used = 0
	if joists.is_empty():
		for line in _lines:
			line.visible = false
		return
	var left := -INF
	var right := INF
	for x in joists:
		if x <= at.x:
			left = maxf(left, x)
		else:
			right = minf(right, x)
	var carries: Dictionary[float, float] = {}
	if left == -INF or right == INF:
		carries[right if left == -INF else left] = 1.0
	else:
		carries[left] = (right - at.x) / (right - left)
		carries[right] = 1.0 - carries[left]
	for x in carries:
		_follow_joist(at, x, carries[x])
	for index in range(_used, _lines.size()):
		_lines[index].visible = false


func _follow_joist(at: Vector2, x: float, share: float) -> void:
	if share < 0.03:
		return
	var mid := FloorPlan.JOIST_TOP - FloorPlan.JOIST_TALL / 2.0
	_line(Vector3(at.x, ABOVE, at.y), Vector3(x, ABOVE, at.y), share)
	_line(Vector3(x, ABOVE, at.y), Vector3(x, mid, at.y), share)
	# The two nearest skids share it, and the nearer one takes more.
	var skids := _plan.skid_zs()
	skids.sort_custom(func(a: float, b: float) -> bool: return absf(a - at.y) < absf(b - at.y))
	var near := skids[0]
	var far := skids[1]
	var to_far := 0.0
	if (at.y - near) * (at.y - far) < 0.0:
		to_far = absf(at.y - near) / absf(near - far)
	for skid: Array in [[near, 1.0 - to_far], [far, to_far]]:
		if skid[1] > 0.03:
			_line(Vector3(x, mid, at.y), Vector3(x, mid, skid[0]), share * skid[1])
			_line(
				Vector3(x, mid, skid[0]),
				Vector3(x, FloorPlan.GRAVEL_TOP - 1.0, skid[0]),
				share * skid[1]
			)


func _line(from: Vector3, to: Vector3, share: float) -> void:
	if _used == _lines.size():
		_lines.append(_new_line())
	var line := _lines[_used]
	_used += 1
	var path := (to - from) * INCH
	line.visible = path.length() > 0.002
	if not line.visible:
		return
	var down := path.normalized()
	var side := down.cross(Vector3.BACK if absf(down.z) < 0.9 else Vector3.UP).normalized()
	var thick := 0.014 + 0.030 * share
	line.transform = Transform3D(
		Basis(side * thick, path, side.cross(down) * thick), (from + to) / 2.0 * INCH
	)
	(line.material_override as ShaderMaterial).set_shader_parameter(&"path_length", path.length())


func _new_line() -> MeshInstance3D:
	var line := MeshInstance3D.new()
	line.mesh = BoxMesh.new()
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = FLOW
	material.render_priority = 5
	line.material_override = material
	add_child(line)
	return line
