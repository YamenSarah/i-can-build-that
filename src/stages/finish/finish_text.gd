class_name FinishText
extends RefCounted
## Everything stage 9 says.

const Tool := FinishLevel.Tool
const Phase := FinishLevel.Phase
const Item := Furnishing.Item
const Floor := FloorJob.Result

const TOOLS: Dictionary[FinishLevel.Tool, Array] = {
	Tool.FILLER: [&"taping_knife", "Taping knife"],
	Tool.ROLLER: [&"roller", "Paint roller"],
	Tool.FLOOR: [&"tapping_block", "First floor row"],
}
const ITEMS: Dictionary[Furnishing.Item, Array] = {
	Item.DESK: [&"desk", "Desk"],
	Item.CHAIR: [&"chair", "Chair"],
	Item.LAMP: [&"lamp", "Lamp"],
	Item.SHELF: [&"shelf", "Bookshelf"],
	Item.PLANT: [&"plant", "Plant"],
	Item.RUG: [&"rug", "Rug"],
}
const NOTHING_YET := "What you learn about finishing the room gets written down here."


static func message(level: FinishLevel, tool: FinishLevel.Tool) -> String:
	match level.phase:
		Phase.WORK:
			if not level.drips.is_empty():
				return (
					"Paint is dripping on the new floor. Tap the drips to wipe them. "
					+ "This is why painters like to go first."
				)
			if level.painted and level.floor_job.laid:
				return _floor(level) + ("" if _has_floor_trouble(level) else " Time for the trim.")
			match tool:
				Tool.FLOOR:
					return _floor(level)
				Tool.FILLER:
					return _filling(level)
			return _painting(level)
		Phase.TRIM:
			if level.can_move_on():
				return "Every gap is gone, or at least out of sight. That's what trim is for."
			return (
				"Every building has gaps where the floor, walls and window meet. "
				+ "Tap each piece of trim to nail it over them."
			)
		Phase.FURNISH:
			return _furnishing(level)
	return _done(level)


static func goals(level: FinishLevel) -> String:
	match level.phase:
		Phase.WORK:
			var lines: Array[String] = []
			if level.painted:
				lines.append("✓ Walls painted")
			else:
				lines.append("○ Paint the back wall: %d%%" % floori(level.wall.covered() * 100.0))
			lines.append(("✓ " if level.floor_job.laid else "○ ") + "Lay the floor")
			var rough := level.wall.bumps.size() + level.wall.showing.size()
			if rough > 0:
				lines.append("Rough spots: %d" % rough)
			return "\n".join(lines)
		Phase.TRIM:
			return "Trim: %d of %d" % [level.trimmed.size(), FinishLevel.TRIM.size()]
		Phase.FURNISH:
			var lines: Array[String] = []
			for item in Furnishing.NEEDED:
				var here := level.furnishing.placed.has(item)
				lines.append(("✓ " if here else "○ ") + ITEMS[item][1])
			return "\n".join(lines)
	return ""


static func main_button(level: FinishLevel, tool: FinishLevel.Tool) -> String:
	if level.phase != Phase.WORK:
		return ""
	if level.can_call_painters() and tool != Tool.FLOOR:
		return "Crew paints the rest"
	if tool == Tool.FLOOR and not level.floor_job.laid:
		return "Lay the rest"
	return ""


static func next_button(level: FinishLevel) -> String:
	if level.phase == Phase.DONE:
		return "Finish the office"
	if not level.can_move_on():
		return ""
	match level.phase:
		Phase.WORK:
			return "Put up the trim"
		Phase.TRIM:
			return "Furnish it"
	return "Move in"


static func notes(level: FinishLevel) -> Array:
	var found := []
	if level.painted:
		(
			found
			. append(
				[
					"Paint",
					(
						"Fill and sand first, because paint shows every bump. Load the roller often and "
						+ "overlap each stroke. Paint before the floor goes in, or cover the floor."
					)
				]
			)
		)
	if level.floor_job.laid:
		found.append(
			[
				"First row of floor",
				(
					"Every row copies the first, so line it up with a chalk line and not the wall. "
					+ "Leave a small gap at the walls, because wood swells in damp weather."
				)
			]
		)
	if level.phase > Phase.TRIM:
		(
			found
			. append(
				[
					"Trim",
					(
						"Baseboards and window casing cover the gaps that are left on purpose, and a few "
						+ "that weren't."
					)
				]
			)
		)
	return found


static func _painting(level: FinishLevel) -> String:
	if level.painted:
		return (
			"The walls are done. You can still change the color."
			+ ("" if level.floor_job.laid else " Next, the floor.")
		)
	if not level.wall.showing.is_empty():
		return (
			"Paint doesn't hide bumps, it shows them. The taping knife can still fix them, "
			+ "but those spots need painting again."
		)
	if level.wall.is_enough():
		return "Good coverage. The crew can touch up this wall and paint the others."
	if level.wall.paint_left <= 0.0:
		return "The roller is dry. Lift it and press again to dip it."
	if level.wall.covered() > 0.0:
		return "Overlap your strokes. Each time you lift the roller, it gets dipped again."
	if not level.wall.bumps.is_empty():
		return (
			"Closing the walls left rough spots. Fill them with the taping knife before you "
			+ "paint, or roll right over them and see."
		)
	return "Pick a color and roll it on. Or lay the floor first, if you like. The order is yours."


static func _filling(level: FinishLevel) -> String:
	if level.wall.bumps.is_empty() and level.wall.showing.is_empty():
		return "Smooth all over. Ready for paint."
	return "Drag the knife over the rough spots to fill them and sand them flat."


static func _floor(level: FinishLevel) -> String:
	match level.floor_job.result():
		Floor.NOT_LAID:
			return (
				"The first row sets the line for the rest. Drag each end to where you want it, "
				+ "then have the crew lay the other rows. No wall is quite straight, but chalk lines are."
			)
		Floor.CROOKED:
			return (
				"Every row copied the first, so the whole floor runs crooked to the door. "
				+ "Rewind, and follow the chalk line instead of the wall."
			)
		Floor.TIGHT:
			return (
				"Summer came, the wood swelled, and it had nowhere to go but up. "
				+ "Rewind, and leave a small gap at the wall."
			)
		Floor.WIDE:
			return "Straight, but the gap at the wall is wider than the trim can cover. Rewind and move it closer."
	return "Straight, with room to swell."


static func _has_floor_trouble(level: FinishLevel) -> bool:
	return level.floor_job.result() != Floor.GOOD


static func _furnishing(level: FinishLevel) -> String:
	if level.refused:
		return "That doesn't fit there. Keep it clear of the other furniture and the door's swing."
	if level.furnishing.placed.has(Item.LAMP) and not level.lamp_is_lit():
		if not level.furnishing.cord_reaches():
			return "The lamp's cord is six feet long and doesn't reach the outlet. Move it closer."
		return "The lamp is plugged in, but it stays dark. Whatever is wrong is behind the paint now."
	if level.furnishing.is_furnished():
		return "That's an office. Add more, move things around, or move in."
	return "It's your room now. Pick something and tap the floor to place it."


static func _done(level: FinishLevel) -> String:
	if not level.outlet_works:
		return "You built an office from bare ground. It's a bit dark at the desk, and now you know why."
	if _has_floor_trouble(level) or not level.wall.showing.is_empty():
		return "You built an office from bare ground. You know where its flaws are, and how you'd fix them."
	return "You built an office from bare ground, and you know why every piece of it is there."
