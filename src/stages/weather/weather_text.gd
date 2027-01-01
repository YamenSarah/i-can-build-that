class_name WeatherText
extends RefCounted
## Every word stage 6 says. A working builder should review these.

## In the order of the buttons, which must not give away the order they go on.
const LAYER_NAMES: Dictionary[Flashing.Layer, String] = {
	Flashing.Layer.WINDOW: "Window",
	Flashing.Layer.HEAD: "Top tape",
	Flashing.Layer.SILL: "Sill pan",
	Flashing.Layer.FLAP: "Wrap flap",
	Flashing.Layer.SIDES: "Side tape",
}
const CUT_NAMES: Dictionary[ShingleRoof.Cut, String] = {
	ShingleRoof.Cut.WHOLE: "Start whole",
	ShingleRoof.Cut.SIX_OFF: "Cut 6 inches off",
	ShingleRoof.Cut.HALF: "Start with half",
}
const LEAKS: Dictionary[Flashing.Joint, String] = {
	Flashing.Joint.ABOVE_WINDOW:
	"Rain ran down the wrap and in behind the tape above the window. What should cover that edge?",
	Flashing.Joint.TOP_CORNERS:
	"Rain got in at the top corners, behind the side tape. Which tape should be on the outside?",
	Flashing.Joint.SIDE_EDGES:
	"Rain got in behind the window's side edges. The tape only helps if it covers them.",
	Flashing.Joint.UNDER_WINDOW:
	"Water pooled at the bottom of the window with no way out. What should it land on?",
}
const NOTES: Array[Array] = [
	[
		WeatherJob.Phase.SHINGLE,
		"Flashing",
		(
			"Water runs down the outside of whatever it lands on, so every layer laps over the one "
			+ "below it. Work from the bottom up. The bottom edge of the window gets no tape or "
			+ "sealant, so water that does get in can run back out."
		)
	],
	[
		WeatherJob.Phase.STORM,
		"Shingles",
		(
			"Each row covers the nails and joints of the row below. Keep joints at least 6 inches "
			+ "from the ones underneath. The starter row sits under the first row, because that row "
			+ "has joints too. Real packs say how many nails to use and where."
		)
	],
	[
		WeatherJob.Phase.DONE,
		"Leaks show up late",
		(
			"A bad lap can stay hidden for weeks. By the time there is a stain indoors, the wood "
			+ "behind it has been wet for a long time."
		)
	],
]


static func message(job: WeatherJob) -> String:
	match job.phase:
		WeatherJob.Phase.FLASH:
			return _flash(job)
		WeatherJob.Phase.SHINGLE:
			return _shingle(job)
		WeatherJob.Phase.STORM:
			return _storm(job)
	return "Dry walls and a dry roof. Rain always lands on a layer that sheds it outside."


static func goals(job: WeatherJob) -> String:
	match job.phase:
		WeatherJob.Phase.FLASH:
			var on := job.flashing.order
			if on.is_empty():
				return ""
			var names: Array[String] = []
			for index in range(on.size() - 1, -1, -1):
				names.append(LAYER_NAMES[on[index]])
			return "Outside\n" + "\n".join(names) + "\nInside"
		WeatherJob.Phase.SHINGLE:
			return "Rows laid: %d of %d" % [job.roof.laid.size(), ShingleRoof.BY_HAND]
	return ""


static func main_button(job: WeatherJob) -> String:
	if not job.can_act():
		return ""
	match job.phase:
		WeatherJob.Phase.FLASH:
			return "Send the rain"
		WeatherJob.Phase.SHINGLE:
			return "Crew, finish it"
	return "Go back and fix it" if job.rained else "Wait out the storms"


static func next_button(job: WeatherJob) -> String:
	if not job.can_move_on():
		return ""
	if job.phase == WeatherJob.Phase.FLASH:
		return "On to the roof"
	return "Next stage" if job.rained else "Skip the storms"


static func notes(job: WeatherJob) -> Array:
	return (
		NOTES
		. filter(func(note: Array) -> bool: return job.phase >= note[0])
		. map(func(note: Array) -> Array: return [note[1], note[2]])
	)


static func _flash(job: WeatherJob) -> String:
	if job.rained:
		var leaks := job.flashing.leaks()
		if not leaks.is_empty():
			return LEAKS[leaks[0]]
		return "Every drop stayed outside. The crew will do the side window and door the same way."
	var count := job.flashing.order.size()
	if count == 0:
		return "Five layers keep rain out of this window. Each one covers part of the last. What goes on first?"
	if job.flashing.is_complete():
		return "All five are on. The crew will copy this onto the side window and door."
	if job.flashing.order[-1] == Flashing.Layer.WINDOW:
		return "The window's metal edge sits flat on the wall. Its bottom edge stays unsealed, so water can drain."
	return "Picture a raindrop running down the wall. Which layer should it land on last?"


static func _shingle(job: WeatherJob) -> String:
	var laid := job.roof.laid
	if laid.is_empty():
		return "Three rows by hand, then the crew copies you. Choose how a row starts, then tap where it goes."
	if job.roof.is_ready_for_crew():
		return "The crew will repeat your last two rows all the way up the roof. Happy with them?"
	if laid.size() == 1 and laid[0] == 0:
		return "That starter row sits under the first one. Water slips between shingles, so where should the next joints go?"
	return "Look at the joints in the row below before you choose how this one starts."


static func _storm(job: WeatherJob) -> String:
	if not job.rained:
		return "The roof is on. Give it %d weeks of storms, then look inside." % WeatherJob.WEEKS
	if not job.flashing.leaks().is_empty():
		return "There's a stain by every opening. The crew flashed them all the way you did the first one."
	var leaks := job.roof.leaks()
	if leaks.is_empty():
		return "%d weeks of storms, and it's bone dry inside." % WeatherJob.WEEKS
	if leaks[0].tucked:
		return "Stains on the ceiling. One row is tucked under the row below it, so water runs straight in."
	var text := "Stains on the ceiling. The joints line up, so water drops through one into the next."
	var copied := job.roof.copied_leaks()
	if copied > 0:
		text += " The crew copied that into %d more rows." % copied
	return text
