class_name NailJob
extends RefCounted
## Nailing the top plate to the studs. Knows where a nail holds, how a hammer blow lands and
## which studs stay put in the wind. Times come in from outside, so tests need no clock.

enum Hit { NOWHERE, STARTED, CLEAN, WEAK, RUSHED, SUNK, BENT, PULLED, FIRED }
enum Fault { NONE, MISSED_STUD, SPLIT }


class Nail:
	## Inches from the middle of the stud's end: along the wall, then front to back.
	var at: Vector2
	var joint: int
	## 0 is just touching the wood and 1 is all the way in.
	var sunk := 0.0
	var rushed_hits := 0
	var bent := false
	var fault := Fault.NONE

	func is_in() -> bool:
		return sunk >= 1.0

	func holds() -> bool:
		return is_in() and not bent and fault == Fault.NONE


## A stud needs this many good nails at its end. One lets it twist.
const ENOUGH := 2
const MOST := 6
## Seconds between blows when hammering at an easy, steady pace.
const BEAT := 0.55
const STEADY_FROM := 0.38
const STEADY_TO := 0.85
const RUSHED_UNDER := 0.28
const RUSHED_HITS_TO_BEND := 2
## Joints nailed by hand before the nail gun arrives.
const BY_HAND := 2
const PLATE_HALF_DEPTH := 1.75
const STUD_HALF_WIDTH := 0.75
## Closer than this to the edge of the wood, or to another nail, and it splits.
const EDGE := 0.4
const APART := 0.8
## How far from a stud a tap still means that stud.
const REACH := 4.0

## Studs that meet the top plate, from left to right, and the x of each.
var joints: Array[StringName] = []
var centers: Array[float] = []
var nails: Array[Nail] = []
var current := 0
var has_gun := false
## Nails shot with the gun so far.
var fired := 0
## Good nails in a row, without a bent, split or missed one.
var streak := 0
## Half the size of the face being nailed, across the line of joints.
var half_depth := PLATE_HALF_DEPTH
var enough := ENOUGH

var _last_blow := -INF


## Nailing into the ends of pieces that are not part of a wall, such as floor joists.
static func at_points(xs: Array[float], face_half_depth: float) -> NailJob:
	var job := NailJob.new()
	job.centers = xs
	for index in xs.size():
		job.joints.append(StringName("joint_%d" % index))
	job.half_depth = face_half_depth
	return job


func _init(site: WallSite = null) -> void:
	if not site:
		return
	var studs: Array[WallPart] = []
	for part: WallPart in site.parts.values():
		if part.kind in [WallPart.Kind.STUD, WallPart.Kind.KING_STUD]:
			studs.append(part)
	studs.sort_custom(func(a: WallPart, b: WallPart) -> bool: return a.left() < b.left())
	for part in studs:
		joints.append(part.id)
		centers.append(part.middle().x)


## The nail still being driven, or null.
func open_nail() -> Nail:
	if nails.is_empty() or (nails[-1].is_in() and not nails[-1].bent):
		return null
	return nails[-1]


## One tap. Starts a nail at this point on the plate, or hits the one already started.
func tap(x: float, z: float, seconds: float, with_gun := false) -> Hit:
	var nail := open_nail()
	if nail:
		return _blow(nail, seconds)
	var joint := _nearest(x)
	var at := Vector2(x - centers[joint], z)
	if absf(z) > half_depth or absf(at.x) > REACH or good_nails(joint) >= MOST:
		return Hit.NOWHERE
	nail = Nail.new()
	nail.joint = joint
	nail.at = at
	nail.fault = _fault_at(joint, at)
	nails.append(nail)
	current = joint
	if with_gun and has_gun:
		nail.sunk = 1.0
		fired += 1
		_count(nail)
		_go_on_if_matched()
		return Hit.FIRED
	nail.sunk = 0.1
	_last_blow = seconds
	return Hit.STARTED


## Pull the last nail back out.
func undo() -> bool:
	if nails.is_empty():
		return false
	var nail: Nail = nails.pop_back()
	current = nail.joint
	streak = 0
	return true


func is_last() -> bool:
	return current >= joints.size() - 1


## Take out a bent or half driven nail, so the next tap starts a fresh one.
func drop_open_nail() -> void:
	if open_nail():
		nails.pop_back()
		streak = 0


func next_joint() -> void:
	drop_open_nail()
	current = mini(current + 1, joints.size() - 1)
	var nailed := 0
	for index in joints.size():
		nailed += int(good_nails(index) > 0)
	if nailed >= BY_HAND:
		has_gun = true


func good_nails(joint: int) -> int:
	return (
		nails.filter(func(nail: Nail) -> bool: return nail.joint == joint and nail.holds()).size()
	)


## Studs the wind can move, and how many good nails each has.
func loose() -> Dictionary[StringName, int]:
	var found: Dictionary[StringName, int] = {}
	for index in joints.size():
		var good := good_nails(index)
		if good < enough:
			found[joints[index]] = good
	return found


## Go to the first stud that still needs work.
func go_to_first_loose() -> void:
	current = 0
	for index in joints.size():
		if good_nails(index) < enough:
			current = index
			return


func _blow(nail: Nail, seconds: float) -> Hit:
	if nail.bent:
		nails.pop_back()
		return Hit.PULLED
	var pause := seconds - _last_blow
	_last_blow = seconds
	if pause < RUSHED_UNDER:
		nail.rushed_hits += 1
		nail.sunk = minf(nail.sunk + 0.1, 0.9)
		if nail.rushed_hits >= RUSHED_HITS_TO_BEND:
			nail.bent = true
			streak = 0
			return Hit.BENT
		return Hit.RUSHED
	var steady := pause >= STEADY_FROM and pause <= STEADY_TO
	nail.sunk += 0.3 if steady else 0.2
	if nail.sunk >= 0.99:
		nail.sunk = 1.0
		_count(nail)
		return Hit.SUNK
	return Hit.CLEAN if steady else Hit.WEAK


func _count(nail: Nail) -> void:
	streak = streak + 1 if nail.holds() else 0


## With the gun, move along once this stud has as many good nails as the one before it.
func _go_on_if_matched() -> void:
	if is_last() or current == 0:
		return
	var pattern := good_nails(current - 1)
	if pattern > 0 and good_nails(current) >= pattern:
		next_joint()


func _nearest(x: float) -> int:
	var best := 0
	for index in centers.size():
		if absf(centers[index] - x) < absf(centers[best] - x):
			best = index
	return best


func _fault_at(joint: int, at: Vector2) -> Fault:
	if absf(at.x) > STUD_HALF_WIDTH:
		return Fault.MISSED_STUD
	if absf(at.y) > half_depth - EDGE:
		return Fault.SPLIT
	for other in nails:
		if other.joint == joint and other.at.distance_to(at) < APART:
			return Fault.SPLIT
	return Fault.NONE
