class_name OfficeShell
extends RefCounted
## What keeps January out: the insulation in the back wall and the sealant in the cracks.

const WARM := 68.0
## Warm enough to sit and work in.
const SNUG := 65.0
const OUTSIDE := 12.0
const DEGREES_PER_BAY := 6.0
const DEGREES_PER_GAP := 5.0

var batts: Array[Batt] = []
var gaps := AirGap.in_office()


func _init() -> void:
	for index in RoomPlan.BAYS:
		batts.append(Batt.new(RoomPlan.has_cable(index)))


func gap_at(wall: AirGap.Wall, at: Vector2) -> AirGap:
	for gap in gaps:
		if gap.wall == wall and gap.is_near(at):
			return gap
	return null


## How warm the heater can keep the office as it is now.
func warmth() -> float:
	var lost := 0.0
	for batt in batts:
		lost += batt.leak() * DEGREES_PER_BAY
	for gap in gaps:
		lost += (1.0 - gap.amount()) * DEGREES_PER_GAP
	return maxf(WARM - lost, OUTSIDE)


## Bays that leak heat.
func cold_bays() -> Array[int]:
	var found: Array[int] = []
	for index in batts.size():
		if batts[index].leak() > 0.0:
			found.append(index)
	return found


func open_gaps() -> Array[AirGap]:
	return gaps.filter(func(gap: AirGap) -> bool: return not gap.is_sealed())
