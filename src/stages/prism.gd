class_name Prism
extends RefCounted
## Cuts a flat outline out of sheet or lumber, for pieces that are not plain boxes.


## The outline is in inches, and so is the thickness. Turn says which way the outline's X and Y
## and the thickness point. The mesh is centered on the middle of a box of this size.
static func make(outline: PackedVector2Array, thick: float, box: Vector2, turn: Basis) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := Vector3(box.x, box.y, 0.0) / 2.0
	var corners := Geometry2D.triangulate_polygon(outline)
	for side: float in [-1.0, 1.0]:
		var lift := Vector3(0, 0, side * thick / 2.0)
		for index in range(0, corners.size(), 3):
			var face: Array[Vector3] = []
			for step in 3:
				var point := outline[corners[index + step]]
				face.append(turn * (Vector3(point.x, point.y, 0) - half + lift))
			_triangle(tool, face, turn * Vector3(0, 0, side))
	var middle := Vector3(0, 0, thick / 2.0)
	var turning := -1.0 if Geometry2D.is_polygon_clockwise(outline) else 1.0
	for index in outline.size():
		var from := outline[index]
		var to := outline[(index + 1) % outline.size()]
		var along := (to - from).normalized() * turning
		var out := turn * Vector3(along.y, -along.x, 0)
		var near := Vector3(from.x, from.y, 0) - half
		var far := Vector3(to.x, to.y, 0) - half
		_triangle(tool, [turn * (near - middle), turn * (far - middle), turn * (far + middle)], out)
		_triangle(
			tool, [turn * (near - middle), turn * (far + middle), turn * (near + middle)], out
		)
	return tool.commit()


static func _triangle(tool: SurfaceTool, face: Array[Vector3], normal: Vector3) -> void:
	# Godot draws the side whose corners run clockwise.
	if (face[1] - face[0]).cross(face[2] - face[0]).dot(normal) > 0.0:
		face = [face[0], face[2], face[1]]
	for point in face:
		tool.set_normal(normal)
		tool.add_vertex(point * Blueprint.INCH)
