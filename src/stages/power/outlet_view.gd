class_name OutletView
extends Node3D
## The outlet held out of its box, with a wire for each screw. Brass and silver are on
## opposite sides, and the green one is at the bottom.

const INCH := LumberMesh.INCH
const SCREW_COLORS: Dictionary[OutletWiring.Screw, Color] = {
	OutletWiring.Screw.BRASS: Color("d9ab3c"),
	OutletWiring.Screw.SILVER: Color("dfe5ea"),
	OutletWiring.Screw.GREEN: Color("2f9d57"),
}
const SCREWS: Dictionary[OutletWiring.Screw, Vector3] = {
	OutletWiring.Screw.BRASS: Vector3(1.0, 0.5, 0.0),
	OutletWiring.Screw.SILVER: Vector3(-1.0, 0.5, 0.0),
	OutletWiring.Screw.GREEN: Vector3(-0.75, -1.75, 0.0),
}
const WIRE_COLORS: Dictionary[OutletWiring.Wire, Color] = {
	OutletWiring.Wire.HOT: Color("1d1f24"),
	OutletWiring.Wire.NEUTRAL: Color("f4f4f0"),
	OutletWiring.Wire.GROUND: Color("b87a4b"),
}
## Where a loose wire's end waits.
const LOOSE: Dictionary[OutletWiring.Wire, Vector3] = {
	OutletWiring.Wire.HOT: Vector3(-3.4, 1.6, 0.4),
	OutletWiring.Wire.NEUTRAL: Vector3(-3.6, 0.2, 0.4),
	OutletWiring.Wire.GROUND: Vector3(-3.4, -1.2, 0.4),
}
const BOX_AT := Vector3(-1.2, 0.0, -3.4)

var _outlet: OutletWiring
var _wires: Dictionary[OutletWiring.Wire, WireView] = {}
var _tester := Node3D.new()
var _lamp := MeshInstance3D.new()
var _lamp_ink := StandardMaterial3D.new()
var _tester_ink := Blueprint.ink(Color("3a4652"))


func _init(outlet: OutletWiring) -> void:
	name = "Outlet"
	_outlet = outlet
	position = (WallWiring.outlet_at() + Vector3(0, 0, 5.0)) * INCH
	_box(Vector3(1.4, 2.7, 0.9), Vector3.ZERO, Color("f1f0ea"))
	_box(Vector3(0.9, 4.1, 0.08), Vector3(0, 0, -0.1), WallWiring.STEEL)
	for y: float in [0.72, -0.72]:
		_box(Vector3(0.1, 0.36, 0.05), Vector3(-0.24, y + 0.1, 0.45), Color("2a2f36"))
		_box(Vector3(0.1, 0.28, 0.05), Vector3(0.24, y + 0.1, 0.45), Color("2a2f36"))
		_box(Vector3(0.18, 0.18, 0.05), Vector3(0, y - 0.28, 0.45), Color("2a2f36"))
	for screw in SCREWS:
		var head := CylinderMesh.new()
		head.top_radius = 0.27 * INCH
		head.bottom_radius = 0.27 * INCH
		head.height = 0.22 * INCH
		head.radial_segments = 16
		var metal := StandardMaterial3D.new()
		metal.albedo_color = SCREW_COLORS[screw]
		metal.roughness = 0.45
		head.material = metal
		var node := MeshInstance3D.new()
		node.mesh = head
		node.position = (SCREWS[screw] + Vector3(0, 0, 0.25)) * INCH
		node.rotation.x = PI / 2.0
		add_child(node)
	for wire in WIRE_COLORS:
		_wires[wire] = WireView.new(WIRE_COLORS[wire], 0.0058)
		add_child(_wires[wire])
	_build_tester()
	_build_lamp()
	sync(false, -1)


func screw_boxes() -> Dictionary[StringName, AABB]:
	var found: Dictionary[StringName, AABB] = {}
	for screw in SCREWS:
		var size := Vector3.ONE * 0.9 * INCH
		found[StringName(str(screw))] = AABB(SCREWS[screw] * INCH - size / 2.0, size)
	return found


## In hand is the wire the player picked, or -1.
func sync(tester_out: bool, in_hand: int, live := false, lamp_on := false) -> void:
	for wire in _wires:
		var end: Vector3 = LOOSE[wire]
		var way: Array[Vector3] = [BOX_AT, (end + BOX_AT) / 2.0 + Vector3(-1.0, 0, 0)]
		if wire == in_hand and not _outlet.joined.has(wire):
			end += Vector3(0.9, 0, 1.0)
		if _outlet.joined.has(wire):
			end = SCREWS[_outlet.joined[wire]] + Vector3(0, 0, 0.45)
			# Around the outlet, not through it.
			var side := signf(end.x) * 2.0
			way = [BOX_AT, Vector3(side, end.y - 0.9, -1.2), Vector3(side, end.y, 0.4)]
		way.append(end)
		var points := PackedVector3Array()
		for point in way:
			points.append(point * INCH)
		_wires[wire].draw(points)
	_tester.visible = tester_out
	_tester_ink.albedo_color = FlowDots.ASTRAY if live else Color("3a4652")
	_lamp.visible = not _outlet.joined.is_empty()
	_lamp_ink.albedo_color = Color("fff3b0") if lamp_on else Color("71818f")


func _build_tester() -> void:
	_tester.position = Vector3(3.3, -0.6, 1.0) * INCH
	_tester.rotation.z = 0.5
	add_child(_tester)
	var body := _box(Vector3(0.8, 3.0, 0.7), Vector3.ZERO, Color("e0c93f"), _tester)
	body.name = "Tester"
	_box(Vector3(0.3, 1.0, 0.3), Vector3(0, 2.0, 0), Color("f4f4ef"), _tester)
	var eye := SphereMesh.new()
	eye.radius = 0.22 * INCH
	eye.height = 0.44 * INCH
	eye.material = _tester_ink
	var node := MeshInstance3D.new()
	node.mesh = eye
	node.position = Vector3(0, 0.9, 0.4) * INCH
	_tester.add_child(node)


## A test lamp, so the player sees what an appliance would do.
func _build_lamp() -> void:
	var globe := SphereMesh.new()
	globe.radius = 0.75 * INCH
	globe.height = 1.5 * INCH
	_lamp_ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	globe.material = _lamp_ink
	_lamp.mesh = globe
	_lamp.position = Vector3(3.1, 2.4, 0.5) * INCH
	add_child(_lamp)


func _box(size: Vector3, at: Vector3, color: Color, parent: Node3D = self) -> MeshInstance3D:
	var node := Blueprint.piece(size, at)
	node.material_override = Blueprint.painted(size * INCH, color)
	parent.add_child(node)
	return node
