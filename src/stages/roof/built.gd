extends StageBuilt
## The rafters, roof sheets and clips.


func show_state(state: BuildState) -> void:
	var roof := RoofFrame.new()
	roof.set_notch(0.0, state.fact(&"roof", "notch_depth", 0.75))
	for clip in roof.clips:
		clip.visible = true
	add_child(roof)
