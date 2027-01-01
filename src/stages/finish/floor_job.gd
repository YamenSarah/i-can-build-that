class_name FloorJob
extends RefCounted
## Laying the floor. The back wall is not quite straight, and every row copies the first one.
## Distances are in inches from the true line of the back wall out into the room.

enum Result { NOT_LAID, CROOKED, TIGHT, WIDE, GOOD }

## How far the right end of the wall leans into the room.
const WALL_LEANS := 1.0
const CHALK_LINE := 1.25
## Wood swells in damp weather, so it needs this much room.
const ROOM_TO_SWELL := 0.25
## The widest gap a baseboard and its shoe molding cover.
const TRIM_COVERS := 1.5
const STRAIGHT_ENOUGH := 0.3
const FARTHEST := 5.0
const SNAP := 0.25
const PLANK := 6.0

## Where each end of the first row is. It starts pushed against the wall.
var left := 0.0
var right := WALL_LEANS
var laid := false


## Slide one end of the first row, and let it settle on the chalk line when close.
func slide(right_end: bool, to: float) -> void:
	if laid:
		return
	var nearest := WALL_LEANS if right_end else 0.0
	var spot := clampf(to, nearest, FARTHEST)
	if absf(spot - CHALK_LINE) < SNAP:
		spot = CHALK_LINE
	if right_end:
		right = spot
	else:
		left = spot


func tilt() -> float:
	return right - left


func left_gap() -> float:
	return left


func right_gap() -> float:
	return right - WALL_LEANS


## What the rest of the floor will turn out like with the first row here.
func outcome() -> Result:
	if absf(tilt()) > STRAIGHT_ENOUGH:
		return Result.CROOKED
	if minf(left_gap(), right_gap()) < ROOM_TO_SWELL:
		return Result.TIGHT
	if maxf(left_gap(), right_gap()) > TRIM_COVERS:
		return Result.WIDE
	return Result.GOOD


func result() -> Result:
	return outcome() if laid else Result.NOT_LAID


static func rows() -> int:
	return ceili((RoomPlan.DEPTH - RoomPlan.STUD_DEPTH) / PLANK)
