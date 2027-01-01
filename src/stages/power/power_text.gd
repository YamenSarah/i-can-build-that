class_name PowerText
extends RefCounted
## Every word stage 7 says. An electrician should review these.

const WIRE_NAMES: Dictionary[OutletWiring.Wire, String] = {
	OutletWiring.Wire.HOT: "Black wire",
	OutletWiring.Wire.NEUTRAL: "White wire",
	OutletWiring.Wire.GROUND: "Bare wire",
}
const PART_NAMES: Dictionary[LightLoop.Part, String] = {
	LightLoop.Part.HOT: "the black wire to the switch",
	LightLoop.Part.SWITCHED: "the wire from the switch to the light",
	LightLoop.Part.NEUTRAL: "the white wire back",
	LightLoop.Part.GROUND: "the bare wire",
}
const READINGS: Dictionary[OutletWiring.Reading, String] = {
	OutletWiring.Reading.GOOD:
	"Wired right. Power comes in on black, goes back on white, and the bare wire stands by.",
	OutletWiring.Reading.NOTHING:
	"Nothing. Power has no way in. Breaker off, test, and look again.",
	OutletWiring.Reading.NO_WAY_BACK:
	"The black wire is live, but a lamp stays dark. Power needs a way back to the breaker box.",
	OutletWiring.Reading.NO_SAFETY:
	"A lamp works, but the tester says there's no ground. If something breaks, power has no safe way out.",
	OutletWiring.Reading.SWAPPED:
	"A lamp works, but black and white are swapped. Parts of the lamp stay live even when it's off.",
	OutletWiring.Reading.LIVE_METAL:
	"The black wire is on the green screw, so the metal parts are live. Breaker off, now.",
	OutletWiring.Reading.MIXED:
	"Power is going back the wrong way, through a wire that's there for safety. Breaker off, and look again.",
}
const DISCLAIMER := (
	"This is a simplified lesson. Real wiring rules vary by place, and most places need a permit "
	+ "and an inspection. Ask a licensed electrician before doing this at home."
)
const NOTES: Array[Array] = [
	[
		PowerJob.Phase.CABLE,
		"Holes in studs",
		(
			"Drill through the middle. Leave at least 1 1/4 inches of wood between the hole and the "
			+ "face of the stud, so a screw can't reach the cable. If you can't, cover that spot "
			+ "with a steel plate."
		)
	],
	[
		PowerJob.Phase.WIRE,
		"Leave yourself some cable",
		(
			"At least 6 inches should stick out of the box, or there's nothing to work with. Staple "
			+ "the cable close to the box, and every few feet where it runs along a stud."
		)
	],
	[
		PowerJob.Phase.LIGHT,
		"Off, then test",
		(
			"Switch off the breaker, then test the wires before you touch them. Black goes to the "
			+ "brass screw, white to silver, bare to green."
		)
	],
	[
		PowerJob.Phase.CHECK,
		"Power runs in a loop",
		(
			"It leaves the breaker box on the black wire, goes through the light, and comes back on "
			+ "the white one. A switch is a gap you can open. The bare wire carries nothing until "
			+ "something goes wrong."
		)
	],
]


static func message(job: PowerJob) -> String:
	match job.phase:
		PowerJob.Phase.DRILL:
			return _drill(job)
		PowerJob.Phase.CABLE:
			return _cable(job)
		PowerJob.Phase.WIRE:
			return _wire(job)
		PowerJob.Phase.LIGHT:
			return _light(job)
		PowerJob.Phase.CHECK:
			return _check(job)
	return "The office has power. Once the walls are closed, nobody will see any of this."


static func goals(job: PowerJob) -> String:
	match job.phase:
		PowerJob.Phase.DRILL:
			return "Drilled: %d of %d" % [StudRun.STUDS - job.run.holes.count(-1.0), StudRun.STUDS]
		PowerJob.Phase.CABLE:
			return cable_length(job)
		PowerJob.Phase.WIRE:
			return "Breaker: %s" % ("on" if job.breaker_on else "off")
		PowerJob.Phase.LIGHT:
			return (
				"%s Put the light out\n%s Find a spare wire"
				% [_tick(job.goal_broke_loop), _tick(job.goal_spare_part)]
			)
	return ""


static func cable_length(job: PowerJob) -> String:
	return "Out of the box: %d in" % int(job.run.spare())


## The orange button, for the phases that have one.
static func main_button(job: PowerJob) -> String:
	match job.phase:
		PowerJob.Phase.WIRE:
			return "Breaker off" if job.breaker_on else "Breaker on"
		PowerJob.Phase.LIGHT:
			return "Switch off" if job.light.switch_on else "Switch on"
		PowerJob.Phase.CHECK:
			return "" if job.screws_in else "Try wall screws"
	return ""


static func next_button(job: PowerJob) -> String:
	if not job.can_move_on():
		return ""
	match job.phase:
		PowerJob.Phase.DRILL:
			return "Pull the cable"
		PowerJob.Phase.CABLE:
			return "Wire the outlet"
		PowerJob.Phase.WIRE:
			return "On to the light"
		PowerJob.Phase.LIGHT:
			return "Last check"
	return "Next stage" if job.screws_in else "Skip the check"


static func notes(job: PowerJob) -> Array:
	var found := (
		NOTES
		. filter(func(note: Array) -> bool: return job.phase >= note[0])
		. map(func(note: Array) -> Array: return [note[1], note[2]])
	)
	found.append(["Before you try this at home", DISCLAIMER])
	return found


static func _tick(done: bool) -> String:
	return "[x]" if done else "[  ]"


static func _drill(job: PowerJob) -> String:
	if not job.run.too_far_back().is_empty():
		return "That's close to the outside, where panel nails come through. Rewind and drill it again."
	match job.last_drilled:
		StudRun.Drilled.CENTERED:
			if job.run.all_drilled() and job.run.bare_studs().is_empty():
				return "A clear path, with solid wood on both sides of it."
			if not job.run.all_drilled():
				return "Right through the middle, with wood on both sides to protect the cable."
		StudRun.Drilled.NEAR_ROOM:
			return "That hole is close to the room side. What happens when someone screws into this stud?"
	if job.run.all_drilled():
		return "The cable has a path. Is every hole deep enough inside the wood?"
	return "The cable has to get from the breaker box to that outlet. Tap the side of each stud to drill it."


static func _cable(job: PowerJob) -> String:
	var spare := job.run.spare()
	if spare <= 0.0:
		return "Press and hold anywhere to pull cable through. Let go when there's enough sticking out of the box."
	if spare < StudRun.ENOUGH:
		return "Could you hold that with pliers and wrap it around a screw? Pull a little more."
	if spare > StudRun.TOO_MUCH:
		return "That won't fold into the box, so you'll trim it. Too long is easy to fix. Too short isn't."
	return "That's enough to work with, and it still folds into the box."


static func _wire(job: PowerJob) -> String:
	if job.refused:
		if job.breaker_on:
			return "Stop. The breaker is still on, so that wire could be live."
		return "The breaker is off, but is it the right one? Use the tester before you touch a wire."
	if job.tester_out:
		if not job.breaker_on:
			return "The tester stays dark. These wires are dead, so it's safe to work."
		if job.outlet.joined.is_empty():
			return "The tester lights up. There's power in that cable."
		return READINGS[job.outlet.reading()]
	if job.breaker_on and not job.outlet.joined.is_empty():
		return "Power's on. What does the tester say?"
	if job.outlet.is_full():
		return "All three are on. Turn the breaker on and test it."
	if job.checked_dead:
		return "Pick a wire, then tap the screw it belongs on. The screws are different colors for a reason."
	return "The electrician joined this cable to the breaker box. What do you do before touching a wire?"


static func _light(job: PowerJob) -> String:
	var light := job.light
	if light.missing.is_empty():
		if not light.switch_on:
			return "The crew ran the ceiling light. The switch is open, so the loop has a gap. Close it."
		return "The loop is whole. Tap a wire to take it out. The game cuts the power first, as you always should."
	if light.is_lit():
		return "The light doesn't need the bare wire. It's there for the day something breaks."
	if light.switch_on:
		var part: String = PART_NAMES[light.gap()]
		return "Without %s the loop is broken, so nothing flows anywhere in the light." % part
	return "The switch is open. Close it to see what's left of the loop."


static func _check(job: PowerJob) -> String:
	var bare := job.run.bare_studs()
	if not job.screws_in:
		return "Soon these studs get covered, and screws go in where nobody can see the cable. Try it now."
	if bare.is_empty():
		return "Not one screw can reach the cable. It's ready to be covered."
	return (
		"%s hit the cable. What could you put over that spot to stop a screw?"
		% ("A screw" if bare.size() == 1 else "%d screws" % bare.size())
	)
