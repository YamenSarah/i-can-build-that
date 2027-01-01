class_name RoofClips
extends RefCounted
## Metal clips that tie each rafter to the wall, and what a storm's lift does to them.
## The strengths are rounded teaching numbers, not design values.

## Lift from a storm, less the roof's own weight, in pounds per square foot.
const LIFT := 35.0
## What the few slanted nails hold by themselves.
const SLANTED_NAILS := 80.0
const PER_NAIL := 60.0
const HOLES := 5
## Half a rafter with its overhang, in feet.
const HALF_RAFTER := 4.5

## Nails in the clip's upper half, which go into the rafter, and its lower half, into the wall.
var upper := 0
var lower := 0
## True for each rafter end that has a clip: all of the front ones, then all of the back ones.
var clipped: Array[bool] = []
var rafters: PackedFloat32Array


func _init(rafter_spots: PackedFloat32Array) -> void:
	rafters = rafter_spots
	clipped.resize(rafters.size() * 2)
	clipped.fill(false)


func clip_all() -> void:
	clipped.fill(true)


func has_any() -> bool:
	return clipped.any(func(on: bool) -> bool: return on)


## The clip is a chain from rafter to wall, so the side with fewer nails decides.
func strength(joint: int) -> float:
	return SLANTED_NAILS + (PER_NAIL * mini(upper, lower) if clipped[joint] else 0.0)


## Each rafter holds down the roof halfway to its neighbors.
func pull_on(joint: int) -> float:
	var index := joint % rafters.size()
	var from := rafters[maxi(index - 1, 0)]
	var to := rafters[mini(index + 1, rafters.size() - 1)]
	return LIFT * (to - from) / 2.0 / 12.0 * HALF_RAFTER


## Blow until nothing more lets go. Each step lists the joints that failed together, because a
## joint that lets go hands its pull to the ones beside it.
func storm() -> Array[PackedInt32Array]:
	var steps: Array[PackedInt32Array] = []
	var gone: Dictionary[int, bool] = {}
	while true:
		var failed := PackedInt32Array()
		var pulls := _pulls(gone)
		for joint in clipped.size():
			if not gone.has(joint) and pulls[joint] > strength(joint):
				failed.append(joint)
		if failed.is_empty():
			break
		for joint in failed:
			gone[joint] = true
		steps.append(failed)
	return steps


## A few loose joints rattle. The roof goes when a whole side has let go.
func roof_lifts() -> bool:
	var count := rafters.size()
	var lost := [0, 0]
	for failed in storm():
		for joint in failed:
			lost[joint / count] += 1
	return lost[0] == count or lost[1] == count


func _pulls(gone: Dictionary[int, bool]) -> PackedFloat32Array:
	var count := rafters.size()
	var pulls := PackedFloat32Array()
	for joint in clipped.size():
		pulls.append(0.0 if gone.has(joint) else pull_on(joint))
	for joint in gone:
		var beside: Array[int] = []
		for way: int in [-1, 1]:
			var at := joint + way
			while at >= 0 and at / count == joint / count and at < clipped.size():
				if not gone.has(at):
					beside.append(at)
					break
				at += way
		for other in beside:
			pulls[other] += pull_on(joint) / beside.size()
	return pulls
