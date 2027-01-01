extends StageBuilt
## The finished floor. Joists in the middle are left out, because nothing can see them.


func show_state(_state: BuildState) -> void:
	draw(FloorPlan.new(OfficeSizes.WIDTH, OfficeSizes.DEPTH), self)


static func draw(plan: FloorPlan, into: Node3D) -> void:
	for index in 2:
		into.add_child(Blueprint.piece(plan.rim_size(), plan.rim_at(index)))
	for index: int in [0, plan.joist_count() - 1]:
		into.add_child(Blueprint.piece(plan.joist_size(), plan.joist_at(index)))
	for sheet in plan.sheets():
		into.add_child(FloorView.sheet_piece(sheet))
