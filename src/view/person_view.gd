class_name PersonView
extends Node3D
## A person sketched in chalk. The crew hop when they work, and jump back when a wall fails.

var _body := Node3D.new()
var _base: Vector3
var _hop: Tween


func _init(shirt: Color, hat: Color, holds_clipboard := false) -> void:
	var trousers := Color("1d4f8c")
	var skin := Color("6f9fd2")
	add_child(_body)
	for side: float in [-1.0, 1.0]:
		_limb(Vector3(side * 0.085, 0.05, 0), Vector3(side * 0.07, 0.70, 0), 0.062, trousers)
		_limb(Vector3(side * 0.085, 0.045, 0), Vector3(side * 0.10, 0.045, 0.10), 0.045, trousers)
		var elbow := Vector3(side * 0.25, 0.92, 0.0)
		_limb(Vector3(side * 0.16, 1.16, 0), elbow, 0.046, shirt)
		_limb(elbow, Vector3(side * 0.14, 0.94, 0.2), 0.038, skin)
	_shape(_tube(0.16, 0.13, 0.42), Vector3(0, 0.90, 0), shirt)
	_shape(_ball(0.16), Vector3(0, 1.10, 0), shirt)
	_shape(_ball(0.115), Vector3(0, 1.36, 0), skin)
	_shape(_ball(0.135), Vector3(0, 1.42, 0), hat)
	_shape(_tube(0.175, 0.175, 0.02), Vector3(0, 1.41, 0.03), hat)
	if holds_clipboard:
		var board := BoxMesh.new()
		board.size = Vector3(0.24, 0.30, 0.02)
		_shape(board, Vector3(0.0, 1.0, 0.24), Blueprint.CHALK)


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


func _shape(mesh: PrimitiveMesh, at: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	var material := ShaderMaterial.new()
	material.shader = Blueprint.FIGURE
	material.set_shader_parameter(&"color", color)
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_body.add_child(node)
	return node


## A rounded arm or leg from one joint to the next.
func _limb(from: Vector3, to: Vector3, thick: float, color: Color) -> void:
	var mesh := CapsuleMesh.new()
	mesh.radius = thick
	mesh.height = from.distance_to(to) + thick * 2.0
	mesh.radial_segments = 12
	mesh.rings = 4
	var node := _shape(mesh, (from + to) / 2.0, color)
	node.quaternion = Quaternion(Vector3.UP, (to - from).normalized())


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
