class_name WindowWallText
extends RefCounted
## Every word the window wall level says, kept in one place so a builder can review it.

const TOOL_NAMES: Dictionary[WindowWallLevel.Tool, String] = {
	WindowWallLevel.Tool.PULL: "Pull a piece",
	WindowWallLevel.Tool.STUD: "2x4 post\ncut to fit",
	WindowWallLevel.Tool.SMALL_BEAM: "Small beam\none 2x4",
	WindowWallLevel.Tool.BIG_BEAM: "Big beam\ntwo 2x6s",
}

const NOTEBOOK: Array[Array] = [
	["Header", "The beam over an opening. It catches the weight above and carries it sideways."],
	["Jack stud", "The short post under each end of the header. It takes the weight down."],
	["King stud", "The full-height stud beside each jack. It keeps the header and jack upright."],
	["Sill", "The flat piece the window sits on. It holds up the window, not the roof."],
	["Top plate", "The doubled 2x4 along the top. It passes the roof's weight to the studs."],
]

const DISCLAIMER := (
	"Simplified US wood framing with teaching numbers. For a real project, "
	+ "check your local code and permits."
)


static func part_name(part: WallPart, named: bool) -> String:
	match part.kind:
		WallPart.Kind.BEAM:
			return "header" if named else "beam"
		WallPart.Kind.JACK_STUD:
			return "jack stud" if named else "short post"
		WallPart.Kind.KING_STUD:
			return "king stud" if named else "stud"
		WallPart.Kind.WINDOW_POST:
			return "post"
		WallPart.Kind.SILL:
			return "sill"
		WallPart.Kind.CRIPPLE:
			return "cripple stud" if named else "short stud"
		WallPart.Kind.TOP_PLATE:
			return "top plate"
		WallPart.Kind.BOTTOM_PLATE:
			return "bottom plate"
	return "stud"


static func message(level: WindowWallLevel) -> String:
	match level.outcome:
		WindowWallLevel.Outcome.NOT_TESTED:
			return _building(level)
		WindowWallLevel.Outcome.FAILS:
			return _failure(level)
		WindowWallLevel.Outcome.WINDOW_BLOCKED:
			return "The roof is held up, but now the window won't fit. Rewind and keep the opening clear."
		WindowWallLevel.Outcome.WINDOW_FELL:
			return "The roof never noticed, but the window had nothing to sit on. Rewind to put the sill back."
	return _holding(level)


static func _building(level: WindowWallLevel) -> String:
	if level.phase == WindowWallLevel.Phase.FRAME:
		for id in WindowWallPlan.PLAN_STUDS:
			if not level.parts.has(id):
				return "This is the front wall of your office. Tap the blue outlines to stand the studs."
		return "That matches the plan. Set the roof on it and see how it does."
	if level.phase == WindowWallLevel.Phase.FIX:
		if not level.beam():
			return "The weight over the window needs a way around it. You have more lumber now."
		return "Will the beam stay up there? Set the roof when you're ready."
	return "The roof is off. Change anything you like, then set it again."


static func _failure(level: WindowWallLevel) -> String:
	var pulled := ""
	if level.pulled == WindowWallPlan.BEAM:
		return (
			"Without the header, the weight above the window has nowhere to go. "
			+ "The wall sags and the glass breaks. Rewind to put it back."
		)
	if level.pulled:
		pulled = "That piece was carrying %d lb. " % roundi(level.pulled_pounds)
	if level.report.has_cause(LoadReport.Cause.BEAM_NOT_SUPPORTED):
		return pulled + "The beam came down with the roof. Its ends need something to stand on. Rewind and try again."
	if level.report.has_cause(LoadReport.Cause.BEAM_TOO_SMALL):
		return pulled + "Right idea, but this beam bends too far for a gap this wide. Rewind and try a bigger one."
	if level.report.has_cause(LoadReport.Cause.SILL_OVERLOADED):
		return pulled + "The post passed the roof's weight to the sill, and the sill gave way. Rewind."
	if level.phase == WindowWallLevel.Phase.FIX:
		return pulled + (
			"The wall sags and the glass cracks. Turn on Weight view to see where the roof's weight goes, "
			+ "then rewind."
		)
	return pulled + "The top plate can't bridge a gap that wide by itself. Rewind to put it back."


static func _holding(level: WindowWallLevel) -> String:
	if level.pulled:
		if level.pulled_pounds < 1.0:
			return "The wall shrugs. That piece wasn't carrying any weight."
		return (
			"Still standing. That piece carried %d lb, and its neighbors picked it up."
			% roundi(level.pulled_pounds)
		)
	if level.phase == WindowWallLevel.Phase.DONE:
		return "Wall done. Keep pulling pieces if you like."
	return (
		"It holds. That beam is a header, and the short posts under it are jack studs. "
		+ "Now pull pieces out and see which ones matter."
	)
