class_name OutletWiring
extends RefCounted
## Three wires, three screws, and what a tester reads for each way of joining them.

enum Wire { HOT, NEUTRAL, GROUND }
enum Screw { BRASS, SILVER, GREEN }
enum Reading { GOOD, NOTHING, NO_WAY_BACK, NO_SAFETY, SWAPPED, LIVE_METAL, MIXED }

const RIGHT: Dictionary[Wire, Screw] = {
	Wire.HOT: Screw.BRASS, Wire.NEUTRAL: Screw.SILVER, Wire.GROUND: Screw.GREEN
}

var joined: Dictionary[Wire, Screw] = {}


## Join a wire to a screw. Whatever was on that screw comes off.
func join(wire: Wire, screw: Screw) -> bool:
	if joined.get(wire, -1) == screw:
		return false
	for other: Wire in joined.keys():
		if joined[other] == screw:
			joined.erase(other)
	joined[wire] = screw
	return true


func is_full() -> bool:
	return joined.size() == RIGHT.size()


func reading() -> Reading:
	var hot: int = joined.get(Wire.HOT, -1)
	var neutral: int = joined.get(Wire.NEUTRAL, -1)
	if hot < 0:
		return Reading.NOTHING
	if hot == Screw.GREEN:
		return Reading.LIVE_METAL
	if neutral == Screw.GREEN or joined.get(Wire.GROUND, Screw.GREEN) != Screw.GREEN:
		return Reading.MIXED
	if neutral < 0:
		return Reading.NO_WAY_BACK
	if hot == Screw.SILVER:
		return Reading.SWAPPED
	return Reading.GOOD if joined.has(Wire.GROUND) else Reading.NO_SAFETY


## Whether a lamp plugged in here lights up. It can, and still be unsafe.
func lights_a_lamp() -> bool:
	return reading() in [Reading.GOOD, Reading.SWAPPED, Reading.NO_SAFETY]
