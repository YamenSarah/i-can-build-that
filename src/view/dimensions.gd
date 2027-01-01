class_name Dimensions
extends Node3D
## The wall's own sizes, written beside it the way a plan does.

const INCH := LumberMesh.INCH
## The ground, in inches below the floor.
const GROUND := -10.4


func _init(plan: WallPlan, with_height := true) -> void:
	name = "Dimensions"
	var half := plan.width / 2.0
	var near := 29.0
	_measure(Vector3(-half, GROUND, near), Vector3(half, GROUND, near))
	var across := Blueprint.words(Blueprint.feet(plan.width), 0.17)
	across.position = Vector3(0, GROUND, near + 6.5) * INCH
	across.rotation.x = -PI / 2.0
	add_child(across)
	if not with_height:
		return
	var left := -half - 10.0
	_measure(Vector3(left, 0, 2), Vector3(left, plan.plate_top(), 2))
	var up := Blueprint.words(Blueprint.feet(plan.plate_top()), 0.17)
	up.position = Vector3(left - 4.5, plan.plate_top() * 0.45, 2) * INCH
	up.rotation.z = PI / 2.0
	add_child(up)


## A line with a slash across each end.
func _measure(from: Vector3, to: Vector3) -> void:
	var flat := is_equal_approx(from.y, to.y)
	var slash := Vector3(1.6, 0.0, -1.6) if flat else Vector3(1.6, 1.6, 0.0)
	var points := PackedVector3Array()
	for point: Vector3 in [from, to, from - slash, from + slash, to - slash, to + slash]:
		points.append(point * INCH)
	add_child(Blueprint.lines(points, 0.007))
