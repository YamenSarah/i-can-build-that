class_name BracingText
extends RefCounted
## Every word of the bracing stage, kept in one place so a builder can review it.

const NOTE_FOLD: Array = [
	"Why walls fold",
	(
		"Four boards nailed in a square can fold flat, however strong the boards are. A sheet "
		+ "nailed across them can't change shape, so they can't either."
	)
]
const NOTE_NAILS: Array = [
	"Nail spacing",
	(
		"The nails do the holding. Many US codes ask for one every 6 inches around a panel's "
		+ "edges and every 12 in the middle."
	)
]
const NOTE_WALLS: Array = [
	"Which wall does the work",
	(
		"Wind on one wall is stopped by the walls beside it, the ones that run the way it blows. "
		+ "Big openings leave those walls less panel to do it with."
	)
]
const WALL_NAMES: Dictionary[StringName, String] = {
	&"front": "front wall",
	&"back": "back wall",
	&"left": "window side",
	&"right": "door side",
}


static func notes(level: BracingLevel) -> Array:
	var found: Array = []
	if level.phase >= BracingLevel.Phase.NAIL:
		found.append(NOTE_FOLD)
	if level.phase >= BracingLevel.Phase.EXPLORE:
		found.append(NOTE_NAILS)
	if level.phase == BracingLevel.Phase.DONE:
		found.append(NOTE_WALLS)
	return found


static func main_button(level: BracingLevel) -> String:
	return "Let the wind blow" if level.can_test() else ""


static func next_button(level: BracingLevel) -> String:
	if level.phase == BracingLevel.Phase.DONE:
		return "Finish the bracing"
	if not level.can_move_on():
		return ""
	match level.phase:
		BracingLevel.Phase.BARE:
			return "Add a panel"
		BracingLevel.Phase.NAIL:
			return "Crew, copy this"
	return "Get it inspected"


static func goals(level: BracingLevel) -> String:
	if level.phase != BracingLevel.Phase.EXPLORE:
		return ""
	return (
		"Pull panels off\n%s One it can spare\n%s One it can't"
		% [_tick(level.goal_spare), _tick(level.goal_needed)]
	)


static func message(level: BracingLevel) -> String:
	match level.phase:
		BracingLevel.Phase.BARE:
			if level.is_tested:
				return (
					"Every stud is still whole, and the office folded anyway. Nails at the ends "
					+ "of a stud act like hinges."
				)
			return "The walls hold weight, and they look solid. See how they do in the wind."
		BracingLevel.Phase.NAIL:
			return _nailing(level)
		BracingLevel.Phase.COVERED:
			if not level.is_tested:
				return (
					"Every panel is nailed the way you did it, with %d nails in all. Try the wind."
					% level.site.nail_count()
				)
			return _folded(level) + " Its panels need more nails."
		BracingLevel.Phase.EXPLORE:
			return _exploring(level)
		BracingLevel.Phase.ASK:
			return _asking(level)
	return (
		"Right. Wind on the front tries to fold the two sides, and their panels refuse. "
		+ "The office is braced."
	)


static func _nailing(level: BracingLevel) -> String:
	var gap := level.nailing.spacing
	if gap > 0.0:
		return (
			(
				"One nail every %d inches. The gun ran it all the way around, %d nails. The crew "
				% [int(gap), PanelNailing.nails_for(level.nailing.size, gap).size()]
			)
			+ "will copy it exactly."
		)
	if level.nailing.placed.is_empty():
		return (
			"This panel ties the studs together, once it is nailed. Tap its left edge to "
			+ "drive the first nail."
		)
	return "Now the second. The gap between these two sets the gap for the whole panel."


static func _folded(level: BracingLevel) -> String:
	var wind := level.folded_in as BracingSite.Wind
	var names: Array = level.folding(wind).map(
		func(id: StringName) -> String: return WALL_NAMES[id]
	)
	return "The %s folded." % " and the ".join(names)


static func _exploring(level: BracingLevel) -> String:
	if level.is_folded():
		return (
			_folded(level)
			+ " The openings left it little panel to begin with, so it can't lose any. Rewind."
		)
	if level.is_tested and level.can_rewind():
		return "Still standing. The walls that were left had enough panel to take the push."
	if level.can_rewind():
		return "Now see if the office can do without it."
	return (
		"It barely moved. Tap a panel to pull it off, and find out which ones the office "
		+ "can't lose."
	)


static func _asking(level: BracingLevel) -> String:
	if level.last_answer == &"":
		return (
			"The inspector asks: wind is pushing on the front of the office. Tap a wall that "
			+ "stops it folding."
		)
	return (
		(
			"The %s faces that wind, so it only gets pushed. Which walls run the same way the "
			% WALL_NAMES[level.last_answer]
		)
		+ "wind blows?"
	)


static func _tick(done: bool) -> String:
	return "✓" if done else "○"
