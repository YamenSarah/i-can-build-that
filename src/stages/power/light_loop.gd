class_name LightLoop
extends RefCounted
## The ceiling light's loop: out from the breaker box, through the switch and the light, and back.

enum Part { HOT, SWITCHED, NEUTRAL, GROUND }

## The parts power flows through. The ground wire only works when something goes wrong.
const LOOP: Array[Part] = [Part.HOT, Part.SWITCHED, Part.NEUTRAL]

var missing: Array[Part] = []
var switch_on := false


func pull(part: Part) -> bool:
	if part in missing:
		return false
	missing.append(part)
	return true


func is_whole() -> bool:
	return not LOOP.any(func(part: Part) -> bool: return part in missing)


func is_lit() -> bool:
	return switch_on and is_whole()


## Parts that are live: everything from the breaker box up to the first gap.
func live() -> Array[Part]:
	var found: Array[Part] = []
	if Part.HOT in missing:
		return found
	found.append(Part.HOT)
	if switch_on and not Part.SWITCHED in missing:
		found.append(Part.SWITCHED)
		if not Part.NEUTRAL in missing:
			found.append(Part.NEUTRAL)
	return found
