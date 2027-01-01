class_name Batt
extends RefCounted
## One strip of insulation in one bay. It works by holding still air, so it has to fill the
## bay without being squashed.

enum Fit { EMPTY, SHORT, SQUASHED, OVER_CABLE, SNUG }

## Being off by this many inches still fills the bay.
const CLOSE_ENOUGH := 1.5
## How far past the bottom of the bay a strip can be unrolled.
const MOST_EXTRA := 8.0

var has_cable := false
var filled := false
## Where it was cut, as a height above the floor.
var cut_at := RoomPlan.BAY_TOP
## Split along the cable, so half goes behind it and half in front.
var split := false


func _init(crosses_cable: bool) -> void:
	has_cable = crosses_cable


func fill(height: float) -> void:
	filled = true
	split = false
	cut_at = clampf(height, RoomPlan.BAY_BOTTOM - MOST_EXTRA, RoomPlan.BAY_TOP)
	if absf(cut_at - RoomPlan.BAY_BOTTOM) <= CLOSE_ENOUGH:
		cut_at = RoomPlan.BAY_BOTTOM


func clear() -> void:
	filled = false
	split = false
	cut_at = RoomPlan.BAY_TOP


func copy_from(other: Batt) -> void:
	filled = other.filled
	cut_at = other.cut_at
	split = other.split and has_cable


func crosses_cable_now() -> bool:
	return has_cable and filled and cut_at < RoomPlan.CABLE_HEIGHT


## The first thing wrong with it, from the worst down.
func fit() -> Fit:
	if not filled:
		return Fit.EMPTY
	if cut_at > RoomPlan.BAY_BOTTOM:
		return Fit.SHORT
	if cut_at < RoomPlan.BAY_BOTTOM:
		return Fit.SQUASHED
	if has_cable and not split:
		return Fit.OVER_CABLE
	return Fit.SNUG


## How much heat gets out here, from 0 to 1 for an empty bay.
func leak() -> float:
	if not filled:
		return 1.0
	var open := (cut_at - RoomPlan.BAY_BOTTOM) / (RoomPlan.BAY_TOP - RoomPlan.BAY_BOTTOM)
	var lost := 0.0
	if open > 0.0:
		# Cold air moves through a gap, so a small one costs more than its size.
		lost += 0.2 + open * 0.8
	elif open < 0.0:
		lost += 0.3
	if crosses_cable_now() and not split:
		lost += 0.3
	return minf(lost, 1.0)
