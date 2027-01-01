class_name FloorTools
extends RefCounted
## The drill driver and the caulk gun, each with its tip at its own zero.

const INCH := Blueprint.INCH
const STEEL := Color("7d8896")
const DARK := Color("2b3440")
const TEAL := Color("2f8f8a")
const RED := Color("b8483a")


static func drill() -> Node3D:
	var tool := Node3D.new()
	tool.name = "Drill"
	_tube(tool, 0.2, 2.2, Vector3(0, 1.1, 0), STEEL)
	_tube(tool, 0.75, 1.8, Vector3(0, 3.0, 0), DARK)
	_tube(tool, 1.15, 4.6, Vector3(0, 6.2, 0), TEAL)
	_box(tool, Vector3(4.6, 1.5, 1.5), Vector3(3.0, 7.0, 0), DARK)
	_box(tool, Vector3(1.8, 3.2, 2.6), Vector3(5.8, 7.0, 0), TEAL)
	return tool


static func caulk_gun() -> Node3D:
	var tool := Node3D.new()
	tool.name = "CaulkGun"
	var body := Node3D.new()
	body.rotation = Vector3(0.0, 0.0, -0.75)
	tool.add_child(body)
	_tube(body, 0.28, 2.4, Vector3(0, 1.2, 0), Color("e8dcb8"))
	_tube(body, 1.0, 8.0, Vector3(0, 6.3, 0), Color("d9dde2"))
	_tube(body, 1.1, 0.5, Vector3(0, 2.5, 0), RED)
	_tube(body, 1.1, 0.8, Vector3(0, 10.5, 0), RED)
	_box(body, Vector3(4.2, 1.0, 0.8), Vector3(2.2, 11.3, 0), RED)
	_tube(body, 0.16, 5.0, Vector3(0, 13.0, 0), STEEL)
	return tool


static func _tube(tool: Node3D, radius: float, tall: float, at: Vector3, color: Color) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius * INCH
	mesh.bottom_radius = radius * INCH
	mesh.height = tall * INCH
	mesh.radial_segments = 14
	mesh.rings = 0
	_add(tool, mesh, at, color)


static func _box(tool: Node3D, size: Vector3, at: Vector3, color: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size * INCH
	_add(tool, mesh, at, color)


static func _add(tool: Node3D, mesh: Mesh, at: Vector3, color: Color) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at * INCH
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.55
	node.material_override = material
	tool.add_child(node)
