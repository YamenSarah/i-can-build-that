class_name PersonView
extends Node3D
## A simple site person. The crew hop when they work, and jump back when a wall fails.

var _body := Node3D.new()
var _base: Vector3
var _hop: Tween


func _init(shirt: Color, hat: Color, holds_clipboard := false) -> void:
	var skin := Color(0.62, 0.44, 0.33)
	add_child(_body)
	_shape(_tube(0.11, 0.11, 0.72), Vector3(0, 0.36, 0), Color(0.22, 0.27, 0.36))
	_shape(_tube(0.13, 0.17, 0.52), Vector3(0, 0.96, 0), shirt)
	_shape(_ball(0.13), Vector3(0, 1.36, 0), skin)
	_shape(_tube(0.10, 0.155, 0.12), Vector3(0, 1.47, 0), hat)
	_shape(_tube(0.19, 0.19, 0.02), Vector3(0, 1.41, 0.02), hat)
	for side: float in [-1.0, 1.0]:
		_shape(_tube(0.045, 0.045, 0.46), Vector3(side * 0.2, 0.96, 0.05), shirt.darkened(0.15))
	if holds_clipboard:
		var board := BoxMesh.new()
		board.size = Vector3(0.22, 0.28, 0.02)
		_shape(board, Vector3(0.12, 1.0, 0.2), Color(0.55, 0.38, 0.22))
		var paper := BoxMesh.new()
		paper.size = Vector3(0.18, 0.23, 0.022)
		_shape(paper, Vector3(0.12, 0.99, 0.202), Color(0.97, 0.97, 0.94))


func stand_at(spot: Vector3, facing: float) -> void:
	_base = spot
	position = spot
	rotation.y = facing


func hop(times := 2) -> void:
	_start_hop()
	for count in times:
		_hop.tween_property(_body, "position:y", 0.12, 0.09).set_ease(Tween.EASE_OUT)
		_hop.tween_property(_body, "position:y", 0.0, 0.11).set_ease(Tween.EASE_IN)


func jump_back() -> void:
	_start_hop()
	_hop.tween_property(self, "position", _base + basis * Vector3(0, 0, -0.45), 0.25)
	_hop.parallel().tween_property(_body, "position:y", 0.2, 0.12)
	_hop.tween_property(_body, "position:y", 0.0, 0.12)


func return_to_work() -> void:
	_start_hop()
	_hop.tween_property(self, "position", _base, 0.4)


func _start_hop() -> void:
	if _hop:
		_hop.kill()
	_hop = create_tween().set_trans(Tween.TRANS_QUAD)


func _shape(mesh: PrimitiveMesh, at: Vector3, color: Color) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	node.material_override = material
	_body.add_child(node)


func _tube(top: float, bottom: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 12
	mesh.rings = 0
	return mesh


func _ball(radius: float) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 14
	mesh.rings = 7
	return mesh
