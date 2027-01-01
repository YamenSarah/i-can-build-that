class_name SwingDoor
extends Node3D
## A sketch of a door standing where the front of the office will be. If its base leans, it
## swings by itself.

const INCH := Blueprint.INCH
const WIDE := 32.0
const TALL := 74.0
const WIDEST_SWING := 1.25

var _hinge := Node3D.new()
var _swing: Tween


func _init() -> void:
	name = "Door"
	for side: float in [-1.0, 1.0]:
		var x := side * (WIDE / 2.0 + 1.5)
		add_child(
			Blueprint.piece(Vector3(2.5, TALL + 3.0, 3.5), Vector3(x, TALL / 2.0 + 1.5, 0), false)
		)
	add_child(Blueprint.piece(Vector3(WIDE + 5.5, 2.5, 3.5), Vector3(0, TALL + 4.0, 0), false))
	_hinge.position = Vector3(-WIDE / 2.0, 0, 0) * INCH
	add_child(_hinge)
	_hinge.add_child(
		Blueprint.piece(Vector3(WIDE, TALL, 1.5), Vector3(WIDE / 2.0, TALL / 2.0 + 0.8, 0), false)
	)
	var panels := PackedVector3Array()
	for box: Rect2 in [Rect2(5, 7, 22, 27), Rect2(5, 41, 22, 27)]:
		var corners: Array[Vector2] = [
			box.position,
			Vector2(box.end.x, box.position.y),
			box.end,
			Vector2(box.position.x, box.end.y)
		]
		for index in 4:
			for corner: Vector2 in [corners[index], corners[(index + 1) % 4]]:
				panels.append(Vector3(corner.x, corner.y, 0.85) * INCH)
	_hinge.add_child(Blueprint.lines(panels, 0.007))
	var knob := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 1.3 * INCH
	ball.height = 2.6 * INCH
	knob.mesh = ball
	knob.material_override = Blueprint.ink(Blueprint.CHALK)
	knob.position = Vector3(WIDE - 3.5, 37, 2.0) * INCH
	_hinge.add_child(knob)


## Let go of the door. On a level base it stays where it is. Otherwise it swings to the low side.
func let_go(tilt: Vector2, level_enough: bool) -> void:
	if _swing:
		_swing.kill()
	_swing = create_tween()
	if level_enough:
		# A nudge that goes nowhere, to show it was free to move.
		_swing.tween_property(_hinge, "rotation:y", -0.10, 0.35).set_trans(Tween.TRANS_SINE)
		return
	var side := 1.0 if tilt.y > 0.0 else -1.0
	var angle := side * minf(WIDEST_SWING, 0.5 + tilt.length() * 0.35)
	_swing.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_swing.tween_property(_hinge, "rotation:y", angle, 1.3)


func close() -> void:
	if _swing:
		_swing.kill()
	_hinge.rotation.y = 0.0
