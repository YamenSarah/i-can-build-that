class_name SideInfill
extends Node3D
## The short studs between the side wall and the sloping rafter above it.
## They are only for show: they pass the side wall what little weight it gets.


func _init(plan: WallPlan, high_end: float) -> void:
	name = "Infill"
	for x in plan.rafter_spots:
		var height := lerpf(0.0, high_end - plan.plate_top(), x / plan.width) - 0.5
		if height < 1.0:
			continue
		var at := Vector3(x - plan.width / 2.0, plan.plate_top() + height / 2.0, 0.0)
		add_child(Blueprint.piece(Vector3(1.5, height, 3.5), at))
