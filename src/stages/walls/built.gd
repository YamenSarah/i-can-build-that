extends StageBuilt
## The framed walls, with any stud the player pulled and left out still missing.


func show_state(state: BuildState) -> void:
	var back := BackWall.new(OfficeSizes.WIDTH, OfficeSizes.DEPTH, OfficeSizes.BACK_TOP)
	back.show_built(1.0)
	add_child(back)
	_add_wall(WallPlan.front(), state.fact(&"walls", "front_left_out", []))
	var side := _add_wall(WallPlan.side(), state.fact(&"walls", "side_left_out", ["beam"]))
	side.position = WallsStage.SIDE_AT
	side.rotation.y = WallsStage.SIDE_FACING
	side.add_child(SideInfill.new(WallPlan.side(), OfficeSizes.FRONT_TOP))


func _add_wall(plan: WallPlan, left_out: Array) -> WallView:
	var site := WallSite.new(plan)
	site.parts[WallPlan.BEAM] = plan.beam_of(WallPlan.BeamSize.TWO_2X6)
	for id in plan.spots:
		if plan.spots[id][0] != WallPart.Kind.WINDOW_POST:
			site.parts[id] = plan.vertical(id, site.beam())
	for id: String in left_out:
		site.parts.erase(StringName(id))
	var view := WallView.new(site)
	# The window goes in with the weatherproofing.
	view.window.visible = false
	add_child(view)
	return view
