class_name SideInfill
extends Node3D
## The short studs between the side wall and the sloping rafter above it.
## They are only for show: they pass the side wall what little weight it gets.


func _init(plan: WallPlan, high_end: float) -> void:
	name = "Infill"
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.70, 0.56, 0.39)
	material.roughness = 1.0
	for x in plan.rafter_spots:
		var height := lerpf(0.0, high_end - plan.plate_top(), x / plan.width) - 0.5
		if height < 1.0:
			continue
		var box := BoxMesh.new()
		box.size = Vector3(1.5, height, 3.5) * LumberMesh.INCH
		var node := MeshInstance3D.new()
		node.mesh = box
		node.material_override = material
		node.position = LumberMesh.to_local_point(plan, Vector2(x, plan.plate_top() + height / 2.0))
		add_child(node)
