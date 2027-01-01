class_name FurnitureView
extends Node3D
## The furniture, built from simple painted parts and real wood. Sits on the finished floor.

const INCH := Blueprint.INCH
const Item := Furnishing.Item
const WHITE := Color("e9e6dc")
const DARK := Color("33414f")
const TEAL := Color("2f7f86")
const LEAF := Color("5f8f58")
const CLAY := Color("b5694a")

var _furnishing: Furnishing
var _things: Dictionary[Furnishing.Item, Node3D] = {}
var _lamp_light := OmniLight3D.new()
var _shade: MeshInstance3D
var _cord := Node3D.new()


func _init(furnishing: Furnishing) -> void:
	_furnishing = furnishing
	position = Vector3(-RoomView.HALF, 0.6, RoomView.BACK_FACE) * INCH
	add_child(_cord)
	for item: Item in Item.values():
		var thing := Node3D.new()
		thing.visible = false
		add_child(thing)
		_things[item] = thing
	_build_desk(_things[Item.DESK])
	_build_chair(_things[Item.CHAIR])
	_build_lamp(_things[Item.LAMP])
	_build_shelf(_things[Item.SHELF])
	_build_plant(_things[Item.PLANT])
	_build_rug(_things[Item.RUG])


func sync(lamp_is_lit: bool) -> void:
	for item in _things:
		var thing := _things[item]
		thing.visible = _furnishing.placed.has(item)
		if thing.visible:
			var spot := _furnishing.placed[item]
			thing.position = Vector3(spot.at.x, 0, spot.at.y) * INCH
			thing.rotation.y = spot.turns * PI / 2.0
	_lamp_light.visible = lamp_is_lit
	_shade.material_override = (
		Blueprint.ink(Color("ffe3a3")) if lamp_is_lit else Blueprint.painted(Vector3.ONE, WHITE)
	)
	_draw_cord()


## The lamp's cord along the floor, as far as it reaches.
func _draw_cord() -> void:
	RoomView.clear(_cord)
	if not _furnishing.placed.has(Item.LAMP):
		return
	var from := _furnishing.placed[Item.LAMP].at
	var to := Vector2(RoomPlan.OUTLET.x, 2.0)
	if not _furnishing.cord_reaches():
		to = from + (to - from).limit_length(Furnishing.CORD)
	var start := Vector3(from.x, 0.3, from.y) * INCH
	var end := Vector3(to.x, 0.3, to.y) * INCH
	var points := PackedVector3Array([start, end])
	if _furnishing.cord_reaches():
		points.append_array([end, Vector3(to.x, RoomPlan.OUTLET.y - 1.0, 1.0) * INCH])
	var cord := Blueprint.lines(points, 0.008)
	(cord.multimesh.mesh as BoxMesh).material = Blueprint.ink(DARK)
	_cord.add_child(cord)


func _wood(on: Node3D, size: Vector3, at: Vector3) -> void:
	on.add_child(Blueprint.piece(size, at))


func _paint(on: Node3D, size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var node := Blueprint.piece(size, at)
	node.material_override = Blueprint.painted(size * INCH, color)
	on.add_child(node)
	return node


func _round(
	on: Node3D, top: float, foot: float, tall: float, at: Vector3, color: Color
) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = top * INCH
	mesh.bottom_radius = foot * INCH
	mesh.height = tall * INCH
	mesh.radial_segments = 20
	node.mesh = mesh
	node.position = at * INCH
	node.material_override = _flat(color)
	on.add_child(node)
	return node


func _flat(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	return material


func _build_desk(on: Node3D) -> void:
	_wood(on, Vector3(44, 1.5, 22), Vector3(0, 28.5, 0))
	for x: float in [-20.5, 20.5]:
		for z: float in [-9.5, 9.5]:
			_paint(on, Vector3(1.8, 27.7, 1.8), Vector3(x, 13.9, z), DARK)
	_paint(on, Vector3(18, 11, 0.8), Vector3(-4, 38.0, -5), DARK)
	_paint(on, Vector3(16.6, 9.6, 0.1), Vector3(-4, 38.0, -4.5), Blueprint.PAPER.lightened(0.15))
	_paint(on, Vector3(6, 0.5, 5), Vector3(-4, 29.6, -5), DARK)
	_paint(on, Vector3(2, 4, 1), Vector3(-4, 31.5, -5.5), DARK)
	_paint(on, Vector3(13, 0.6, 4.5), Vector3(-4, 29.6, 4), WHITE)
	_round(on, 1.5, 1.3, 3.6, Vector3(14, 31.1, 2), TEAL)


## Its back is away from the wall, so it faces a desk placed there.
func _build_chair(on: Node3D) -> void:
	_paint(on, Vector3(17, 2.2, 16), Vector3(0, 17.5, 0), TEAL)
	_paint(on, Vector3(16, 15, 1.6), Vector3(0, 28.0, 7.6), TEAL)
	for x: float in [-7.2, 7.2]:
		_wood(on, Vector3(1.4, 20, 1.4), Vector3(x, 10.0, 7.2))
		_wood(on, Vector3(1.4, 16.4, 1.4), Vector3(x, 8.2, -6.6))


func _build_lamp(on: Node3D) -> void:
	_round(on, 5.0, 5.2, 1.0, Vector3(0, 0.5, 0), DARK)
	_round(on, 0.5, 0.5, 50.0, Vector3(0, 26, 0), DARK)
	_shade = _round(on, 4.0, 5.6, 9.0, Vector3(0, 54, 0), WHITE)
	_shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lamp_light.position = Vector3(0, 52, 3) * INCH
	_lamp_light.light_color = Color("ffc98a")
	_lamp_light.light_energy = 1.1
	_lamp_light.omni_range = 2.6
	_lamp_light.visible = false
	on.add_child(_lamp_light)


func _build_shelf(on: Node3D) -> void:
	for y: float in [1.0, 15.0, 29.0, 43.0]:
		_wood(on, Vector3(26, 1.0, 11), Vector3(0, y, 0))
	for x: float in [-13.5, 13.5]:
		_wood(on, Vector3(1.0, 46, 11), Vector3(x, 23, 0))
	var colors: Array[Color] = [TEAL, CLAY, WHITE, Color("7f9bb8"), LEAF, DARK]
	for index in 15:
		var tall := 8.0 + index * 7 % 4
		var level := 1.5 + 14.0 * (index / 6)
		var at := Vector3(-10.5 + index % 6 * 2.3, level + tall / 2.0, -0.5)
		_paint(on, Vector3(2.0, tall, 7.5), at, colors[index * 5 % colors.size()])


func _build_plant(on: Node3D) -> void:
	_round(on, 5.5, 4.2, 10.0, Vector3(0, 5, 0), CLAY)
	for index in 9:
		var leaf := MeshInstance3D.new()
		var shape := SphereMesh.new()
		shape.radius = 2.4 * INCH
		shape.height = 20.0 * INCH
		shape.radial_segments = 8
		shape.rings = 6
		leaf.mesh = shape
		leaf.material_override = _flat(LEAF.lightened(index % 3 * 0.1))
		var turn := Basis(Vector3.UP, index * 2.4) * Basis(Vector3.RIGHT, 0.15 + index * 0.05)
		leaf.transform = Transform3D(
			turn, Vector3(0, 10, 0) * INCH + turn * Vector3(0, 9, 0) * INCH
		)
		on.add_child(leaf)


func _build_rug(on: Node3D) -> void:
	_paint(on, Vector3(46, 0.3, 32), Vector3(0, 0.15, 0), Color("8a4b4f"))
	_paint(on, Vector3(40, 0.1, 26), Vector3(0, 0.33, 0), Color("d9c3a0"))
	_paint(on, Vector3(37, 0.1, 23), Vector3(0, 0.38, 0), Color("8a4b4f"))
