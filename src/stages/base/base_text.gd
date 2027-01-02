class_name BaseText
extends RefCounted
## Every word stage 1 says, kept in one place so a builder can review it.

const TOOL_NAMES: Dictionary[StringName, String] = {
	&"rake": "Rake",
	&"tamper": "Hand tamper",
	&"level": "Level",
	&"skid": "Skid\ntreated 4x4",
	&"pull": "Pull a piece",
}

const NOTES: Array[Array] = [
	[
		"Gravel pad",
		"Spreads the weight and lets rain drain away, so the wood above stays dry. This one is four inches deep."
	],
	[
		"Level both ways",
		"The bubble floats to the high side. Check left to right and front to back, because one can hide the other."
	],
	["Tamping", "Packs the stones together. Loose gravel sinks later, and never evenly."],
	[
		"Skids",
		"Treated beams that lie on the gravel. They hold up the joists and keep the rest of the wood off the ground."
	],
]


static func message(level: BaseLevel, tool: StringName) -> String:
	match level.step:
		BaseLevel.Step.TESTING:
			return "A year of rain goes by, with a door standing on the base."
		BaseLevel.Step.FAILED:
			return _fault(level)
		BaseLevel.Step.PASSED:
			return (
				"A year of rain, and the door stays where you leave it. "
				+ "Everything you build from here copies this base, so the floor and walls start out level."
			)
	return _building(level, tool)


static func _building(level: BaseLevel, tool: StringName) -> String:
	if level.skids_set() == BaseLevel.SKIDS:
		return "The skids are down. Will they still be level after a rainy year?"
	if level.skids_set() > 0:
		return "The joists will rest on these. To get back to the gravel, pull the skids up."
	match tool:
		&"level":
			return _reading(level)
		&"tamper":
			if level.pad.patches_packed() == level.pad.packed.size():
				return "Packed hard. Raking a patch again loosens it."
			return "Drag over the gravel to pound it down. Loose stones still have room to sink."
		&"skid":
			return "Tap an outline to set a skid. They are treated so they can sit on damp gravel."
	if not level.has_raked:
		return "The truck left it in heaps. Drag the rake from the high spots to the low ones, until it is even with the frame."
	return "Keep going until it looks flat. Then lay the level on it, because eyes are easy to fool."


static func goals(level: BaseLevel) -> String:
	if level.step != BaseLevel.Step.BUILD:
		return ""
	var checks := int(level.checked_across) + int(level.checked_deep)
	return (
		"Level checked: %d of 2 ways\nPacked: %d of %d\nSkids: %d of %d"
		% [
			checks,
			level.pad.patches_packed(),
			level.pad.packed.size(),
			level.skids_set(),
			BaseLevel.SKIDS
		]
	)


static func main_button(level: BaseLevel) -> String:
	return "Let a year go by" if level.can_test() else ""


static func next_button(level: BaseLevel) -> String:
	return "Build the floor" if level.step == BaseLevel.Step.PASSED else ""


static func _reading(level: BaseLevel) -> String:
	if not level.reading:
		return "Tap the gravel to lay a straight board across it, with the level on top."
	var ways := "left to right" if level.reading.along_x else "front to back"
	if BaseLevel.reads_level(level.reading.rise):
		if level.checked_across and level.checked_deep:
			return "Level %s here. Try another spot, or pack the gravel down." % ways
		return (
			"Level %s here. Tap again to turn the board, because it can still slope the other way."
			% ways
		)
	var high := "right" if level.reading.rise > 0.0 else "left"
	if not level.reading.along_x:
		high = "front" if level.reading.rise > 0.0 else "back"
	return (
		"The bubble floats to the high side. The %s is about %s higher."
		% [high, inches(absf(level.reading.rise))]
	)


static func _fault(level: BaseLevel) -> String:
	var high := "right" if level.tilt.x > 0.0 else "left"
	if absf(level.tilt.y) > absf(level.tilt.x):
		high = "front" if level.tilt.y > 0.0 else "back"
	match level.fault:
		BaseLevel.Fault.TILTED:
			return (
				(
					"The door swings by itself. The %s side is about %s too high, "
					+ "and everything above copies it. Rewind and check with the level."
				)
				% [high, inches(level.tilt.length())]
			)
		BaseLevel.Fault.SETTLED:
			return (
				"The loose gravel sank, and more on one side than the other. Now the door swings by itself. "
				+ "Rewind and pack every patch."
			)
		BaseLevel.Fault.ROCKS:
			return "A skid has a dip under it, so it rocks. Rewind and rake the low spot full."
	return ""


## A length to the nearest quarter inch, in words a tape measure would use.
static func inches(amount: float) -> String:
	var quarters := roundi(amount * 4.0)
	if quarters == 0:
		return "a hair"
	var whole := quarters / 4
	var part: String = ["", "1/4", "1/2", "3/4"][quarters % 4]
	var number := ("%d %s" % [whole, part]).strip_edges() if whole > 0 else part
	return number + (" inch" if quarters <= 4 else " inches")
