class_name LevelView
extends Node3D
## A straight board lying across the gravel with a level on it, and its bubble drawn large.

const INCH := Blueprint.INCH
const BOARD := 92.0
const YELLOW := Color("e7c533")
const LIQUID := Color("b6d94c")
const GOOD := Color("6fe08a")
const DARK := Color("10263f")

## The large copy of the glass tube. It turns to face the player.
var readout := Node3D.new()

var _tools := Node3D.new()
var _bubble: MeshInstance3D
var _small_bubble: MeshInstance3D
var _glass: StandardMaterial3D
var _slide: Tween


func _init() -> void:
	name = "Level"
	add_child(_tools)
	add_child(readout)
	_tools.add_child(Blueprint.piece(Vector3(BOARD, 1.5, 3.5), Vector3(0, 0.75, 0)))
	var body := Blueprint.piece(Vector3(24, 2.4, 1.0), Vector3(0, 2.7, 0))
	body.material_override = Blueprint.painted(Vector3(24, 2.4, 1.0) * INCH, YELLOW)
	_tools.add_child(body)
	_small_bubble = _box(Vector3(0.9, 0.7, 1.1), GOOD, 0)
	_small_bubble.position = Vector3(0, 3.0, 0) * INCH
	_tools.add_child(_small_bubble)
	var tube := _box(Vector3(15.0, 4.6, 0.1), DARK, 1)
	readout.add_child(tube)
	var liquid := _box(Vector3(14.2, 3.8, 0.1), LIQUID, 2)
	_glass = liquid.material_override
	readout.add_child(liquid)
	_bubble = _box(Vector3(3.4, 2.5, 0.1), Color.WHITE, 3)
	readout.add_child(_bubble)
	for side: float in [-1.0, 1.0]:
		var line := _box(Vector3(0.28, 4.4, 0.1), DARK, 4)
		line.position.x = side * 2.3 * INCH
		readout.add_child(line)
	visible = false


## Lay the board through this point in inches, with its middle at this height above the plan.
func show_reading(reading: BaseLevel.Reading, middle: Vector2, height: float) -> void:
	visible = true
	var at := (
		Vector2(middle.x, reading.at.y) if reading.along_x else Vector2(reading.at.x, middle.y)
	)
	position = Vector3(at.x, FloorPlan.GRAVEL_TOP + height, at.y) * INCH
	# Turned so that its right end, as the player sees it, is the right or the front of the pad.
	var turn := Basis() if reading.along_x else Basis(Vector3.UP, -PI / 2.0)
	_tools.basis = turn * Basis(Vector3.BACK, atan(reading.rise / 96.0))
	readout.position = Vector3(0, 19.0 * INCH, 0)
	var spot := BaseLevel.bubble(reading.rise)
	_glass.albedo_color = GOOD if BaseLevel.reads_level(reading.rise) else LIQUID
	if _slide:
		_slide.kill()
	_slide = create_tween().set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_bubble.position.x = -spot * 2.0 * INCH
	_slide.tween_property(_bubble, "position:x", spot * 5.2 * INCH, 1.1)
	_small_bubble.position.x = spot * 2.0 * INCH


func _process(_delta: float) -> void:
	if visible and get_viewport().get_camera_3d():
		var eye := get_viewport().get_camera_3d()
		# Keep it about the same size on screen, however far away the player is.
		var size := eye.global_position.distance_to(readout.global_position) * 0.55
		readout.global_basis = eye.global_basis.scaled_local(Vector3.ONE * size)


func _box(size: Vector3, color: Color, layer: int) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size * INCH
	node.mesh = box
	var material := Blueprint.ink(color)
	if layer > 0:
		# Drawn over everything, one layer on top of the next.
		material.no_depth_test = true
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.render_priority = layer + 5
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node
