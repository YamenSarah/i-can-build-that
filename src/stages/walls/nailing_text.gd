class_name NailingText
extends RefCounted
## What the level says while the player nails the wall and tests it in the wind.


static func message(level: WindowWallLevel) -> String:
	if level.nail_step == WindowWallLevel.NailStep.LYING:
		return _nailing(level)
	if level.nail_step == WindowWallLevel.NailStep.LOOSE:
		return (
			"There isn't a single nail in this wall yet. The roof's weight is pinning it in place. "
			+ "See how it does in the wind."
		)
	var loose := level.nails.loose()
	if loose.is_empty():
		return (
			"It swayed, but every stud stayed on its plate. "
			+ "Panels nailed over the studs will stiffen it later."
		)
	if level.nails.nails.is_empty():
		return (
			"Weight only pushes down. Wind pushes sideways and lifts, and nothing was holding "
			+ "the studs on. Lay the wall down and nail it."
		)
	if loose.values().has(0):
		return (
			"%s had no nail holding it, so the wind took it. Lay the wall down again."
			% ("One stud" if loose.values().count(0) == 1 else "Some studs")
		)
	return "A stud on one nail can twist, and it did. Lay the wall down and give it another."


static func goals(level: WindowWallLevel) -> String:
	if level.nail_step != WindowWallLevel.NailStep.LYING:
		return ""
	var job := level.nails
	var text := "Stud %d of %d" % [job.current + 1, job.joints.size()]
	text += "\nHolding: %d" % job.good_nails(job.current)
	text += "\nIn a row: %d" % job.streak
	return text


static func _nailing(level: WindowWallLevel) -> String:
	var job := level.nails
	var nail := job.open_nail()
	if nail and nail.bent:
		return "Too fast, and it bent. Tap to pull it out and try again."
	if nail:
		return "Tap anywhere to hit it. Keep a steady beat: hit when the ring closes."
	if level.last_hit == NailJob.Hit.NOWHERE:
		return "Tap on the plate, between the pencil lines."
	if not job.nails.is_empty() and level.last_hit in [NailJob.Hit.SUNK, NailJob.Hit.FIRED]:
		match job.nails[-1].fault:
			NailJob.Fault.MISSED_STUD:
				return "That one missed the stud and holds nothing. Aim between the pencil lines."
			NailJob.Fault.SPLIT:
				return "The wood split. Keep nails away from the edge and from each other."
	if job.has_gun and job.fired == 0:
		return "Here's a nail gun: one tap, one nail. Work your way along the wall."
	if job.good_nails(job.current) == 0:
		return "The pencil lines show where the stud is. Tap a spot to start a nail."
	return "How many does a stud need? You decide. The wind will check."
