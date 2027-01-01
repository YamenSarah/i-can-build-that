class_name BaseTools
extends RefCounted
## The rake and the hand tamper, at real sizes. Each one stands on its own origin.

const INCH := Blueprint.INCH
const STEEL := Color("7d8896")
const RED := Color("b8483a")


static func rake() -> Node3D:
	var tool := Node3D.new()
	tool.name = "Rake"
	var wide := GravelPad.RAKE_HALF * 2.0
	tool.add_child(_part(Vector3(wide, 1.2, 1.0), Vector3(0, 2.8, 0), RED))
	for tooth in 11:
		var x := lerpf(-0.5, 0.5, tooth / 10.0) * (wide - 1.0)
		tool.add_child(_part(Vector3(0.45, 2.6, 0.45), Vector3(x, 1.3, 0), STEEL))
	var handle := Blueprint.piece(Vector3(1.2, 58, 1.2), Vector3.ZERO)
	var arm := Node3D.new()
	arm.position = Vector3(0, 3.2, 0) * INCH
	arm.rotation.x = deg_to_rad(52.0)
	handle.position = Vector3(0, 29, 0) * INCH
	arm.add_child(handle)
	tool.add_child(arm)
	return tool


static func tamper() -> Node3D:
	var tool := Node3D.new()
	tool.name = "Tamper"
	tool.add_child(_part(Vector3(10, 1.0, 10), Vector3(0, 0.5, 0), STEEL))
	tool.add_child(_part(Vector3(2.4, 4.0, 2.4), Vector3(0, 3.0, 0), STEEL))
	tool.add_child(Blueprint.piece(Vector3(1.4, 42, 1.4), Vector3(0, 25, 0)))
	return tool


static func _part(size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var node := Blueprint.piece(size, at)
	node.material_override = Blueprint.painted(size * INCH, color)
	return node
