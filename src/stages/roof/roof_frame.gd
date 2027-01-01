class_name RoofFrame
extends Node3D
## The office's rafters, roof sheets and metal clips.

const INCH := Blueprint.INCH
const SHEET := 0.75
const SHEET_WIDE := 48.0
const STEEL := Color(0.62, 0.66, 0.72)
## How far the clip's face is from the middle of the wall: half the studs, plus the panel.
const FACE := OfficeSizes.WALL_THICK / 2.0 + 0.5

var spots: PackedFloat32Array
var rafters: Array[MeshInstance3D] = []
var sheets: Array[MeshInstance3D] = []
## All of the front ones, then all of the back ones, like RoofClips.
var clips: Array[MeshInstance3D] = []
var depth := 0.0
## Rafters and sheets, which a storm can carry off together.
var lid := Node3D.new()

var _offset := 0.0


func _init() -> void:
	name = "RoofFrame"
	spots = PackedFloat32Array(WallPlan.front().rafter_spots)
	add_child(lid)
	for index in spots.size():
		var node := MeshInstance3D.new()
		node.material_override = RafterShape.wood(index * 1.7)
		lid.add_child(node)
		rafters.append(node)
	var from := 0.0
	while from < RafterShape.long() - 1.0:
		_add_sheet(from, minf(from + SHEET_WIDE, RafterShape.long()))
		from += SHEET_WIDE
	for joint in spots.size() * 2:
		clips.append(_new_clip(joint))
	set_notch(0.0, 0.75)
	show_sheets(1.0)


## Cut every rafter like this one.
func set_notch(offset: float, notch_depth: float) -> void:
	_offset = offset
	depth = notch_depth
	var mesh := RafterShape.mesh(offset, depth)
	for index in rafters.size():
		rafters[index].mesh = mesh
		rafters[index].transform = home_of(index)
	_place_sheets()


func x_of(index: int) -> float:
	return spots[index] - OfficeSizes.WIDTH / 2.0


func home_of(index: int) -> Transform3D:
	# A notch that misses the wall leaves the rafter sitting on its bottom edge.
	var sits := depth if absf(_offset) < OfficeSizes.WALL_THICK / 2.0 else 0.0
	return RafterShape.resting(x_of(index), sits)


func show_rafters(amount: float, from := 0) -> void:
	for index in range(from, rafters.size()):
		Blueprint.show_built(rafters[index], amount)


func show_sheets(amount: float) -> void:
	for sheet in sheets:
		Blueprint.show_built(sheet, amount)


func _add_sheet(from: float, to: float) -> void:
	var size := Vector3(OfficeSizes.WIDTH - 0.1, SHEET, to - from - 0.15)
	var node := Blueprint.piece(size, Vector3.ZERO)
	var material := node.material_override as ShaderMaterial
	material.set_shader_parameter(&"flaky", 1.0)
	material.set_shader_parameter(&"flakes", Blueprint.FLAKES)
	node.set_meta(&"middle", (from + to) / 2.0)
	lid.add_child(node)
	sheets.append(node)


func _place_sheets() -> void:
	var slope := RafterShape.resting(0.0, depth)
	for sheet in sheets:
		var above := RafterJob.TALL + SHEET / 2.0
		var at := RafterShape.local(sheet.get_meta(&"middle"), above)
		sheet.transform = slope * Transform3D(Basis.IDENTITY, at)


## Which face of the rafter the clip is on: 1 for the right. The last one has no wall to its right.
func side_of(joint: int) -> float:
	return -1.0 if joint % spots.size() == spots.size() - 1 else 1.0


## The corner where a clip's two halves meet, at the top of the wall. Its own X points along
## the wall away from the rafter, and its Z out of the wall.
func clip_corner(joint: int) -> Transform3D:
	var is_back := joint >= spots.size()
	var side := side_of(joint)
	var x := x_of(joint % spots.size()) + side * (RafterShape.THICK / 2.0 + 0.04)
	var at := Vector3(x, OfficeSizes.BACK_TOP, -OfficeSizes.DEPTH - FACE)
	if not is_back:
		at = Vector3(x, OfficeSizes.FRONT_TOP, FACE)
	return Transform3D(Basis.IDENTITY, at * INCH)


## Where the clip's holes are, in the office's space. The first five go into the rafter.
func hole(joint: int, index: int) -> Vector3:
	var out := -1.0 if joint >= spots.size() else 1.0
	var at: Vector3
	if index < RoofClips.HOLES:
		var step := index
		at = Vector3(0, 1.0 + 0.75 * step, out * (0.45 + 0.75 * (step % 2)))
	else:
		var step := index - RoofClips.HOLES
		at = Vector3(side_of(joint) * (0.45 + 0.75 * (step % 2)), -0.9 - 0.75 * step, 0)
	return clip_corner(joint) * (at * INCH)


func _new_clip(joint: int) -> MeshInstance3D:
	var out := -1.0 if joint >= spots.size() else 1.0
	var side := side_of(joint)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for plate: Array in [
		[Vector3(0.06, 6.2, 1.7), Vector3(0, 1.6, out * 0.85)],
		[Vector3(1.7, 4.8, 0.06), Vector3(side * 0.85, -2.3, 0)],
	]:
		var box := BoxMesh.new()
		box.size = plate[0] * INCH
		tool.append_from(box, 0, Transform3D(Basis.IDENTITY, plate[1] * INCH))
	var metal := StandardMaterial3D.new()
	metal.albedo_color = STEEL
	metal.roughness = 0.4
	metal.cull_mode = BaseMaterial3D.CULL_DISABLED
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = metal
	node.transform = clip_corner(joint)
	node.visible = false
	add_child(node)
	return node
