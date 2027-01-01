extends StageBuilt
## Panels on all four walls, nailed the way the player chose.


func show_state(state: BuildState) -> void:
	var site := BracingSite.new()
	site.panels.assign(site.spots.keys())
	site.spacing = state.fact(&"bracing", "spacing", 6.0)
	var frame: OfficeFrame = get_tree().get_first_node_in_group(OfficeFrame.GROUP)
	if not frame:
		# Only the shape of the walls is needed, so this one is never shown.
		frame = OfficeFrame.new()
		frame.visible = false
		add_child(frame)
	var panels := PanelsView.new(site, frame)
	panels.show_fillers = true
	panels.sync(false)
	add_child(panels)
