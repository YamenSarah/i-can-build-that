class_name WindowWallText
extends RefCounted
## Every word the window wall level says, kept in one place so a builder can review it.

const TOOL_NAMES: Dictionary[WallSite.Tool, String] = {
	WallSite.Tool.PULL: "Pull a piece",
	WallSite.Tool.STUD: "2x4 post\ncut to fit",
	WallSite.Tool.SMALL_BEAM: "Small beam\none 2x4",
	WallSite.Tool.BIG_BEAM: "Big beam\ntwo 2x6s",
	WallSite.Tool.HUGE_BEAM: "Huge beam\ntwo 2x10s",
	WallSite.Tool.HAMMER: "Hammer",
	WallSite.Tool.NAIL_GUN: "Nail gun",
}

const TOOL_IDS: Dictionary[WallSite.Tool, StringName] = {
	WallSite.Tool.PULL: &"pull",
	WallSite.Tool.STUD: &"stud",
	WallSite.Tool.SMALL_BEAM: &"small_beam",
	WallSite.Tool.BIG_BEAM: &"big_beam",
	WallSite.Tool.HUGE_BEAM: &"huge_beam",
	WallSite.Tool.HAMMER: &"hammer",
	WallSite.Tool.NAIL_GUN: &"nail_gun",
}

const NOTHING_YET := "Parts get written down here once you've made them work."

## Each note joins the notebook in the phase that teaches it.
const NOTEBOOK: Array[Array] = [
	[
		WindowWallLevel.Phase.EXPLORE,
		"Header",
		"The beam over an opening. It catches the weight above and carries it sideways."
	],
	[
		WindowWallLevel.Phase.EXPLORE,
		"Jack stud",
		"The short post under each end of the header. It takes the weight down."
	],
	[
		WindowWallLevel.Phase.EXPLORE,
		"King stud",
		"The full-height stud beside each jack. It keeps the header and jack upright."
	],
	[
		WindowWallLevel.Phase.EXPLORE,
		"Sill",
		"The flat piece the window sits on. It holds up the window, not the roof."
	],
	[
		WindowWallLevel.Phase.EXPLORE,
		"Top plate",
		"The doubled 2x4 along the top. It passes the roof's weight to the studs."
	],
	[
		WindowWallLevel.Phase.SIDE,
		"Nails",
		(
			"Two or three through the plate into the end of each stud. Weight presses a stud in "
			+ "place, but nails keep it there when wind pushes and lifts."
		)
	],
	[
		WindowWallLevel.Phase.CREW,
		"Walls that carry little",
		(
			"Rafters rest on the front and back walls and run alongside the side ones. "
			+ "A side window still needs a frame around it, but often no big header."
		)
	],
	[
		WindowWallLevel.Phase.INSPECT,
		"Wider or heavier means bigger",
		"A header that suits one opening can fail over a wider one, or under a heavier roof."
	],
]


## What the notebook says by this part of the level.
static func notes(phase: WindowWallLevel.Phase) -> Array:
	var found := []
	for entry in NOTEBOOK:
		if phase >= entry[0]:
			found.append([entry[1], entry[2]])
	return found


static func part_name(part: WallPart) -> String:
	return {
		WallPart.Kind.BOTTOM_PLATE: "bottom plate",
		WallPart.Kind.TOP_PLATE: "top plate",
		WallPart.Kind.STUD: "stud",
		WallPart.Kind.KING_STUD: "king stud",
		WallPart.Kind.JACK_STUD: "jack stud",
		WallPart.Kind.WINDOW_POST: "post",
		WallPart.Kind.BEAM: "header",
		WallPart.Kind.SILL: "sill",
		WallPart.Kind.CRIPPLE: "cripple stud",
	}[part.kind]


static func roof_button(level: WindowWallLevel) -> String:
	match level.nail_step if level.phase == WindowWallLevel.Phase.NAIL else -1:
		WindowWallLevel.NailStep.LOOSE:
			return "Let the wind blow"
		WindowWallLevel.NailStep.LYING:
			return "Test the wind"
		WindowWallLevel.NailStep.TESTED:
			return "Lay it down"
	return "Set the roofs" if level.phase == WindowWallLevel.Phase.CREW else "Set the roof"


static func next_button(level: WindowWallLevel) -> String:
	match level.phase:
		WindowWallLevel.Phase.EXPLORE:
			return "Nail it"
		WindowWallLevel.Phase.NAIL:
			return (
				"Next stud" if level.nail_step == WindowWallLevel.NailStep.LYING else "Side window"
			)
		WindowWallLevel.Phase.SIDE:
			return "Call the crew"
		WindowWallLevel.Phase.CREW:
			return "Get it inspected"
		WindowWallLevel.Phase.DONE:
			return "Finish the walls"
	return "Next"


static func goals(level: WindowWallLevel) -> String:
	match level.phase:
		WindowWallLevel.Phase.EXPLORE:
			return (
				"Pull pieces out\n%s The header\n%s One the wall can spare"
				% [_tick(level.goal_pulled_header), _tick(level.goal_pulled_spare)]
			)
		WindowWallLevel.Phase.NAIL:
			return NailingText.goals(level)
		WindowWallLevel.Phase.SIDE:
			return "The side window\n%s Pull its header" % _tick(level.goal_pulled_side_header)
		WindowWallLevel.Phase.CREW:
			return "The neighbors\n%s Three doors standing" % _tick(level.can_move_on())
		WindowWallLevel.Phase.INSPECT:
			var done := level.questions_answered + int(level.trace.is_finished())
			return "Inspection\n%d of %d answered" % [done, WindowWallLevel.Q_COUNT]
	return ""


static func message(level: WindowWallLevel) -> String:
	if level.phase == WindowWallLevel.Phase.DONE:
		return "Passed. You can say what every piece in this wall is doing, and that's framing."
	if level.is_tracing():
		return _tracing(level)
	if level.phase == WindowWallLevel.Phase.NAIL:
		return NailingText.message(level)
	match level.site().outcome:
		WallSite.Outcome.NOT_TESTED:
			return _building(level)
		WallSite.Outcome.FAILS:
			return _crew_failure(level) if level.site() == level.door else _failure(level)
		WallSite.Outcome.WINDOW_BLOCKED:
			var thing := "window" if level.site().plan.has_sill else "door"
			return (
				"The roof is held up, but now the %s won't fit. Rewind and keep the opening clear."
				% thing
			)
		WallSite.Outcome.WINDOW_FELL:
			return (
				"The roof never noticed, but the window had nothing to sit on. "
				+ "Rewind to put the sill back."
			)
	return _holding(level)


static func _building(level: WindowWallLevel) -> String:
	var site := level.site()
	match level.phase:
		WindowWallLevel.Phase.FRAME:
			for id in site.plan.plan_studs:
				if not site.parts.has(id):
					return (
						"This is the front wall of your office. "
						+ "Tap the glowing outlines to stand the studs."
					)
			return "That matches the plan. Set the roof on it and see how it does."
		WindowWallLevel.Phase.FIX:
			if not site.beam():
				return "The weight over the window needs a way around it. You have more lumber now."
			return "Will the beam stay up there? Set the roof when you're ready."
		WindowWallLevel.Phase.CREW:
			if not site.can_rewind():
				return (
					"Three neighbors want an office with a wide door, under a deeper, snowy roof. "
					+ "The crew copied your wall exactly. Set the roofs."
				)
			return "Whatever you change here, the crew changes on all three. Set the roofs again."
	return "The roof is off. Change anything you like, then set it again."


static func _failure(level: WindowWallLevel) -> String:
	var site := level.site()
	if site.pulled == WallPlan.BEAM:
		return (
			"Without the header, the weight above the window has nowhere to go. "
			+ "The wall sags and the glass breaks. Rewind to put it back."
		)
	var pulled := ""
	if site.pulled:
		pulled = "That piece was carrying %d lb. " % roundi(site.pulled_pounds)
	if site.report.has_cause(LoadReport.Cause.BEAM_NOT_SUPPORTED):
		return (
			pulled
			+ "The beam came down with the roof. Its ends need something to stand on. "
			+ "Rewind and try again."
		)
	if WallPlan.BEAM in site.report.falling:
		return (
			"The wall can stand without that beam, but the beam can't hang in the air. "
			+ "It dropped onto the window. Rewind."
		)
	if site.report.has_cause(LoadReport.Cause.BEAM_TOO_SMALL):
		return (
			pulled
			+ "Right idea, but this beam bends too far for a gap this wide. "
			+ "Rewind and try a bigger one."
		)
	if site.report.has_cause(LoadReport.Cause.SILL_OVERLOADED):
		return (
			pulled + "The post passed the roof's weight to the sill, and the sill gave way. Rewind."
		)
	if level.phase == WindowWallLevel.Phase.FIX:
		return (
			pulled
			+ "The wall sags and the glass cracks. Turn on Weight view to see where the "
			+ "roof's weight goes, then rewind."
		)
	return pulled + "The top plate can't bridge a gap that wide by itself. Rewind to put it back."


static func _crew_failure(level: WindowWallLevel) -> String:
	var report := level.door.report
	if report.has_cause(LoadReport.Cause.BEAM_TOO_SMALL):
		return (
			"All three sag the same way. The header that held your window is too small for a "
			+ "wider door and a heavier roof. Rewind, pull it and go bigger."
		)
	if report.has_cause(LoadReport.Cause.BEAM_NOT_SUPPORTED):
		return "The header came down on all three. Its ends need jack studs. Rewind."
	if not level.door.beam():
		return (
			"There's no header over any of the doors, so all three came down. "
			+ "Rewind and put a big one in."
		)
	var copied_gap := false
	for id in level.door.missing_studs():
		copied_gap = copied_gap or not level.front.parts.has(id)
	if copied_gap and not level.door.pulled:
		return (
			"The crew left out a stud because you did. Your roof could spare it, but this "
			+ "heavier one can't. Rewind and fill the gap."
		)
	return "All three came down together. Something has to carry that weight. Rewind."


static func _holding(level: WindowWallLevel) -> String:
	var site := level.site()
	match level.phase:
		WindowWallLevel.Phase.SIDE:
			if level.goal_pulled_side_header and not site.beam():
				return (
					"Nothing happened. The rafters run alongside this wall, so hardly any roof "
					+ "rests on it. Don't always add a header. Follow the weight."
				)
			if not site.pulled:
				return (
					"The side window is framed just like the front one. "
					+ "Pull its header out. What do you think will happen?"
				)
		WindowWallLevel.Phase.CREW:
			return "All three stand. The crew only knows what you show them, so the first one matters."
	if site.pulled:
		if site.pulled_pounds < 1.0:
			return "The wall shrugs. That piece wasn't carrying any weight."
		return (
			"Still standing. That piece carried %d lb, and its neighbors picked it up."
			% roundi(site.pulled_pounds)
		)
	if level.can_move_on():
		return "You know this wall. Keep pulling pieces, or go on and nail it together."
	return (
		"It holds. That beam is a header, and the short posts under it are jack studs. "
		+ "Now pull pieces out and see which ones matter."
	)


static func _tracing(level: WindowWallLevel) -> String:
	var trace := level.trace
	var asked := part_name(level.front.parts[trace.asked])
	if trace.is_finished():
		if level.front.parts[trace.asked].kind == WallPart.Kind.JACK_STUD:
			return (
				"Right. It holds up its end of the header, so the weight over the window "
				+ "gets to the ground."
			)
		return "Right. It holds up the window. The roof's weight goes around it."
	if not level.last_tapped:
		return (
			'The inspector points at a %s: "What is this doing?" Show the weight\'s path. ' % asked
			+ "Tap each piece it goes through, from the top down."
		)
	var tapped := part_name(level.front.parts[level.last_tapped])
	match level.last_answer:
		WeightTrace.Answer.CARRIES_NOTHING:
			return "No weight goes through that %s. Look for what's holding something up." % tapped
		WeightTrace.Answer.NOT_NEXT:
			if trace.path.is_empty():
				return "Start higher. What does the weight land on first?"
			return (
				"Weight can't jump to that %s. What is directly under the %s?"
				% [tapped, part_name(level.front.parts[trace.path[-1]])]
			)
		WeightTrace.Answer.MISSES_THE_PIECE:
			return (
				"Weight does go through that %s, but it never reaches the piece in question."
				% tapped
			)
	return "Yes, the %s. Where does the weight go next?" % tapped


static func _tick(done: bool) -> String:
	return "[x]" if done else "[  ]"
