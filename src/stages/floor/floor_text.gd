class_name FloorText
extends RefCounted
## Every word stage 2 says, kept in one place so a builder can review it.

const TOOL_NAMES: Dictionary[StringName, String] = {
	&"joist": "Joist\n2x6",
	&"hammer": "Hammer",
	&"foam": "Foam\ninsulation",
	&"pull": "Pull a piece",
	&"caulk_gun": "Caulk gun",
	&"drill": "Drill driver",
}

const NOTES: Array[Array] = [
	[
		"Joist",
		"A small bridge from skid to skid. They stand on edge, where a board is stiffest, every 16 inches."
	],
	[
		"Floor insulation",
		"Foam between the joists keeps the cold ground from cooling the room. It has to go in before the floor covers it."
	],
	[
		"Glue and screws",
		"A squeak is wood rubbing on a fastener or on other wood. Screws pull the sheet tight, and glue keeps it from moving."
	],
	[
		"Screw depth",
		"Just below the surface. Too shallow leaves a bump, and too deep breaks through the top of the sheet."
	],
]


static func message(level: FloorLevel) -> String:
	match level.step:
		FloorLevel.Step.FIRST:
			return "Joists carry the floor from skid to skid. Tap an outline to set the first one."
		FloorLevel.Step.NAIL:
			return _nailing(level)
		FloorLevel.Step.FILL:
			return _filling(level)
		FloorLevel.Step.GLUE:
			return _gluing(level)
		FloorLevel.Step.SCREW:
			return _screwing(level)
		FloorLevel.Step.TESTING:
			return "The crew copied your screws onto every joist. Now for a winter, and a walk across."
		FloorLevel.Step.FAILED:
			return _fault(level)
		FloorLevel.Step.PASSED:
			return _done(level)
	return ""


static func goals(level: FloorLevel) -> String:
	match level.step:
		FloorLevel.Step.NAIL:
			return "Nails that hold: %d of %d" % [level.nails.good_nails(0), FloorLevel.JOIST_NAILS]
		FloorLevel.Step.FILL:
			return (
				"Joists: %d of %d\nFoam: %d of %d"
				% [
					level.joists.count(true),
					level.joists.size(),
					level.foam.count(true),
					level.foam.size()
				]
			)
		FloorLevel.Step.GLUE:
			var ready := 0
			for joist in level.glue.joists:
				ready += int(level.glue.cover(joist) >= FloorLevel.GLUE_ENOUGH)
			return "Joists glued: %d of %d" % [ready, level.glue.joists.size()]
		FloorLevel.Step.SCREW:
			return "Good screws in one joist: %d" % level.screw_pattern().size()
	return ""


static func main_button(level: FloorLevel) -> String:
	if not level.can_test():
		return ""
	return "Walk on it" if level.step == FloorLevel.Step.PASSED else "Crew does the rest"


static func next_button(level: FloorLevel) -> String:
	if not level.can_move_on():
		return ""
	match level.step:
		FloorLevel.Step.NAIL:
			return "Set the others"
		FloorLevel.Step.FILL:
			return "Start gluing"
		FloorLevel.Step.GLUE:
			return "Lay the sheet"
		FloorLevel.Step.PASSED:
			return "Build the walls"
	return ""


static func _nailing(level: FloorLevel) -> String:
	match level.last_hit:
		NailJob.Hit.RUSHED:
			return "Too fast. Let the hammer come all the way back."
		NailJob.Hit.BENT:
			return "Bent it. Tap once to pull it out, then start another."
		NailJob.Hit.NOWHERE:
			return "Tap the front board, over the end of the joist."
	if not level.nails.nails.is_empty():
		match level.nails.nails[-1].fault:
			NailJob.Fault.MISSED_STUD:
				return "That one missed the joist behind the board. Use the dashed lines."
			NailJob.Fault.SPLIT:
				return "Too close to the edge or to another nail, so the wood split. Spread them out."
	if level.nails.open_nail():
		return "Hit it again each time the ring closes."
	var good := level.nails.good_nails(0)
	if good >= FloorLevel.JOIST_NAILS:
		return "Three good nails. The crew will nail the other joists the same way."
	if good > 0:
		return "Spread the next one up or down the joist. Three keep it from twisting."
	return "Nail through the front board into the end of the joist. Tap between the dashed lines."


static func _gluing(level: FloorLevel) -> String:
	if level.glue.is_empty():
		return "Drag along the tops of the joists to run a line of glue. The first floor sheet goes here."
	if level.is_glue_thin():
		return "Glue fills the tiny gaps between sheet and joist, where squeaks start."
	return "Every joist has its glue. Lay the sheet before it dries."


static func _done(level: FloorLevel) -> String:
	if level.joists.has(false):
		return "Now that gap is twice as wide. Walk on it and see."
	if level.has_pulled_one:
		return "Solid and quiet. The sheets only ever have to cross 16 inches."
	return "Solid, quiet and warm. Curious what one joist does? Pull one out and walk on it again."


static func _filling(level: FloorLevel) -> String:
	var missing := level.joists.count(false)
	if missing > 0:
		return "Each joist is a small bridge. Set the rest, or leave some out to save wood. You will get to walk on it."
	var open := level.foam.count(false)
	if open > 0:
		return "Fill the gaps with foam. Once the floor is down, nobody can get back in here."
	return "Joists and foam are in. The floor will cover all of this, so look it over first."


static func _screwing(level: FloorLevel) -> String:
	if level.screws.driving:
		return "Hold... and let go when the head is flush."
	match level.last_screw:
		ScrewJob.Result.PROUD:
			return "It still sticks up. Hold on it again to drive it home."
		ScrewJob.Result.TOO_DEEP:
			return "Too deep. It broke through the top of the sheet, so it holds less. Put another beside it."
		ScrewJob.Result.MISSED_JOIST:
			return "Nothing but foam under there. Follow a dashed line, where the joists are."
		ScrewJob.Result.FLUSH:
			if level.is_screw_gap_wide():
				return "Flush. Keep going down the same joist, about one every 12 inches."
			return "That joist is done. The crew will screw down the rest the way you did this one."
	return "Hold on a dashed line to drive a screw, and let go when its head is flush."


static func _fault(level: FloorLevel) -> String:
	match level.fault:
		FloorLevel.Fault.LOOSE:
			return "The joists twist when someone steps on them. One or two nails act like a hinge. Rewind and add more."
		FloorLevel.Fault.BOUNCES:
			return (
				"It sags and bounces where a joist is missing. Twice the gap lets a sheet bend about eight times as far. "
				+ "Rewind and put it back."
			)
		FloorLevel.Fault.COLD:
			return "The floor is solid, but cold comes up where there is no foam. Rewind to lift the sheets and fill every gap."
		FloorLevel.Fault.CREAKS:
			if level.is_glue_thin():
				return (
					"It creaks. The screws hold the sheet down, but without glue it still rubs on the joists. "
					+ "Rewind and glue them all."
				)
			return "It creaks between the screws, where the sheet can lift. Rewind and space them about 12 inches apart."
	return ""
