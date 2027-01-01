class_name PanelsView
extends Node3D
## Wall panels and their nails, over an OfficeFrame. They fold with the walls under them.

const INCH := Blueprint.INCH
const THICK := 0.44
const CORNER := 4.1
## Turns a panel made flat so that its flaky face looks out of the wall.
const UPRIGHT := Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN)
const NAIL := Color(0.20, 0.23, 0.32)
## Drawn a little bigger than real, so they can be seen from across the yard.
const HEAD := 0.45

var site: BracingSite
## Panels above and below openings. They go up with the crew.
var show_fillers := false

var _frame: OfficeFrame
var _nodes: Dictionary[StringName, MeshInstance3D] = {}
var _homes: Dictionary[StringName, Transform3D] = {}
var _heading: Dictionary[StringName, float] = {}
var _built: Dictionary[StringName, float] = {}
var _nails := MultiMeshInstance3D.new()
var _nail_homes: Array[Transform3D] = []


func _init(bracing: BracingSite, frame: OfficeFrame) -> void:
	name = "Panels"
	site = bracing
	_frame = frame
	for id in site.spots:
		var panel := site.spots[id]
		_add(id, panel.wall, panel.rect.position.x, panel.rect.end.x)
	var front := WallPlan.front().opening
	_add(&"fill_front_low", &"front", front.position.x, front.end.x, 0.0, front.position.y)
	_add(&"fill_front_high", &"front", front.position.x, front.end.x, front.end.y)
	var side := WallPlan.side().opening
	_add(&"fill_left_low", &"left", side.position.x, side.end.x, 0.0, side.position.y)
	_add(&"fill_left_high", &"left", side.position.x, side.end.x, side.end.y)
	var door := OfficeSizes.DOOR_FROM
	_add(&"fill_right_high", &"right", door, door + OfficeSizes.DOOR_WIDE, OfficeSizes.DOOR_TALL)
	_add(&"fill_right_edge", &"right", 0.0, door)
	var ball := CylinderMesh.new()
	ball.top_radius = HEAD * INCH
	ball.bottom_radius = HEAD * INCH
	ball.height = 0.12 * INCH
	ball.radial_segments = 8
	ball.rings = 0
	var steel := StandardMaterial3D.new()
	steel.albedo_color = NAIL
	ball.material = steel
	_nails.multimesh = MultiMesh.new()
	_nails.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_nails.multimesh.mesh = ball
	_nails.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_nails.custom_aabb = AABB(Vector3(-5, -1, -7), Vector3(10, 5, 12))
	add_child(_nails)
	sync(false)


## One sheet, cut to the slope if the wall has one. With no top, it runs up to the roof.
func _add(
	id: StringName, wall: StringName, from: float, to: float, bottom := 0.0, top := INF
) -> void:
	# The side walls' panels also cover the ends of the front and back walls.
	if wall in [&"left", &"right"]:
		from -= CORNER if is_zero_approx(from) else 0.0
		to += CORNER if is_equal_approx(to, OfficeSizes.SIDE_LENGTH) else 0.0
	var left := minf(top, OfficeFrame.top_at(wall, from)) - bottom
	var right := minf(top, OfficeFrame.top_at(wall, to)) - bottom
	var box := Vector2(to - from - 0.12, maxf(left, right) - 0.12)
	var outline := PackedVector2Array(
		[Vector2.ZERO, Vector2(box.x, 0), Vector2(box.x, right - 0.12), Vector2(0, left - 0.12)]
	)
	var node := MeshInstance3D.new()
	# Up the wall is the flat sheet's own -Z.
	node.mesh = Prism.make(outline, THICK, box, Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP))
	var material := Blueprint.lumber(Vector3(box.x, THICK, box.y) * INCH, 0.0)
	material.set_shader_parameter(&"flaky", 1.0)
	material.set_shader_parameter(&"flakes", Blueprint.FLAKES)
	node.material_override = material
	add_child(node)
	_nodes[id] = node
	_built[id] = 0.0
	_homes[id] = (
		OfficeFrame.place_of(wall)
		* Transform3D(UPRIGHT, on_wall(wall, Vector2((from + to) / 2.0, bottom + box.y / 2.0)))
	)


## A point on a wall's outside face, in the wall's own space and in meters.
static func on_wall(wall: StringName, at: Vector2, out := 0.0) -> Vector3:
	var z := OfficeSizes.WALL_THICK / 2.0 + THICK / 2.0 + out
	return Vector3(at.x - OfficeFrame.length_of(wall) / 2.0, at.y, z) * INCH


## Boxes for tapping panels, in the office's space.
func boxes() -> Dictionary[StringName, AABB]:
	var found: Dictionary[StringName, AABB] = {}
	for id in site.spots:
		found[id] = _homes[id] * _nodes[id].mesh.get_aabb()
	return found


## Show the panels that are up. The others stay drawings, or are left out.
func sync(animate := true) -> void:
	for id in _nodes:
		var up := id in site.panels or (show_fillers and not site.spots.has(id))
		_heading[id] = 1.0 if up else 0.0
		if not animate:
			_show_built(id, _heading[id])
	_draw_nails()
	follow()


func only_show(ids: Array[StringName]) -> void:
	for id in _nodes:
		_nodes[id].visible = id in ids


func show_all() -> void:
	for id in _nodes:
		_nodes[id].visible = true


## Mark a panel's first nails before the spacing is settled.
func show_nails(id: StringName, heights: Array[float]) -> void:
	_nail_homes.clear()
	for height in heights:
		_nail_homes.append(_nail_at(id, Vector2(PanelNailing.INSET, height)))
	_place_nails()


func set_mark(id: StringName, color: Color, amount: float) -> void:
	var material := _nodes[id].material_override as ShaderMaterial
	material.set_shader_parameter(&"mark", color)
	material.set_shader_parameter(&"mark_amount", amount)


func set_beckon(id: StringName, amount: float) -> void:
	(_nodes[id].material_override as ShaderMaterial).set_shader_parameter(&"beckon", amount)


## Move with the walls.
func follow() -> void:
	for id in _nodes:
		_nodes[id].transform = _frame.sway_at(_homes[id].origin) * _homes[id]
	_place_nails()


func _process(delta: float) -> void:
	for id in _nodes:
		if _built[id] != _heading[id]:
			_show_built(id, move_toward(_built[id], _heading[id], delta * Blueprint.BUILD_SPEED))


func _show_built(id: StringName, amount: float) -> void:
	_built[id] = amount
	Blueprint.show_built(_nodes[id], amount)


func _nail_at(id: StringName, at: Vector2) -> Transform3D:
	var panel := site.spots[id]
	var spot := on_wall(panel.wall, panel.rect.position + at, THICK / 2.0)
	return OfficeFrame.place_of(panel.wall) * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), spot)


func _draw_nails() -> void:
	_nail_homes.clear()
	for id in site.panels:
		for nail in PanelNailing.nails_for(site.spots[id].rect.size, site.spacing):
			_nail_homes.append(_nail_at(id, nail))
	_place_nails()


func _place_nails() -> void:
	if _nails.multimesh.instance_count != _nail_homes.size():
		_nails.multimesh.instance_count = _nail_homes.size()
	for index in _nail_homes.size():
		var home := _nail_homes[index]
		_nails.multimesh.set_instance_transform(index, _frame.sway_at(home.origin) * home)
