class_name RoomView
extends Node3D
## The office cut open like a section drawing: back wall, left wall and floor. The front and
## right walls are only chalk lines, so the camera can look in.

enum Surface { BACK, SIDE, FLOOR }

const INCH := Blueprint.INCH
const HALF := RoomPlan.WIDTH / 2.0
## The room side of the back studs.
const BACK_FACE := -RoomPlan.DEPTH + RoomPlan.STUD_DEPTH / 2.0
const SIDE_START := -1.75
const WINDOW_WHITE := Color(0.95, 0.95, 0.93)
const SHEATHING := Color("a98d63")

## Each surface has its own space: x and y in inches as RoomPlan uses them, and z into the
## room. Scaled, so that children can use inches.
var back := Node3D.new()
var side := Node3D.new()
var floor_space := Node3D.new()


func _init() -> void:
	name = "Room"
	for surface: Surface in Surface.values():
		space(surface).transform = place_of(surface)
		add_child(space(surface))
	_build_floor()
	_build_back()
	_build_side()
	_draw_cut_walls()


static func place_of(surface: Surface) -> Transform3D:
	match surface:
		Surface.BACK:
			return Transform3D(Basis.IDENTITY, Vector3(-HALF, 0, BACK_FACE) * INCH)
		Surface.SIDE:
			var turned := Basis(Vector3.FORWARD, Vector3.UP, Vector3.RIGHT)
			return Transform3D(turned, Vector3(-HALF, 0, SIDE_START) * INCH)
	# On the floor, y runs from the front wall toward the back.
	var flat := Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP)
	return Transform3D(flat, Vector3(-HALF, 0, SIDE_START) * INCH)


func space(surface: Surface) -> Node3D:
	return [back, side, floor_space][surface]


## Where a finger at this point of the screen touches a surface, in its inches. Returns INF if
## it points away from it.
func touch(camera: Camera3D, at: Vector2, surface: Surface, depth := 0.0) -> Vector2:
	var to_local := (global_transform * place_of(surface)).affine_inverse()
	var from := to_local * camera.project_ray_origin(at)
	var along := to_local.basis * camera.project_ray_normal(at)
	if along.z >= -0.001:
		return Vector2.INF
	var hit := from + along * ((depth * INCH - from.z) / along.z)
	return Vector2(hit.x, hit.y) / INCH


## How far back the camera goes to see both walls. An upright phone needs more room.
static func fit(camera: OrbitCamera, distance: float) -> float:
	return distance * (1.2 if camera.keep_aspect == Camera3D.KEEP_WIDTH else 1.0)


## The middle of a surface's spot, in the room's own meters.
static func spot(surface: Surface, at: Vector2, depth := 0.0) -> Vector3:
	return place_of(surface) * (Vector3(at.x, at.y, depth) * INCH)


## A box on a surface. Its back sits at this depth.
static func box(rect: Rect2, depth: float, thick: float, built := true) -> MeshInstance3D:
	var middle := rect.get_center()
	return Blueprint.piece(
		Vector3(rect.size.x, rect.size.y, thick),
		Vector3(middle.x, middle.y, depth + thick / 2.0),
		built
	)


static func painted(rect: Rect2, depth: float, thick: float, color: Color) -> MeshInstance3D:
	var node := box(rect, depth, thick)
	node.material_override = Blueprint.painted(
		Vector3(rect.size.x, rect.size.y, thick) * INCH, color
	)
	return node


## A soft mark on a surface, such as frost or a stain.
static func blotch(rect: Rect2, depth: float, color: Color, ring := 0.0) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = rect.size * INCH
	node.mesh = quad
	var middle := rect.get_center()
	node.position = Vector3(middle.x, middle.y, depth) * INCH
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/blotch.gdshader")
	material.set_shader_parameter(&"color", color)
	material.set_shader_parameter(&"size", quad.size)
	material.set_shader_parameter(&"seed", fposmod(middle.x * 0.7 + middle.y * 0.3, 20.0))
	material.set_shader_parameter(&"ring", ring)
	material.set_shader_parameter(&"roundness", float(rect.size.x < 6.0))
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


static func clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()


func _build_floor() -> void:
	var panel := box(Rect2(-4, -2, RoomPlan.WIDTH + 6, RoomPlan.DEPTH + 4), -0.75, 0.72)
	var material := panel.material_override as ShaderMaterial
	material.set_shader_parameter(&"flaky", 1.0)
	material.set_shader_parameter(&"flakes", Blueprint.FLAKES)
	# The flakes are drawn on the top, which is this box's front.
	panel.mesh = BoxMesh.new()
	var size := Vector3(RoomPlan.WIDTH + 6, 0.72, RoomPlan.DEPTH + 4) * INCH
	(panel.mesh as BoxMesh).size = size
	material.set_shader_parameter(&"size", size)
	material.set_shader_parameter(&"axis", 0)
	panel.rotation.x = PI / 2.0
	floor_space.add_child(panel)


func _build_back() -> void:
	var deep := RoomPlan.STUD_DEPTH
	var wide := RoomPlan.WIDTH
	back.add_child(box(Rect2(0, 0, wide, RoomPlan.BAY_BOTTOM), -deep, deep))
	back.add_child(box(Rect2(0, RoomPlan.BAY_TOP, wide, 3.0), -deep, deep))
	back.add_child(painted(Rect2(0, 0, wide, RoomPlan.BACK_HEIGHT), -deep - 0.5, 0.5, SHEATHING))
	for index in RoomPlan.BAYS + 1:
		var left := RoomPlan.stud(index) - RoomPlan.LUMBER / 2.0
		var tall := RoomPlan.BAY_TOP - RoomPlan.BAY_BOTTOM
		back.add_child(box(Rect2(left, RoomPlan.BAY_BOTTOM, RoomPlan.LUMBER, tall), -deep, deep))


func _build_side() -> void:
	var deep := RoomPlan.STUD_DEPTH
	var hole := RoomPlan.SIDE_WINDOW
	var wide := RoomPlan.SIDE_WIDTH
	var tall := RoomPlan.BAY_TOP - RoomPlan.BAY_BOTTOM
	side.add_child(box(Rect2(0, 0, wide, 1.5), -deep, deep))
	side.add_child(box(Rect2(0, RoomPlan.BAY_TOP, wide, 3.0), -deep, deep))
	for left: float in [0.0, 11.5, hole.position.x - 1.5, hole.end.x, 67.0, wide - 1.5]:
		side.add_child(box(Rect2(left, 1.5, 1.5, tall), -deep, deep))
	side.add_child(
		box(Rect2(hole.position.x, hole.position.y - 1.5, hole.size.x, 1.5), -deep, deep)
	)
	side.add_child(box(Rect2(hole.position.x, hole.end.y, hole.size.x, 5.5), -deep, deep))
	for rect in around_hole():
		side.add_child(painted(rect, -deep - 0.5, 0.5, SHEATHING))
	_build_window(hole.grow(-0.6))


## The side wall without its window, as four rectangles.
static func around_hole(grow := 0.0) -> Array[Rect2]:
	var hole := RoomPlan.SIDE_WINDOW.grow(grow)
	var wide := RoomPlan.SIDE_WIDTH
	return [
		Rect2(0, 0, wide, hole.position.y),
		Rect2(0, hole.end.y, wide, RoomPlan.SIDE_HEIGHT - hole.end.y),
		Rect2(0, hole.position.y, hole.position.x, hole.size.y),
		Rect2(hole.end.x, hole.position.y, wide - hole.end.x, hole.size.y),
	]


func _build_window(rect: Rect2) -> void:
	var bar := 1.8
	var inner := rect.grow(-bar)
	for piece: Rect2 in [
		Rect2(rect.position, Vector2(rect.size.x, bar)),
		Rect2(rect.position.x, inner.end.y, rect.size.x, bar),
		Rect2(rect.position.x, inner.position.y, bar, inner.size.y),
		Rect2(inner.end.x, inner.position.y, bar, inner.size.y),
		Rect2(rect.get_center().x - 0.6, inner.position.y, 1.2, inner.size.y),
	]:
		side.add_child(painted(piece, -3.2, 3.0, WINDOW_WHITE))
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.6, 0.8, 1.0, 0.16)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.08
	var pane := box(inner, -1.8, 0.2)
	pane.material_override = glass
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	side.add_child(pane)


## The front and right walls, as the line where the drawing cuts through them.
func _draw_cut_walls() -> void:
	var right := HALF + 1.0
	var front := 1.0
	var behind := BACK_FACE
	var points := PackedVector3Array()
	for pair: Array in [
		[Vector3(-HALF, 0, front), Vector3(right, 0, front)],
		[Vector3(right, 0, front), Vector3(right, 0, behind)],
		[Vector3(right, 0, behind), Vector3(right, RoomPlan.BACK_HEIGHT, behind)],
		[Vector3(-HALF, 0, front), Vector3(-HALF, RoomPlan.SIDE_HEIGHT, front)],
	]:
		points.append(pair[0] * INCH)
		points.append(pair[1] * INCH)
	add_child(Blueprint.lines(points))
