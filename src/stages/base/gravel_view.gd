class_name GravelView
extends MeshInstance3D
## The gravel bed in 3D, with the board frame around it. Redraws itself when the gravel moves.

const INCH := Blueprint.INCH
const SHADER := preload("res://shaders/gravel.gdshader")
## Heaps this high are drawn as pale as they get.
const PALE_AT := 2.6

var _pad: GravelPad
## The heights being drawn, which trail behind the real ones while the gravel settles.
var _drawn: GravelPad
var _columns := GravelPad.ACROSS + 1
var _rows := GravelPad.DEEP + 1
var _material := ShaderMaterial.new()
var _stale := false


func _init(pad: GravelPad) -> void:
	name = "Gravel"
	_pad = pad
	_drawn = GravelPad.new(pad.area, RandomNumberGenerator.new())
	_drawn.heights = pad.heights.duplicate()
	mesh = ArrayMesh.new()
	_material.shader = SHADER
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	position.y = FloorPlan.GRAVEL_TOP * INCH
	_draw()
	_add_frame()


## A flat bed for scenes where the base is finished.
static func finished(plan: FloorPlan) -> GravelView:
	var pad := GravelPad.new(plan.pad(), RandomNumberGenerator.new())
	pad.heights.fill(0.0)
	pad.packed.fill(true)
	return GravelView.new(pad)


func show_built(amount: float) -> void:
	_material.set_shader_parameter(&"built", amount)


## Ask for a fresh drawing. However often the rake moves, this happens once a frame.
func redraw() -> void:
	_drawn.heights = _pad.heights.duplicate()
	_stale = true


## Draw the gravel partway from how it was to how it is, at 1.
func redraw_settling(before: PackedFloat32Array, along: float) -> void:
	for index in before.size():
		_drawn.heights[index] = lerpf(before[index], _pad.heights[index], along)
	_stale = true


func _process(_delta: float) -> void:
	if _stale:
		_stale = false
		_draw()


func _draw() -> void:
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	var step := _pad.area.size / Vector2(_columns - 1, _rows - 1)
	for row in _rows:
		for column in _columns:
			var at := _pad.area.position + Vector2(column, row) * step
			var height := _drawn.height_at(at)
			points.append(Vector3(at.x, height, at.y) * INCH)
			var patch := _pad.patch_at(at.clamp(_pad.area.position, _pad.area.end - Vector2.ONE))
			var hard := 1.0 if _pad.packed[patch] else 0.0
			colors.append(Color(clampf(height / PALE_AT, -1.0, 1.0) * 0.5 + 0.5, hard, 0.0))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = _normals(points)
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = _triangles()
	var surface := mesh as ArrayMesh
	surface.clear_surfaces()
	surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)


func _normals(points: PackedVector3Array) -> PackedVector3Array:
	var normals := PackedVector3Array()
	for row in _rows:
		for column in _columns:
			var here := row * _columns
			var left := points[here + maxi(column - 1, 0)]
			var right := points[here + mini(column + 1, _columns - 1)]
			var behind := points[maxi(row - 1, 0) * _columns + column]
			var ahead := points[mini(row + 1, _rows - 1) * _columns + column]
			normals.append((ahead - behind).cross(right - left).normalized())
	return normals


func _triangles() -> PackedInt32Array:
	var order := PackedInt32Array()
	for row in _rows - 1:
		for column in _columns - 1:
			var corner := row * _columns + column
			var below := corner + _columns
			for index: int in [corner, corner + 1, below, corner + 1, below + 1, below]:
				order.append(index)
	return order


## Boards on edge around the bed. Their tops are the height to rake to.
func _add_frame() -> void:
	var area := _pad.area
	var middle := area.get_center()
	var tall := 5.5
	var y := -tall / 2.0 + 0.1
	for side: float in [-1.0, 1.0]:
		var x := side * (area.size.x / 2.0 + 0.75)
		add_child(Blueprint.piece(Vector3(1.5, tall, area.size.y + 3.0), Vector3(x, y, middle.y)))
		var z := middle.y + side * (area.size.y / 2.0 + 0.75)
		add_child(Blueprint.piece(Vector3(area.size.x, tall, 1.5), Vector3(0, y, z)))
