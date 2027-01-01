extends StageBuilt
## The finished gravel base, with the skids on it.


func show_state(_state: BuildState) -> void:
	draw(FloorPlan.new(OfficeSizes.WIDTH, OfficeSizes.DEPTH), self)


static func draw(plan: FloorPlan, into: Node3D) -> void:
	into.add_child(GravelView.finished(plan))
	for index in plan.skid_zs().size():
		into.add_child(Blueprint.piece(plan.skid_size(), plan.skid_at(index)))
