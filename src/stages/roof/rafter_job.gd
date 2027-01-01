class_name RafterJob
extends RefCounted
## Marking and cutting the notch that lets a sloping rafter sit flat on a wall.
## The numbers are simplified for teaching.

enum Fit { UNCUT, MISSES_WALL, PERCHED, CRACKS, SITS }

const TALL := 5.5
## A notch deeper than a quarter of the rafter leaves too little wood.
const DEEPEST := TALL / 4.0
## The least wood that should rest on the wall, in inches.
const LEAST_SEAT := 1.5
const STEP := 0.125
const MOST_CUT := 3.0
## Any farther and the back notch would run off the end of the rafter.
const FARTHEST := 9.0
## A shallow notch to start with, so there is something to see and drag.
const FIRST_DEPTH := 0.25

## How far along the rafter the notch is from where the wall really is, in inches.
var offset: float
## Straight into the rafter from its bottom edge.
var depth := FIRST_DEPTH
var is_cut := false


func _init(start_offset := 9.0) -> void:
	offset = start_offset


func move_notch(to_offset: float, to_depth: float) -> void:
	if is_cut:
		return
	offset = clampf(snappedf(to_offset, STEP * 2.0), -FARTHEST, FARTHEST)
	depth = clampf(snappedf(to_depth, STEP), 0.0, MOST_CUT)


func cut() -> bool:
	if is_cut or depth <= 0.0:
		return false
	is_cut = true
	return true


func take_new_board() -> void:
	is_cut = false
	depth = FIRST_DEPTH


## How much of the rafter rests flat on the wall, in inches.
func seat() -> float:
	var level_cut := minf(depth / sin(OfficeSizes.slope()), OfficeSizes.WALL_THICK)
	return maxf(0.0, level_cut - absf(offset))


func fit() -> Fit:
	if not is_cut:
		return Fit.UNCUT
	if absf(offset) >= OfficeSizes.WALL_THICK / 2.0:
		return Fit.MISSES_WALL
	if depth > DEEPEST:
		return Fit.CRACKS
	return Fit.PERCHED if seat() < LEAST_SEAT else Fit.SITS


func holds() -> bool:
	return fit() == Fit.SITS
