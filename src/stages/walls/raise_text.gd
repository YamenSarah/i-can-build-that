class_name RaiseText
extends RefCounted
## Every word of the second half of the walls stage.

const WALL_NAMES: Dictionary[StringName, String] = {
	&"front": "front wall",
	&"back": "back wall",
	&"left": "side wall",
	&"right": "door wall",
}
const NOTE_CUT: Array = [
	"Measure what it touches",
	(
		"A jack stud is the height of the opening, less the plate it stands on. A header is "
		+ "the width of the opening, plus the jack stud it rests on at each end."
	)
]
const NOTE_RAISE: Array = [
	"Corners and braces",
	(
		"A wall by itself falls over. It needs another wall at a corner, or a brace until "
		+ "there is one."
	)
]
const NOTE_DOOR: Array = [
	"Cut the doorway last",
	"The bottom plate runs across the door until the wall is up, to keep the wall stiff."
]


static func inches(length: float) -> String:
	return "%d 1/2" % int(length) if fmod(length, 1.0) > 0.25 else "%d" % int(length)


static func notes(level: RaiseLevel) -> Array:
	var found: Array = []
	if level.phase >= RaiseLevel.Phase.RAISE:
		found.append(NOTE_CUT)
	if level.phase >= RaiseLevel.Phase.DOORWAY:
		found.append(NOTE_RAISE)
	if level.phase == RaiseLevel.Phase.DONE:
		found.append(NOTE_DOOR)
	return found


static func main_button(level: RaiseLevel) -> String:
	if level.is_at_bench():
		return "Cut" if level.cutting.mark < level.cutting.board else ""
	if level.is_trying:
		match level.cutting.result:
			CutJob.Result.LONG:
				return "Trim it"
			CutJob.Result.SHORT:
				return "New board"
	return ""


static func next_button(level: RaiseLevel) -> String:
	if level.phase == RaiseLevel.Phase.DONE:
		return "Finish the walls"
	if not level.can_move_on():
		return ""
	return "Cut the header" if level.phase == RaiseLevel.Phase.JACK else "Raise the walls"


static func goals(level: RaiseLevel) -> String:
	if level.phase in [RaiseLevel.Phase.JACK, RaiseLevel.Phase.HEADER]:
		var fits := level.can_move_on()
		var is_header := level.phase == RaiseLevel.Phase.HEADER
		return (
			"The door wall\n%s Jack studs\n%s Header"
			% [_tick(is_header or fits), _tick(is_header and fits)]
		)
	var up := level.raising.standing
	return (
		"Walls standing\n%s Front\n%s Side\n%s Back\n%s Door"
		% [_tick(true), _tick(&"left" in up), _tick(&"back" in up), _tick(&"right" in up)]
	)


static func message(level: RaiseLevel) -> String:
	match level.phase:
		RaiseLevel.Phase.JACK, RaiseLevel.Phase.HEADER:
			return _tried(level) if level.is_trying else _bench(level)
		RaiseLevel.Phase.RAISE:
			return _raising(level)
		RaiseLevel.Phase.DOORWAY:
			return "All four walls are up. Tap the plate across the doorway to cut it out."
	return "Four walls, tied at the corners. Now nobody has to step over the plate to get in."


static func _bench(level: RaiseLevel) -> String:
	if level.cutting.result == CutJob.Result.LONG:
		return "Slide the mark down to take a little more off."
	if level.phase == RaiseLevel.Phase.JACK:
		return (
			"Cut a jack stud for the door. The opening is 80 inches high from the floor, and the "
			+ "stud stands on a plate that is 1 1/2 inches thick. Slide the mark along the tape."
		)
	return (
		"Now the header. The opening is 34 inches wide, and the header rests on a jack stud "
		+ "1 1/2 inches thick at each end."
	)


static func _tried(level: RaiseLevel) -> String:
	var gap := inches(absf(level.cutting.error()))
	var is_jack := level.phase == RaiseLevel.Phase.JACK
	match level.cutting.result:
		CutJob.Result.FITS:
			if is_jack:
				return "Snug under the header. Weight can pass straight down through it."
			return "It reaches right across both jack studs, so each end has something to stand on."
		CutJob.Result.LONG:
			return "It's %s inches too long to fit. Long is easy to fix." % gap
	if is_jack:
		return (
			"It's %s inches short. Weight can't cross a gap, so this stud would hold up nothing."
			% gap
		)
	return "It's %s inches short, so one end isn't fully on its jack stud." % gap


static func _raising(level: RaiseLevel) -> String:
	var job := level.raising
	if not job.current:
		if job.standing.size() == 1:
			return (
				"The crew framed the other walls flat on the ground. Tap the one you want to "
				+ "raise first."
			)
		return "It's up. Tap the next wall."
	var wall: String = WALL_NAMES[job.current]
	match job.state:
		RaiseJob.State.LIFTING:
			return "Let go!" if job.is_plumb() else "Keep holding. Watch the bubble."
		RaiseJob.State.FALLING:
			return "Down it goes."
		RaiseJob.State.SINKING:
			return "Too soon. Hold again to catch it."
	if job.fell_alone:
		return (
			"It was upright, but it had nothing to lean on. Nail on a brace, or raise a wall "
			+ "that meets one already standing."
		)
	if job.went_over:
		return "That went past upright. Let go when the bubble is between the lines."
	if job.current in job.braced:
		return "The brace will hold the %s. Press and hold to lift it." % wall
	return "Press and hold to lift the %s. Let go when the bubble is between the lines." % wall


static func _tick(done: bool) -> String:
	return "✓" if done else "○"
