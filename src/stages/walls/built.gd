extends StageBuilt
## All four framed walls, with any stud the player pulled and left out still missing.
## The bracing stage finds them through the group, to let the wind push them around.


func show_state(state: BuildState) -> void:
	var frame := OfficeFrame.new()
	frame.left_out = {
		&"front": state.fact(&"walls", "front_left_out", []),
		&"left": state.fact(&"walls", "side_left_out", ["beam"]),
	}
	for wall: StringName in [&"front", &"left"]:
		frame.rebuild(wall)
	frame.add_to_group(OfficeFrame.GROUP)
	add_child(frame)
