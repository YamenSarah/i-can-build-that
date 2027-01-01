class_name OfficeBase
extends Node3D
## What an office stands on: a gravel pad and skids, still on the plan, and a finished floor.
## The back wall holds up the far end of the rafters, and is built along with the roof.
## The front wall's floor line is zero.

const INCH := LumberMesh.INCH

var _back_wall: Array[MeshInstance3D] = []


func _init(width: float, depth: float, back_height: float) -> void:
	var middle := -depth / 2.0
	var half := width / 2.0
	var floor_size := Vector3(width + 4.0, 0.75, depth + 8.0)
	var panel := Blueprint.piece(floor_size, Vector3(0, -0.4, middle))
	var material := panel.material_override as ShaderMaterial
	material.set_shader_parameter(&"flaky", 1.0)
	material.set_shader_parameter(&"flakes", Blueprint.FLAKES)
	add_child(panel)
	_add(Vector3(width + 4.0, 5.5, 1.5), Vector3(0, -3.5, 3.2))
	_add(Vector3(width + 4.0, 5.5, 1.5), Vector3(0, -3.5, -depth - 3.2))
	for x: float in [-half - 1.2, half + 1.2]:
		_add(Vector3(1.5, 5.5, depth + 5.0), Vector3(x, -3.5, middle))
	for x: float in [-half * 0.75, 0.0, half * 0.75]:
		_add(Vector3(5.5, 3.5, depth + 14.0), Vector3(x, -8.0, middle), false)
	_draw_pad(Vector2(width + 40.0, depth + 44.0) / 2.0, middle)

	_back(Vector3(width, 1.5, 3.5), Vector3(0, 0.75, -depth))
	_back(Vector3(width, 3.0, 3.5), Vector3(0, back_height - 1.5, -depth))
	var studs := int(width / 16.0)
	for index in studs + 1:
		var x := lerpf(-half + 0.75, half - 0.75, float(index) / studs)
		var height := back_height - 4.5
		_back(Vector3(1.5, height, 3.5), Vector3(x, height / 2.0 + 1.5, -depth))


## Turn the back wall from a drawing, at 0, into lumber, at 1.
func show_back_wall(amount: float) -> void:
	for node in _back_wall:
		Blueprint.show_built(node, amount)


func _add(size: Vector3, at: Vector3, built := true) -> MeshInstance3D:
	var node := Blueprint.piece(size, at, built)
	add_child(node)
	return node


func _back(size: Vector3, at: Vector3) -> void:
	_back_wall.append(_add(size, at, false))


## The outline of the gravel, marked on the ground.
func _draw_pad(half: Vector2, middle: float) -> void:
	var corners: Array[Vector2] = [
		Vector2(-half.x, -half.y), Vector2(half.x, -half.y), half, Vector2(-half.x, half.y)
	]
	var points := PackedVector3Array()
	for index in 4:
		for corner: Vector2 in [corners[index], corners[(index + 1) % 4]]:
			points.append(Vector3(corner.x, Dimensions.GROUND, middle + corner.y) * INCH)
	add_child(Blueprint.lines(points))
