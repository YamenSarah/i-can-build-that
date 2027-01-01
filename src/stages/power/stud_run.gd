class_name StudRun
extends RefCounted
## Holes through a row of studs and the cable that goes through them. Knows when a wall screw
## could reach the cable. Depths are in inches from the side of the stud that faces the room.

enum Drilled { NOWHERE, CENTERED, NEAR_ROOM, NEAR_OUTSIDE }

const STUDS := 4
const DEPTH := 3.5
const HOLE := 0.75
## Wood that has to be left between the hole and either face, or a steel plate instead.
const SAFE := 1.25
## Taps this close to the middle count as the middle, because a finger is wide.
const GUIDE := 0.35
## Inches of cable from the breaker box to the outlet box.
const LENGTH := 78.0
## Cable that should stick out of the box, so there is enough to work with.
const ENOUGH := 6.0
const TOO_MUCH := 12.0
const FAST := 34.0
const SLOW := 5.0

## Depth of each hole, or -1 where there is none yet.
var holes: Array[float] = [-1.0, -1.0, -1.0, -1.0]
var plates: Array[bool] = [false, false, false, false]
## Inches of cable pulled so far.
var pulled := 0.0


func is_drilled(stud: int) -> bool:
	return holes[stud] >= 0.0


func all_drilled() -> bool:
	return not holes.has(-1.0)


func drill(stud: int, depth: float) -> Drilled:
	if stud < 0 or stud >= STUDS or depth < 0.0 or depth > DEPTH or is_drilled(stud):
		return Drilled.NOWHERE
	if absf(depth - DEPTH / 2.0) <= GUIDE:
		depth = DEPTH / 2.0
	holes[stud] = clampf(depth, HOLE / 2.0, DEPTH - HOLE / 2.0)
	return check(stud)


func check(stud: int) -> Drilled:
	if not is_drilled(stud):
		return Drilled.NOWHERE
	if holes[stud] - HOLE / 2.0 < SAFE:
		return Drilled.NEAR_ROOM
	if DEPTH - holes[stud] - HOLE / 2.0 < SAFE:
		return Drilled.NEAR_OUTSIDE
	return Drilled.CENTERED


## A plate goes on the room side, over a hole. It does no harm where it is not needed.
func add_plate(stud: int) -> bool:
	if stud < 0 or stud >= STUDS or not is_drilled(stud) or plates[stud]:
		return false
	plates[stud] = true
	return true


## Studs where a screw through the wall panel could reach the cable.
func bare_studs() -> Array[int]:
	var found: Array[int] = []
	for stud in STUDS:
		if check(stud) == Drilled.NEAR_ROOM and not plates[stud]:
			found.append(stud)
	return found


## Studs drilled so far back that nails from outside could reach. No plate fits there.
func too_far_back() -> Array[int]:
	var found: Array[int] = []
	for stud in STUDS:
		if check(stud) == Drilled.NEAR_OUTSIDE:
			found.append(stud)
	return found


func pull(seconds: float) -> void:
	# It races through the studs, then slows down where the length matters.
	if pulled < LENGTH:
		pulled = minf(LENGTH, pulled + FAST * seconds)
	else:
		pulled = minf(LENGTH + 24.0, pulled + SLOW * seconds)


## Inches sticking out of the box.
func spare() -> float:
	return maxf(0.0, pulled - LENGTH)


func has_enough() -> bool:
	return spare() >= ENOUGH


func trim() -> void:
	if spare() > TOO_MUCH:
		pulled = LENGTH + 8.0
