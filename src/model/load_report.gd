class_name LoadReport
extends RefCounted
## What LoadSolver found: where the weight went, what bent and what failed.

enum Cause {
	## A plate has to bridge a gap that is too wide for it.
	GAP_TOO_WIDE,
	## There is a beam, but its ends are not standing on anything.
	BEAM_NOT_SUPPORTED,
	## The beam is supported but bends too far.
	BEAM_TOO_SMALL,
	## The window sill bends under something standing on it.
	SILL_OVERLOADED,
	## A part has nothing left to stand on.
	COLLAPSE,
}

## Deflection is sampled at this many evenly spaced points along the wall.
const SAMPLES := 33


class Failure:
	var cause: Cause
	var part_id: StringName
	var from_x: float
	var to_x: float
	## Bending compared with what the part can take. 1.0 is the limit.
	var ratio: float


## One straight piece of the path that weight follows, for the weight view.
class Flow:
	var part_id: StringName
	var from: Vector2
	var to: Vector2
	var pounds: float


## Weight that reached a failed part and has nowhere to go.
class Stranded:
	var part_id: StringName
	var at: Vector2
	var pounds: float


## The stretch of a horizontal part between two things holding it up.
class Span:
	var from_x: float
	var to_x: float
	var ratio: float
	## 0 when both ends are held. Otherwise the side that is held: -1 left, 1 right.
	var held_side: int


var failures: Array[Failure] = []
var flows: Array[Flow] = []
var stranded: Array[Stranded] = []
## Part id to the pounds that part carries.
var carried: Dictionary[StringName, float] = {}
## Parts with nothing under them. They fall when the weight lands.
var falling: Array[StringName] = []
## Part id to how far it bends down at each sample, in inches.
var deflection: Dictionary[StringName, PackedFloat32Array] = {}
## Parts that weight lands on from outside the wall, such as from a rafter.
var landed_on: Array[StringName] = []
## Part id to the parts directly below that it passes weight to.
var handoffs: Dictionary[StringName, Array] = {}
var ground_pounds := 0.0


func holds() -> bool:
	return failures.is_empty()


func stranded_pounds() -> float:
	var total := 0.0
	for item in stranded:
		total += item.pounds
	return total


func carried_by(part_id: StringName) -> float:
	return carried.get(part_id, 0.0)


func has_cause(cause: Cause) -> bool:
	return failures.any(func(failure: Failure) -> bool: return failure.cause == cause)


func max_deflection(part_id: StringName) -> float:
	var worst := 0.0
	for value: float in deflection.get(part_id, PackedFloat32Array()):
		worst = maxf(worst, value)
	return worst
