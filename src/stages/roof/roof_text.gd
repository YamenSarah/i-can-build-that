class_name RoofText
extends RefCounted
## Every word of the roof stage, kept in one place so a builder can review it.

const NOTE_NOTCH: Array = [
	"Bird's mouth",
	(
		"The notch that lets a sloping rafter sit flat on a wall. Cut it deep enough to rest on "
		+ "at least 1 1/2 inches of wall, and no deeper than a quarter of the rafter."
	)
]
const NOTE_PATTERN: Array = [
	"One pattern",
	"Cut one rafter, check that it fits, then trace it. Good or bad, every copy matches it."
]
const NOTE_CLIPS: Array = [
	"Rafter clips",
	(
		"Wind over a roof lifts it like a wing. Metal clips tie each rafter to the wall, and "
		+ "they need nails in both halves."
	)
]
const PIECE_NAMES: Dictionary[StringName, String] = {
	&"rafter": "rafter",
	&"clip": "clip",
	&"plate": "top plate",
	&"stud": "stud",
	&"floor": "floor",
}


static func eighths(inches: float) -> String:
	return Blueprint.feet(inches).trim_prefix("0'-").trim_suffix('"').replace("0 ", "")


static func notes(level: RoofLevel) -> Array:
	var found: Array = []
	if level.phase >= RoofLevel.Phase.SHEETS:
		found.append_array([NOTE_NOTCH, NOTE_PATTERN])
	if level.phase >= RoofLevel.Phase.EXPLORE:
		found.append(NOTE_CLIPS)
	return found


static func main_button(level: RoofLevel) -> String:
	match level.phase:
		RoofLevel.Phase.NOTCH:
			if not level.job.is_cut:
				return "Cut the notch" if level.is_marked and level.job.depth > 0.0 else ""
			if not level.is_tried:
				return "Try it on the wall"
			return "" if level.job.holds() else "New board"
		RoofLevel.Phase.RAFTERS:
			return "Lay the roof sheets" if level.job.holds() else "Start again"
	return "Call the storm" if level.can_call_storm() else ""


static func next_button(level: RoofLevel) -> String:
	if level.phase == RoofLevel.Phase.DONE:
		return "Finish the roof"
	if not level.can_move_on():
		return ""
	match level.phase:
		RoofLevel.Phase.NOTCH:
			return "Crew, copy this"
		RoofLevel.Phase.SHEETS:
			return "Tie it down"
		RoofLevel.Phase.CLIP:
			return "Crew, copy this"
		RoofLevel.Phase.CLIPPED:
			return "Add more nails"
	return "Get it inspected"


static func goals(level: RoofLevel) -> String:
	if level.phase == RoofLevel.Phase.EXPLORE:
		return "Pull a clip off\n%s And call the storm" % ("✓" if level.goal_pulled else "○")
	if level.phase == RoofLevel.Phase.ASK:
		return "Inspection\n%d of %d traced" % [level.traced, RoofLevel.CHAIN.size()]
	return ""


static func message(level: RoofLevel) -> String:
	match level.phase:
		RoofLevel.Phase.NOTCH:
			return _notch(level)
		RoofLevel.Phase.RAFTERS:
			if level.job.holds():
				return "Seven rafters, all the same, all sitting flat. One good pattern did that."
			return "The crew copied your rafter exactly, so all seven fail the same way."
		RoofLevel.Phase.SHEETS:
			if level.is_tested:
				return (
					"The roof was held up and never held down. Wind over the top lifts it like "
					+ "a wing."
				)
			return "The roof is on, and it holds up snow. Now for a storm."
		RoofLevel.Phase.CLIP:
			return _clip(level)
		RoofLevel.Phase.CLIPPED:
			return _clipped(level)
		RoofLevel.Phase.EXPLORE:
			return _explore(level)
		RoofLevel.Phase.ASK:
			return _ask(level)
	return (
		"Rafter, clip, plate, stud, floor. Every link holds the one above it, so the storm has "
		+ "to lift the whole office."
	)


static func _notch(level: RoofLevel) -> String:
	var job := level.job
	if not job.is_cut:
		if not level.is_marked:
			return (
				"The rafter slopes and the wall is flat, so it needs a notch. Drag along the "
				+ "rafter to slide the notch over the wall, and up to make it deeper."
			)
		return "Notch: %s deep. Line it up with the wall below." % _inches(job.depth)
	if not level.is_tried:
		return "Try it on the wall first, or trust it and have the crew copy it."
	match job.fit():
		RafterJob.Fit.SITS:
			return "It sits flat on %s of wall. That's your pattern." % _inches(job.seat())
		RafterJob.Fit.MISSES_WALL:
			return "The notch missed the wall, so the rafter slid off. Line it up with the wall."
		RafterJob.Fit.PERCHED:
			return "It only rested on %s of wall, and rolled off. Cut deeper." % _inches(job.seat())
	return (
		(
			"The notch was %s deep, and the rafter split there. Leave at least three quarters of "
			% _inches(job.depth)
		)
		+ "the wood."
	)


static func _clip(level: RoofLevel) -> String:
	if level.clips.upper == 0 and level.clips.lower == 0:
		return (
			"This metal clip ties the rafter to the wall. Tap its holes to nail it. Use as many "
			+ "as you think it needs."
		)
	return (
		"%d into the rafter, %d into the wall. The crew will nail every clip this way."
		% [level.clips.upper, level.clips.lower]
	)


static func _clipped(level: RoofLevel) -> String:
	if not level.is_tested:
		return "Fourteen clips, one at each end of every rafter. Try the storm again."
	if mini(level.clips.upper, level.clips.lower) == 0:
		return "Nails in one half only hold the clip. They don't tie anything to anything."
	if level.clips.upper != level.clips.lower:
		return "It let go at the half with fewer nails. A tie is only as strong as its weaker end."
	return "Better, but the nails pulled out. Each clip needs more of them."


static func _explore(level: RoofLevel) -> String:
	if level.is_tested and level.lifted:
		return (
			"One clip was missing, its neighbors took the extra pull, and they let go one after "
			+ "another. Rewind."
		)
	if level.is_tested and level.can_rewind():
		return "That rafter rattled, and its neighbors had nails to spare. They held it."
	if level.can_rewind():
		return "One less. See what the storm makes of it."
	return "It held. Now pull off a clip, and see what its neighbors do."


static func _ask(level: RoofLevel) -> String:
	if level.last_wrong:
		return (
			"Not the %s yet. What is holding the last piece down?" % PIECE_NAMES[level.last_wrong]
		)
	if level.traced == 0:
		return (
			"The inspector asks: what keeps this roof on? Start at a rafter, and tap each piece "
			+ "that holds the last one down."
		)
	return "The %s. And what holds that down?" % PIECE_NAMES[RoofLevel.CHAIN[level.traced - 1]]


static func _inches(amount: float) -> String:
	return eighths(amount) + (" inches" if amount > 1.0 else " inch")
