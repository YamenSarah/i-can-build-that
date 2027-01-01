class_name CloseUpText
extends RefCounted
## Everything stage 8 says.

const Tool := CloseUpLevel.Tool
const Phase := CloseUpLevel.Phase
const Result := PanelScrews.Result

const TOOLS: Dictionary[CloseUpLevel.Tool, Array] = {
	Tool.BATT: [&"batt", "Insulation"],
	Tool.KNIFE: [&"utility_knife", "Utility knife"],
	Tool.CAULK: [&"caulk_gun", "Caulk gun"],
	Tool.REPAIR: [&"repair", "Repair"],
	Tool.DRILL: [&"drill", "Drill driver"],
	Tool.SAW: [&"drywall_saw", "Drywall saw"],
}
const NOTHING_YET := "What you learn about closing up the walls gets written down here."


static func message(level: CloseUpLevel, tool: CloseUpLevel.Tool) -> String:
	match level.phase:
		Phase.INSULATE:
			return _insulating(level)
		Phase.SEAL:
			return _sealing(level, tool)
		Phase.LAST_LOOK:
			return (
				"Last look. Once the panels go up, whatever is behind them stays there. "
				+ "Check the insulation, the cable and the wood before you close."
			)
		Phase.PANEL:
			return _panel(level)
		Phase.WINTER:
			return _winter(level)
	return _done(level)


static func goals(level: CloseUpLevel) -> String:
	match level.phase:
		Phase.INSULATE:
			var plain := level.shell.batts.any(
				func(batt: Batt) -> bool: return batt.filled and not batt.has_cable
			)
			var cable := level.shell.batts.any(
				func(batt: Batt) -> bool: return batt.filled and batt.has_cable
			)
			return "\n".join(
				[_check(plain, "Fill a plain bay"), _check(cable, "Fill a bay with the cable")]
			)
		Phase.SEAL:
			var lines: Array[String] = []
			for gap in level.shell.gaps:
				lines.append(_check(gap.is_sealed(), _gap_name(gap)))
			return "\n".join(lines)
		Phase.PANEL:
			var count := level.screws.screws.size()
			return (
				"Screws by hand: %d of %d" % [mini(count, PanelScrews.BY_HAND), PanelScrews.BY_HAND]
			)
		Phase.WINTER, Phase.DONE:
			var power := "working" if level.has_power() else "dead"
			return (
				"January\nOutside: %d°F\nInside: %d°F\nOutlet: %s"
				% [roundi(OfficeShell.OUTSIDE), roundi(level.temperature), power]
			)
	return ""


static func main_button(level: CloseUpLevel) -> String:
	match level.phase:
		Phase.LAST_LOOK:
			return "Close the wall"
		Phase.WINTER:
			return "Close up and test" if level.needs_new_test() else ""
	return ""


static func next_button(level: CloseUpLevel) -> String:
	if not level.can_move_on() and level.phase != Phase.DONE:
		return ""
	match level.phase:
		Phase.INSULATE:
			return "Seal the cracks" if level.crew_done else "Crew copies yours"
		Phase.SEAL:
			return "Ready to close"
		Phase.PANEL:
			return "Crew finishes"
		Phase.WINTER:
			if level.needs_new_test():
				return ""
			return "All good" if level.troubles() == 0 else "Live with it"
		Phase.DONE:
			return "Finish the stage"
	return ""


static func notes(level: CloseUpLevel) -> Array:
	var found := []
	if level.crew_done:
		(
			found
			. append(
				[
					"Insulation",
					(
						"It works by holding still air. It should fill the bay from top to bottom without "
						+ "being squashed. Split it around a cable, half behind and half in front."
					)
				]
			)
		)
	if level.phase > Phase.SEAL:
		(
			found
			. append(
				[
					"Air sealing",
					(
						"Insulation slows heat but lets air blow through. Sealant or foam closes the cracks "
						+ "around windows, along the floor and at outlet boxes."
					)
				]
			)
		)
	if level.phase > Phase.PANEL:
		(
			found
			. append(
				[
					"Wall panel screws",
					(
						"Stop when the head sits just below the paper. Too shallow and it bumps through the "
						+ "paint. Too deep and it tears the paper, which is what holds the panel."
					)
				]
			)
		)
		(
			found
			. append(
				[
					"Cable plates",
					(
						"Where a cable passes close to the face of a stud, a steel plate stops screws from "
						+ "reaching it. It goes on before the wall is closed."
					)
				]
			)
		)
	return found


static func _insulating(level: CloseUpLevel) -> String:
	if level.crew_done:
		return "The crew filled the other bays the way you filled yours. Look them over."
	var last := level.last_bay
	if last < 0:
		return (
			"Insulation keeps heat in by holding still air. Press near the top of a bay, "
			+ "pull the strip down and let go to cut it."
		)
	var plain := "Now fill a bay that has the yellow cable."
	var batt := level.shell.batts[last]
	match batt.fit():
		Batt.Fit.SHORT:
			return "Cut short. Air will move through the gap below. Pull a new strip to replace it."
		Batt.Fit.SQUASHED:
			return "Too long. Squashed insulation holds less air. Pull a new strip and cut it at the floor."
		Batt.Fit.OVER_CABLE:
			return (
				"The cable squashes the strip flat. Take the utility knife and slice across the "
				+ "strip along the cable, so it can close around it."
			)
	if level.can_move_on():
		return "Snug, top to bottom. The crew can copy both of your bays onto the empty ones."
	return (
		"Snug, top to bottom. "
		+ (plain if not batt.has_cable else "Now fill a bay without a cable.")
	)


static func _sealing(level: CloseUpLevel, tool: CloseUpLevel.Tool) -> String:
	if tool == Tool.REPAIR:
		if level.studs_to_repair().is_empty() and level.faults_to_repair().is_empty():
			return "Every cable has its steel plate, and the wood is dry. Nothing to repair."
		return (
			"Tap a cable that shows at the face of a stud to cover it with a steel plate. "
			+ "Tap damp wood to fix the leak behind it."
		)
	if level.shell.open_gaps().is_empty():
		return "No more air gets in. Carry on when you're ready."
	if tool != Tool.CAULK:
		return "Cold air still gets in through the cracks. The caulk gun closes them."
	return (
		"Insulation slows heat, but air blows right through it. Follow the streaks of cold air to "
		+ "their cracks, and run sealant along each one."
	)


static func _panel(level: CloseUpLevel) -> String:
	match level.last_screw:
		Result.GOOD:
			if level.screws.ready_for_crew():
				return "Just below the paper. The crew can finish, and they'll drive screws the way you did."
			return "Just below the paper. That's what holds. Use at least two studs."
		Result.PROUD:
			return "It sticks out, and paint won't hide that. Hold on the same screw to drive it further."
		Result.TORN:
			return "Too deep. It tore the paper, and the paper is what holds the panel. Let go sooner."
		Result.MISSED_STUD:
			return "Nothing there but insulation. The pencil marks show where the studs are."
		Result.HIT_PLATE:
			return "It won't go in. That's the steel plate doing its job, with the cable right behind it."
		Result.HIT_CABLE:
			return "A spark, then nothing. What was behind the panel there?"
	return (
		"Screws only hold in a stud. Line up with the pencil marks, hold to drive, and let go "
		+ "between the two white lines."
	)


static func _winter(level: CloseUpLevel) -> String:
	var uncovered := _uncovered(level)
	if uncovered:
		return uncovered
	if level.needs_new_test():
		return "Nothing else to fix in what you've opened. Close it up, and see what January says."
	if level.troubles() == 0:
		return (
			"January outside, %d degrees inside, and the outlet works. Nobody will see why."
			% roundi(level.temperature)
		)
	if not level.office.circuit_works and level.screws.cable_hits.is_empty():
		return (
			"The outlet is dead, but this cable is whole. The circuit never worked, "
			+ "so the fix is back in the power stage."
		)
	if not level.has_power():
		return (
			"The outlet is dead. Its cable runs from the left corner, 18 inches up. "
			+ "Something along the way went wrong. Where will you cut?"
		)
	if not level.stains().is_empty():
		return "A brown stain came through. Cut in with the drywall saw to see where it starts."
	if level.shell.cold_bays().is_empty():
		return "Frost along the cracks. You can still reach those with the caulk gun, until the trim goes on."
	return (
		"Frost marks where heat gets out. Cut in with the drywall saw to see why. "
		+ "Every cut leaves a patch."
	)


## What the player sees in the bays they have cut open, or nothing.
static func _uncovered(level: CloseUpLevel) -> String:
	if not level.studs_to_repair().is_empty() and not level.screws.cable_hits.is_empty():
		return "There it is: a screw went through the cable, where no plate covered it. Tap it with Repair."
	for fault in level.faults_to_repair():
		if fault.opened or fault.bay() in level.opened:
			return "Behind the stain: %s. Tap it with Repair." % fault.cause
	for bay in level.opened:
		match level.shell.batts[bay].fit():
			Batt.Fit.SHORT:
				return "The strip stops short, and cold air fills the gap. Pull down a new one."
			Batt.Fit.SQUASHED:
				return "The strip is squashed at the bottom. Pull down a new one and cut it at the floor."
			Batt.Fit.OVER_CABLE:
				return "The cable squashes the strip flat. Slice along the cable with the utility knife."
			Batt.Fit.EMPTY:
				return "This bay is empty. Pull down a strip."
	return ""


static func _done(level: CloseUpLevel) -> String:
	if level.troubles() == 0 and level.cuts == 0:
		return "Closed once, and warm all winter. The work nobody sees is what you feel."
	if level.troubles() == 0:
		return "Warm and working. Fixing it took a few patches, which is why builders check before they close."
	return "The wall stays closed, and so does what's wrong inside it. You'll feel that every winter."


static func _gap_name(gap: AirGap) -> String:
	match gap.id:
		&"floor":
			return "Along the floor"
		&"window":
			return "Around the side window"
	return "At the outlet"


static func _check(done: bool, text: String) -> String:
	return ("✓ " if done else "○ ") + text
