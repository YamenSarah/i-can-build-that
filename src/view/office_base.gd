class_name OfficeBase
extends Node3D
## What an office stands on: gravel pad, skids and floor, plus the back wall that holds up
## the far end of the rafters. The front wall's floor line is zero.

const INCH := LumberMesh.INCH


func _init(width: float, depth: float, back_height: float) -> void:
	var middle := -depth / 2.0
	var half := width / 2.0
	var wood := Color(0.74, 0.58, 0.39)
	_box(Vector3(width + 4.0, 0.75, depth + 8.0), Vector3(0, -0.4, middle), Color(0.79, 0.66, 0.46))
	_box(Vector3(width + 4.0, 5.5, 1.5), Vector3(0, -3.5, 3.2), wood)
	_box(Vector3(width + 4.0, 5.5, 1.5), Vector3(0, -3.5, -depth - 3.2), wood)
	for x: float in [-half - 1.2, half + 1.2]:
		_box(Vector3(1.5, 5.5, depth + 5.0), Vector3(x, -3.5, middle), wood)
	for x: float in [-half * 0.75, 0.0, half * 0.75]:
		_box(Vector3(5.5, 3.5, depth + 14.0), Vector3(x, -8.0, middle), Color(0.45, 0.42, 0.30))
	_box(Vector3(width + 40.0, 4, depth + 44.0), Vector3(0, -11.7, middle), Color(0.60, 0.59, 0.56))

	var color := Color(0.70, 0.56, 0.39)
	_box(Vector3(width, 1.5, 3.5), Vector3(0, 0.75, -depth), color)
	_box(Vector3(width, 3.0, 3.5), Vector3(0, back_height - 1.5, -depth), color)
	var studs := int(width / 16.0)
	for index in studs + 1:
		var x := lerpf(-half + 0.75, half - 0.75, float(index) / studs)
		var height := back_height - 4.5
		_box(Vector3(1.5, height, 3.5), Vector3(x, height / 2.0 + 1.5, -depth), color)


func _box(size: Vector3, at: Vector3, color: Color) -> void:
	var node := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size * INCH
	node.mesh = box
	node.position = at * INCH
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	node.material_override = material
	add_child(node)
