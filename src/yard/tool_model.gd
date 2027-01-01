class_name ToolModel
extends Node3D
## A tool built from simple shapes, standing upright and facing the player. It is chalk until
## it is in the chest, like everything else on the plan.

const INCH := LumberMesh.INCH
const STEEL := Color("7f8d9c")
const DARK := Color("2b323c")
const RED := Color("b5403a")
const YELLOW := Color("e3bf3c")
const TEAL := Color("2f8f8a")
const CREAM := Color("ece6d6")
const WOOD := Color.TRANSPARENT

## Each shape is a box or a round bar: kind, size in inches, middle, turn in degrees, color.
## A round bar's size is its width at the bottom, its width at the top, and its length.
const SHAPES: Dictionary[StringName, Array] = {
	&"shovel":
	[
		["bar", Vector3(1.4, 1.4, 38), Vector3(0, 8, 0), Vector3.ZERO, WOOD],
		["box", Vector3(5, 1.4, 1.4), Vector3(0, 27.5, 0), Vector3.ZERO, DARK],
		["box", Vector3(8.5, 9, 0.6), Vector3(0, -14, 0.4), Vector3.ZERO, STEEL],
		["box", Vector3(6, 6, 0.6), Vector3(0, -18.5, 0.4), Vector3(0, 0, 45), STEEL],
	],
	&"rake":
	[
		["bar", Vector3(1.2, 1.2, 46), Vector3(0, 4, 0), Vector3.ZERO, WOOD],
		["box", Vector3(14, 1.3, 1.2), Vector3(0, -19, 0.5), Vector3.ZERO, RED],
		["box", Vector3(0.7, 3.2, 0.7), Vector3(-6, -21, 0.8), Vector3.ZERO, STEEL],
		["box", Vector3(0.7, 3.2, 0.7), Vector3(-3, -21, 0.8), Vector3.ZERO, STEEL],
		["box", Vector3(0.7, 3.2, 0.7), Vector3(0, -21, 0.8), Vector3.ZERO, STEEL],
		["box", Vector3(0.7, 3.2, 0.7), Vector3(3, -21, 0.8), Vector3.ZERO, STEEL],
		["box", Vector3(0.7, 3.2, 0.7), Vector3(6, -21, 0.8), Vector3.ZERO, STEEL],
	],
	&"tamper":
	[
		["bar", Vector3(1.4, 1.4, 42), Vector3(0, 3, 0), Vector3.ZERO, YELLOW],
		["bar", Vector3(4, 2.2, 3), Vector3(0, -18, 0), Vector3.ZERO, DARK],
		["box", Vector3(10, 1.4, 10), Vector3(0, -20, 0), Vector3.ZERO, STEEL],
	],
	&"level":
	[
		["box", Vector3(3.4, 44, 1.6), Vector3.ZERO, Vector3.ZERO, RED],
		["box", Vector3(2.0, 4.4, 1.8), Vector3(0, 0, 0), Vector3.ZERO, DARK],
		["bar", Vector3(1.1, 1.1, 3.4), Vector3(0, 0, 0.7), Vector3.ZERO, Color("c8e04a")],
		["box", Vector3(2.0, 3.0, 1.8), Vector3(0, 17, 0), Vector3.ZERO, DARK],
		["box", Vector3(2.0, 3.0, 1.8), Vector3(0, -17, 0), Vector3.ZERO, DARK],
	],
	&"ladder":
	[
		["box", Vector3(1.3, 48, 2.6), Vector3(-7, 0, 0), Vector3.ZERO, STEEL],
		["box", Vector3(1.3, 48, 2.6), Vector3(7, 0, 0), Vector3.ZERO, STEEL],
		["box", Vector3(13, 1.3, 1.6), Vector3(0, -18, 0), Vector3.ZERO, STEEL],
		["box", Vector3(13, 1.3, 1.6), Vector3(0, -9, 0), Vector3.ZERO, STEEL],
		["box", Vector3(13, 1.3, 1.6), Vector3.ZERO, Vector3.ZERO, STEEL],
		["box", Vector3(13, 1.3, 1.6), Vector3(0, 9, 0), Vector3.ZERO, STEEL],
		["box", Vector3(13, 1.3, 1.6), Vector3(0, 18, 0), Vector3.ZERO, STEEL],
	],
	&"tape":
	[
		["box", Vector3(3.2, 3.0, 1.5), Vector3.ZERO, Vector3.ZERO, YELLOW],
		["bar", Vector3(2.0, 2.0, 0.3), Vector3(0, 0.1, 0.8), Vector3(90, 0, 0), DARK],
		["box", Vector3(3.6, 0.25, 0.9), Vector3(3.2, -1.3, 0), Vector3.ZERO, CREAM],
		["box", Vector3(0.2, 0.8, 0.9), Vector3(5, -1.5, 0), Vector3.ZERO, STEEL],
	],
	&"square":
	[
		["box", Vector3(0.9, 7, 1.0), Vector3(-3, 0, 0), Vector3.ZERO, STEEL],
		["box", Vector3(6.2, 0.9, 0.35), Vector3(0, -3, 0), Vector3.ZERO, STEEL],
		["box", Vector3(8.8, 1.0, 0.35), Vector3(0, 0.1, 0), Vector3(0, 0, -45), STEEL],
		["box", Vector3(3.0, 0.6, 0.35), Vector3(-1.5, -1, 0), Vector3.ZERO, STEEL],
	],
	&"pencil":
	[
		["box", Vector3(0.7, 5.4, 0.5), Vector3.ZERO, Vector3(0, 0, -25), RED],
		["bar", Vector3(0.1, 0.65, 1.1), Vector3(-1.36, -2.93, 0), Vector3(0, 0, -25), WOOD],
	],
	&"chalk_line":
	[
		["box", Vector3(2.8, 4.4, 1.3), Vector3(0, 0.6, 0), Vector3.ZERO, TEAL],
		["bar", Vector3(0.8, 2.2, 1.6), Vector3(0, -2.2, 0), Vector3.ZERO, TEAL],
		["bar", Vector3(1.6, 1.6, 0.4), Vector3(0, 0.8, 0.7), Vector3(90, 0, 0), STEEL],
		["box", Vector3(1.9, 0.4, 0.3), Vector3(0.7, 0.8, 1.0), Vector3.ZERO, DARK],
		["bar", Vector3(0.18, 0.18, 2.4), Vector3(0, -4.0, 0), Vector3.ZERO, CREAM],
	],
	&"hammer":
	[
		["bar", Vector3(1.1, 0.9, 11), Vector3(0, -1.5, 0), Vector3.ZERO, WOOD],
		["box", Vector3(3.4, 1.2, 1.2), Vector3(0.2, 4.4, 0), Vector3.ZERO, STEEL],
		["bar", Vector3(1.6, 1.6, 1.1), Vector3(2.3, 4.4, 0), Vector3(0, 0, 90), STEEL],
		["box", Vector3(3.0, 0.5, 1.1), Vector3(-2.6, 4.0, 0), Vector3(0, 0, 25), STEEL],
	],
	&"nail_gun":
	[
		["box", Vector3(2.8, 5.6, 2.6), Vector3(-2, 1.4, 0), Vector3.ZERO, TEAL],
		["box", Vector3(1.3, 2.2, 1.3), Vector3(-2, -2.4, 0), Vector3.ZERO, STEEL],
		["box", Vector3(5.4, 1.7, 1.7), Vector3(1.6, 2.6, 0), Vector3.ZERO, DARK],
		["box", Vector3(6.4, 1.1, 1.0), Vector3(1.4, -1.4, 0), Vector3(0, 0, 18), STEEL],
		["box", Vector3(1.4, 2.8, 1.4), Vector3(3.8, 1.2, 0), Vector3.ZERO, DARK],
	],
	&"finish_nailer":
	[
		["box", Vector3(2.0, 5.2, 2.0), Vector3(-2, 1.4, 0), Vector3.ZERO, RED],
		["box", Vector3(0.7, 2.0, 0.7), Vector3(-2, -2.1, 0), Vector3.ZERO, STEEL],
		["box", Vector3(4.6, 1.4, 1.4), Vector3(1.2, 2.8, 0), Vector3.ZERO, DARK],
		["box", Vector3(5.0, 0.8, 0.7), Vector3(0.8, -1.2, 0), Vector3.ZERO, STEEL],
		["box", Vector3(1.2, 3.4, 1.2), Vector3(3.0, 0.6, 0), Vector3.ZERO, DARK],
	],
	&"drill":
	[
		["box", Vector3(5.2, 2.5, 2.3), Vector3(0.4, 2.4, 0), Vector3.ZERO, TEAL],
		["bar", Vector3(1.9, 1.1, 1.6), Vector3(-3.0, 2.4, 0), Vector3(0, 0, 90), DARK],
		["bar", Vector3(0.4, 0.3, 2.6), Vector3(-5.0, 2.4, 0), Vector3(0, 0, 90), STEEL],
		["box", Vector3(1.7, 4.2, 1.7), Vector3(1.4, -0.9, 0), Vector3(0, 0, 8), DARK],
		["box", Vector3(3.8, 1.6, 2.5), Vector3(1.3, -3.6, 0), Vector3.ZERO, YELLOW],
	],
	&"long_bit":
	[
		["bar", Vector3(0.45, 0.45, 8), Vector3(0, 1.0, 0), Vector3.ZERO, STEEL],
		["bar", Vector3(0.3, 1.1, 2.4), Vector3(0, -3.6, 0), Vector3.ZERO, STEEL],
		["box", Vector3(1.0, 0.3, 0.9), Vector3(0, -1.6, 0), Vector3(0, 0, 25), STEEL],
		["box", Vector3(1.0, 0.3, 0.9), Vector3(0, -0.4, 0), Vector3(0, 0, 25), STEEL],
		["box", Vector3(1.0, 0.3, 0.9), Vector3(0, 0.8, 0), Vector3(0, 0, 25), STEEL],
	],
	&"screwdriver":
	[
		["bar", Vector3(1.3, 1.5, 3.8), Vector3(0, 2.4, 0), Vector3.ZERO, RED],
		["bar", Vector3(0.45, 0.45, 5), Vector3(0, -2, 0), Vector3.ZERO, STEEL],
	],
	&"circular_saw":
	[
		["bar", Vector3(6.6, 6.6, 0.3), Vector3(0, -0.6, 1.0), Vector3(90, 0, 0), STEEL],
		["box", Vector3(8.6, 0.5, 4.4), Vector3(0, -2.3, 0), Vector3.ZERO, DARK],
		["box", Vector3(5.8, 2.8, 1.6), Vector3(0, 1.5, 0.8), Vector3.ZERO, YELLOW],
		["box", Vector3(3.2, 2.2, 2.6), Vector3(0.2, 0.2, -1.3), Vector3.ZERO, DARK],
		["box", Vector3(4.6, 1.2, 1.3), Vector3(1.8, 4.0, 0), Vector3(0, 0, -20), DARK],
	],
	&"handsaw":
	[
		["box", Vector3(8.4, 2.6, 0.25), Vector3(-1.6, 0.3, 0), Vector3(0, 0, 6), STEEL],
		["box", Vector3(1.0, 4.2, 1.0), Vector3(4.4, 0, 0), Vector3.ZERO, WOOD],
		["box", Vector3(2.4, 0.9, 1.0), Vector3(3.5, 2.0, 0), Vector3.ZERO, WOOD],
		["box", Vector3(2.4, 0.9, 1.0), Vector3(3.5, -1.5, 0), Vector3.ZERO, WOOD],
	],
	&"drywall_saw":
	[
		["bar", Vector3(1.5, 1.3, 4), Vector3(0, 2.6, 0), Vector3.ZERO, YELLOW],
		["box", Vector3(1.1, 5.2, 0.25), Vector3(0, -1.8, 0), Vector3.ZERO, STEEL],
		["box", Vector3(0.7, 0.7, 0.25), Vector3(0, -4.4, 0), Vector3(0, 0, 45), STEEL],
	],
	&"utility_knife":
	[
		["box", Vector3(1.5, 5.6, 0.9), Vector3(0, 0.6, 0), Vector3(0, 0, -18), TEAL],
		["box", Vector3(0.6, 1.0, 1.0), Vector3(0.1, 1.2, 0.1), Vector3(0, 0, -18), DARK],
		["box", Vector3(0.9, 1.6, 0.2), Vector3(-1.1, -2.6, 0), Vector3(0, 0, -18), STEEL],
	],
	&"stapler":
	[
		["box", Vector3(7, 1.2, 1.4), Vector3(0, -1.2, 0), Vector3.ZERO, STEEL],
		["box", Vector3(7, 1.0, 1.2), Vector3(0.4, 1.0, 0), Vector3(0, 0, 14), RED],
		["box", Vector3(1.6, 2.6, 1.5), Vector3(-2.8, -0.9, 0), Vector3.ZERO, STEEL],
	],
	&"wire_stripper":
	[
		["box", Vector3(1.1, 5.4, 0.7), Vector3(-1.2, -1.6, 0), Vector3(0, 0, -14), RED],
		["box", Vector3(1.1, 5.4, 0.7), Vector3(1.2, -1.6, 0), Vector3(0, 0, 14), RED],
		["box", Vector3(1.0, 3.2, 0.5), Vector3(-0.45, 2.3, 0), Vector3(0, 0, 8), STEEL],
		["box", Vector3(1.0, 3.2, 0.5), Vector3(0.45, 2.3, 0), Vector3(0, 0, -8), STEEL],
		["bar", Vector3(1.0, 1.0, 0.9), Vector3(0, 0.9, 0), Vector3(90, 0, 0), DARK],
	],
	&"tester":
	[
		["box", Vector3(1.2, 6, 1.0), Vector3(0, 0.8, 0), Vector3.ZERO, YELLOW],
		["box", Vector3(0.5, 3.0, 0.4), Vector3(0.9, 1.6, 0), Vector3.ZERO, DARK],
		["bar", Vector3(0.3, 1.0, 1.6), Vector3(0, -3.0, 0), Vector3.ZERO, Color("e0564c")],
	],
	&"caulk_gun":
	[
		["bar", Vector3(1.9, 1.9, 6.4), Vector3(-0.8, 1.0, 0), Vector3(0, 0, 90), CREAM],
		["bar", Vector3(0.3, 1.0, 1.8), Vector3(-4.9, 1.0, 0), Vector3(0, 0, -90), CREAM],
		["box", Vector3(7, 0.4, 2.2), Vector3(-0.6, -0.1, 0), Vector3.ZERO, DARK],
		["box", Vector3(0.9, 3.4, 0.9), Vector3(3.0, -1.2, 0), Vector3(0, 0, 12), DARK],
		["box", Vector3(0.6, 2.8, 0.7), Vector3(1.7, -1.3, 0), Vector3(0, 0, 24), STEEL],
		["bar", Vector3(0.35, 0.35, 3), Vector3(4.2, 1.0, 0), Vector3(0, 0, 90), STEEL],
	],
	&"taping_knife":
	[
		["box", Vector3(6.4, 2.6, 0.2), Vector3(0, -2.4, 0), Vector3.ZERO, STEEL],
		["box", Vector3(3.2, 1.2, 0.3), Vector3(0, -0.6, 0), Vector3.ZERO, STEEL],
		["bar", Vector3(1.3, 1.4, 4), Vector3(0, 2.0, 0), Vector3.ZERO, TEAL],
	],
	&"roller":
	[
		["bar", Vector3(2.0, 2.0, 7), Vector3(0, 3.2, 0), Vector3(0, 0, 90), CREAM],
		["box", Vector3(0.35, 3.0, 0.35), Vector3(4.0, 1.9, 0), Vector3.ZERO, STEEL],
		["box", Vector3(4.2, 0.35, 0.35), Vector3(2.0, 0.5, 0), Vector3.ZERO, STEEL],
		["bar", Vector3(1.3, 1.1, 4.4), Vector3(0, -2.0, 0), Vector3.ZERO, RED],
	],
	&"brush":
	[
		["box", Vector3(2.8, 2.6, 0.8), Vector3(0, -3.0, 0), Vector3.ZERO, CREAM],
		["box", Vector3(3.0, 1.3, 1.0), Vector3(0, -1.1, 0), Vector3.ZERO, STEEL],
		["box", Vector3(1.3, 4.4, 0.8), Vector3(0, 1.7, 0), Vector3.ZERO, WOOD],
	],
	&"tapping_block":
	[
		["box", Vector3(8, 2.6, 2.2), Vector3.ZERO, Vector3.ZERO, WOOD],
		["box", Vector3(8.1, 0.6, 2.3), Vector3(0, -1.1, 0), Vector3.ZERO, DARK],
	],
}

var id: StringName
## How big it is, in inches, before any scaling.
var extent := Vector3.ZERO

var _shapes: Array[MeshInstance3D] = []


func _init(tool: StringName) -> void:
	id = tool
	name = String(tool)
	var bounds := AABB()
	for row: Array in SHAPES[tool]:
		var node := _shape(row)
		var box := node.transform * node.mesh.get_aabb()
		bounds = box if _shapes.is_empty() else bounds.merge(box)
		_shapes.append(node)
		add_child(node)
	for node in _shapes:
		node.position -= bounds.get_center()
	extent = bounds.size / INCH


## Shrink or grow it to fit a space this wide and tall, in inches.
func fit(space: Vector2) -> void:
	scale = Vector3.ONE * minf(space.x / extent.x, space.y / extent.y)


## From 0 for an outline to 1 for the real tool.
func show_built(amount: float) -> void:
	for node in _shapes:
		Blueprint.show_built(node, amount)


func _shape(row: Array) -> MeshInstance3D:
	var size: Vector3 = row[1]
	var node := MeshInstance3D.new()
	if row[0] == "box":
		var box := BoxMesh.new()
		box.size = size * INCH
		node.mesh = box
	else:
		var bar := CylinderMesh.new()
		bar.bottom_radius = size.x / 2.0 * INCH
		bar.top_radius = size.y / 2.0 * INCH
		bar.height = size.z * INCH
		bar.radial_segments = 20
		bar.rings = 1
		node.mesh = bar
		size = Vector3(maxf(size.x, size.y), size.z, maxf(size.x, size.y))
	var color: Color = row[4]
	if color == WOOD:
		node.material_override = Blueprint.lumber(size * INCH, size.y)
	else:
		node.material_override = Blueprint.painted(size * INCH, color)
	node.position = (row[2] as Vector3) * INCH
	node.rotation_degrees = row[3]
	return node
