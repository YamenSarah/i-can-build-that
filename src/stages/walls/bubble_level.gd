class_name BubbleLevel
extends Node3D
## A big sketched level. The bubble sits between the lines when the wall is upright.

const WIDE := 0.9
const TALL := 0.2
const GOOD := Color(0.35, 0.9, 0.45)
## How far off upright pushes the bubble to the end of the glass, in degrees.
const WHOLE := 18.0

var _bubble := MeshInstance3D.new()
var _ink := Blueprint.ink(Blueprint.CHALK)


func _init() -> void:
	name = "BubbleLevel"
	var half := Vector2(WIDE, TALL) / 2.0
	var points := PackedVector3Array()
	var corners: Array[Vector2] = [-half, Vector2(half.x, -half.y), half, Vector2(-half.x, half.y)]
	for index in 4:
		points.append(_flat(corners[index]))
		points.append(_flat(corners[(index + 1) % 4]))
	var gap := RaiseJob.PLUMB / WHOLE * (half.x - 0.09) + 0.09
	for side: float in [-1.0, 1.0]:
		points.append(_flat(Vector2(side * gap, -half.y)))
		points.append(_flat(Vector2(side * gap, half.y)))
	add_child(Blueprint.lines(points, 0.012))
	var back := MeshInstance3D.new()
	var card := BoxMesh.new()
	card.size = Vector3(WIDE, TALL, 0.01)
	back.mesh = card
	back.position.z = -0.02
	back.material_override = Blueprint.ink(Blueprint.PAPER.darkened(0.3))
	back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(back)
	var ball := CapsuleMesh.new()
	ball.radius = 0.055
	ball.height = 0.18
	_bubble.mesh = ball
	_bubble.rotation.z = PI / 2.0
	_bubble.scale.z = 0.2
	_bubble.material_override = _ink
	_bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_bubble)


func show_angle(degrees: float) -> void:
	var off := clampf((degrees - RaiseJob.UPRIGHT) / WHOLE, -1.0, 1.0)
	_bubble.position.x = off * (WIDE / 2.0 - 0.09)
	_ink.albedo_color = (
		GOOD if absf(degrees - RaiseJob.UPRIGHT) <= RaiseJob.PLUMB else Blueprint.CHALK
	)


static func _flat(at: Vector2) -> Vector3:
	return Vector3(at.x, at.y, 0)
