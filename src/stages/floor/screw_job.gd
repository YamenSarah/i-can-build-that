class_name ScrewJob
extends RefCounted
## Screws through a floor sheet into the joists. Hold to drive and let go when the head is flush.

enum Result { NOWHERE, FLUSH, PROUD, TOO_DEEP, MISSED_JOIST }


class Screw:
	## Inches, seen from above.
	var at: Vector2
	## The joist it went into, or -1.
	var joint := -1
	## 1 is flush with the top of the sheet.
	var depth := 0.0

	func result() -> Result:
		if joint < 0:
			return Result.MISSED_JOIST
		if depth > DEEPEST:
			return Result.TOO_DEEP
		return Result.PROUD if depth < SHALLOWEST else Result.FLUSH

	func holds() -> bool:
		return result() == Result.FLUSH


const SHALLOWEST := 0.9
const DEEPEST := 1.14
const STRIPS_AT := 1.5
## Seconds of holding until the head is flush.
const DRIVE := 1.0
## How far from the middle of a joist still bites.
const BITES := 0.75
## Touching this close to a screw that stands proud drives that one further.
const SAME := 2.0

var sheet: Rect2
var joists: Array[float]
var screws: Array[Screw] = []
var driving: Screw

## Each screw driven, in order, with how deep it was before.
var _drives: Array[Array] = []


func _init(floor_sheet: Rect2, joist_xs: Array[float]) -> void:
	sheet = floor_sheet
	joists = joist_xs


func start(at: Vector2) -> bool:
	if driving or not sheet.has_point(at):
		return false
	for screw in screws:
		if screw.at.distance_to(at) < SAME and screw.result() == Result.PROUD:
			driving = screw
			_drives.append([screw, screw.depth])
			return true
	driving = Screw.new()
	driving.at = at
	for index in joists.size():
		if absf(joists[index] - at.x) <= BITES:
			driving.joint = index
	screws.append(driving)
	_drives.append([driving, 0.0])
	return true


func hold(seconds: float) -> void:
	if driving:
		driving.depth = minf(driving.depth + seconds / DRIVE, STRIPS_AT)


func let_go() -> Result:
	if not driving:
		return Result.NOWHERE
	var result := driving.result()
	driving = null
	return result


## Take back the last drive, which may have been a second go at an older screw.
func undo() -> bool:
	driving = null
	if _drives.is_empty():
		return false
	var last: Array = _drives.pop_back()
	var screw: Screw = last[0]
	screw.depth = last[1]
	if screw.depth == 0.0:
		screws.erase(screw)
	return true


## The joist with the best spread of good screws, or -1.
func best_joist() -> int:
	var best := -1
	var least := INF
	for index in joists.size():
		var found := pattern(index)
		var gap := widest_gap(found, sheet.size.y)
		if not found.is_empty() and gap < least:
			best = index
			least = gap
	return best


## Inches from the front edge of the sheet to each good screw in this joist.
func pattern(joist: int) -> Array[float]:
	var found: Array[float] = []
	for screw in screws:
		if screw.joint == joist and screw.holds():
			found.append(sheet.end.y - screw.at.y)
	found.sort()
	return found


## The longest stretch of a joist with no screw in it. The ends of the sheet count too, and
## the edge needs a screw within half the usual distance.
static func widest_gap(found: Array[float], long: float) -> float:
	if found.is_empty():
		return long * 2.0
	var widest := maxf(found[0], long - found[-1]) * 2.0
	for index in found.size() - 1:
		widest = maxf(widest, found[index + 1] - found[index])
	return widest
