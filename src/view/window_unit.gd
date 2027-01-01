class_name WindowUnit
extends Node3D
## The window or door itself. It is a drawing while it waits beside the wall, then
## slides in and becomes real. It cracks if the wall sags onto it.

signal broke

const INCH := LumberMesh.INCH
const FRAME_COLOR := Color(0.95, 0.95, 0.93)

enum Place { WAITING, IN_WALL, BLOCKED, FALLEN }

var cracked := false:
	set(value):
		if value and not cracked:
			broke.emit()
		cracked = value
var place := Place.WAITING

var _cracks := MeshInstance3D.new()
var _pieces: Array[MeshInstance3D] = []
## 0 is a drawing and 1 is the real window.
var _built := 0.0
var _plan: WallPlan
var _size: Vector2


func _init(plan: WallPlan) -> void:
	name = "Window"
	_plan = plan
	_size = plan.opening.size - Vector2(1.0, 1.0)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.6, 0.8, 1.0, 0.16)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.08
	glass.metallic_specular = 0.8
	var bar := 2.0
	var half := _size / 2.0
	_box(Vector3(_size.x, bar, 3.0), Vector3(0, half.y - bar / 2.0, 0), FRAME_COLOR)
	_box(Vector3(_size.x, bar, 3.0), Vector3(0, -half.y + bar / 2.0, 0), FRAME_COLOR)
	_box(Vector3(bar, _size.y - bar * 2.0, 3.0), Vector3(half.x - bar / 2.0, 0, 0), FRAME_COLOR)
	_box(Vector3(bar, _size.y - bar * 2.0, 3.0), Vector3(-half.x + bar / 2.0, 0, 0), FRAME_COLOR)
	_box(Vector3(1.2, _size.y - bar * 2.0, 1.6), Vector3.ZERO, FRAME_COLOR)
	var pane := MeshInstance3D.new()
	var sheet := BoxMesh.new()
	sheet.size = Vector3(_size.x - bar * 2.0, _size.y - bar * 2.0, 0.3) * INCH
	pane.mesh = sheet
	pane.material_override = glass
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pane)
	if not plan.has_sill:
		# A door: solid panels at the bottom, and a handle on each side.
		var panel := Color("2f7f86")
		_box(Vector3(_size.x - 4.0, 24.0, 1.4), Vector3(0, -half.y + 14.0, 0), panel)
		_box(Vector3(1.0, 6.0, 3.4), Vector3(3.0, -4.0, 0), panel)
		_box(Vector3(1.0, 6.0, 3.4), Vector3(-3.0, -4.0, 0), panel)
	_cracks.mesh = _crack_mesh()
	_cracks.visible = false
	add_child(_cracks)


func _box(size: Vector3, at: Vector3, color: Color) -> void:
	var node := Blueprint.piece(size, at, false)
	node.material_override = Blueprint.painted(size * INCH, color)
	add_child(node)
	_pieces.append(node)


func _show_built(amount: float) -> void:
	_built = amount
	for node in _pieces:
		Blueprint.show_built(node, amount)


## Jagged lines spreading from the top middle, where the wall presses down.
func _crack_mesh() -> ArrayMesh:
	var random := RandomNumberGenerator.new()
	random.seed = 12
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var limit := _size / 2.0 - Vector2(2, 2)
	for pane: float in [-1.0, 1.0]:
		for index in 9:
			var at := Vector2(pane * _size.x * 0.19, limit.y)
			var angle := -PI * (0.08 + 0.84 * index / 8.0)
			for step in 9:
				angle += random.randf_range(-0.35, 0.35)
				var next := at + Vector2.from_angle(angle) * random.randf_range(3.0, 8.0)
				next = next.clamp(-limit, limit)
				_crack_line(tool, at, next, 0.28 - step * 0.02)
				at = next
	var mesh := tool.commit()
	var white := StandardMaterial3D.new()
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	white.cull_mode = BaseMaterial3D.CULL_DISABLED
	white.albedo_color = Color(1, 1, 1)
	mesh.surface_set_material(0, white)
	return mesh


func _crack_line(tool: SurfaceTool, from: Vector2, to: Vector2, thick: float) -> void:
	var side := (to - from).orthogonal().normalized() * thick / 2.0
	for corner: Vector2 in [from - side, from + side, to + side, from - side, to + side, to - side]:
		tool.add_vertex(Vector3(corner.x, corner.y, 0.4) * INCH)


func _target() -> Transform3D:
	var middle := LumberMesh.to_local_point(_plan, _plan.opening.get_center())
	match place:
		Place.IN_WALL:
			return Transform3D(Basis.IDENTITY, middle)
		Place.BLOCKED:
			return Transform3D(Basis.IDENTITY, middle + Vector3(0, 0, 0.35))
		Place.FALLEN:
			return Transform3D(Basis(Vector3.RIGHT, -PI / 2.0 + 0.04), Vector3(0, 0.03, 0.85))
	return Transform3D(
		Basis(Vector3.UP, -0.5) * Basis(Vector3.RIGHT, -0.12),
		Vector3((_plan.width + _size.x) / 2.0 * INCH + 0.4, _size.y / 2.0 * INCH - 0.28, 0.45)
	)


func snap() -> void:
	transform = _target()
	_show_built(0.0 if place == Place.WAITING else 1.0)


func _process(delta: float) -> void:
	transform = transform.interpolate_with(_target(), 1.0 - exp(-7.0 * delta))
	_cracks.visible = cracked
	var target := 0.0 if place == Place.WAITING else 1.0
	if _built != target:
		_show_built(move_toward(_built, target, delta * Blueprint.BUILD_SPEED))
