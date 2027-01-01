class_name BaseLevel
extends RefCounted
## The rules of stage 1: make a flat, packed gravel pad, set the skids, and see whether what
## stands on them is level. Knows nothing about graphics.

signal changed
signal happened(what: Happening)

enum Step { BUILD, TESTING, FAILED, PASSED }
enum Happening { RAKED, PACKED, MEASURED, PLACED, PULLED, REWOUND, TESTED }
## What the test found, worst first.
enum Fault { NONE, SETTLED, TILTED, ROCKS }

const TOOLS: Array[StringName] = [&"rake", &"tamper", &"level", &"skid", &"pull"]
const SKIDS := 3
## The level's bubble is between its lines up to this far out, over eight feet.
const LEVEL_ENOUGH := 0.6
## Out by more than this either way, and a door swings by itself. It is looser than the level,
## so gravel that reads level both ways never fails for being tilted.
const SWINGS_AT := 1.0
## A skid with a dip under it deeper than this rocks.
const FLAT_ENOUGH := 0.8
const MOST_UNDO := 20


## What the level showed the last time it was laid down one way.
class Reading:
	var at: Vector2
	var along_x: bool
	## How much higher the right end, or the front end, is over eight feet.
	var rise: float


var plan: FloorPlan
var pad: GravelPad
var skids: Array[bool] = [false, false, false]
var step := Step.BUILD
var fault := Fault.NONE
var reading: Reading
## Readings taken since the gravel last moved.
var checked_across := false
var checked_deep := false
var has_raked := false
## How far the finished base is out, over eight feet: to the right, then to the front.
var tilt := Vector2.ZERO

var _history: Array[Dictionary] = []
var _before_test: Dictionary
var _last_rake := Vector2.INF
## True until this stroke moves, because a tap with the rake changes nothing.
var _is_new_stroke := false


func _init(floor_plan := FloorPlan.new(), number := 7) -> void:
	plan = floor_plan
	var chance := RandomNumberGenerator.new()
	chance.seed = number
	pad = GravelPad.new(plan.pad(), chance)


func skids_set() -> int:
	return skids.count(true)


func can_use(tool: StringName) -> bool:
	if step != Step.BUILD:
		return false
	match tool:
		&"skid":
			return skids_set() < SKIDS
		&"pull":
			return skids_set() > 0
		&"rake", &"tamper", &"level":
			return skids_set() == 0
	return false


func can_test() -> bool:
	return step == Step.BUILD and skids_set() == SKIDS


## Start a stroke of the rake.
func start_rake(at: Vector2) -> bool:
	if not can_use(&"rake"):
		return false
	_last_rake = at
	_is_new_stroke = true
	return true


func move_rake(at: Vector2) -> void:
	if _last_rake == Vector2.INF or at.distance_to(_last_rake) < 1.0:
		return
	if _is_new_stroke:
		_is_new_stroke = false
		_remember()
	pad.rake(_last_rake, at)
	_last_rake = at
	has_raked = true
	checked_across = false
	checked_deep = false
	reading = null
	_tell(Happening.RAKED)


func end_rake() -> void:
	if _last_rake == Vector2.INF:
		return
	pad.drop_load(_last_rake)
	_last_rake = Vector2.INF
	changed.emit()


## Hit the patch under this point with the tamper.
func tamp(at: Vector2) -> bool:
	if not can_use(&"tamper"):
		return false
	var patch := pad.patch_at(at)
	if patch < 0 or pad.packed[patch]:
		return false
	_remember()
	pad.tamp(patch)
	_tell(Happening.PACKED)
	return true


## Lay the level on a straight board through this point. Doing it again turns the board.
func lay_level(at: Vector2) -> bool:
	if not can_use(&"level") or not pad.area.has_point(at):
		return false
	var along_x := true
	if reading:
		along_x = not reading.along_x
	reading = Reading.new()
	reading.at = at
	reading.along_x = along_x
	reading.rise = pad.rise(at, along_x)
	if along_x:
		checked_across = true
	else:
		checked_deep = true
	_tell(Happening.MEASURED)
	return true


## Where the bubble sits, from -1 to 1. It floats to the high end.
static func bubble(rise: float) -> float:
	return clampf(rise / 2.5, -1.0, 1.0)


static func reads_level(rise: float) -> bool:
	return absf(rise) <= LEVEL_ENOUGH


func place_skid(index: int) -> bool:
	if not can_use(&"skid") or index < 0 or skids[index]:
		return false
	_remember()
	skids[index] = true
	_tell(Happening.PLACED)
	return true


func pull_skid(index: int) -> bool:
	if not can_use(&"pull") or index < 0 or not skids[index]:
		return false
	_remember()
	skids[index] = false
	_tell(Happening.PULLED)
	return true


## Let a rainy year go by, then see what stands on the base.
func test() -> bool:
	if not can_test():
		return false
	_before_test = _snapshot()
	var was_tilted := _is_tilted(_tilt())
	var chance := RandomNumberGenerator.new()
	chance.seed = 11
	pad.settle(chance)
	tilt = _tilt()
	fault = Fault.NONE
	if _is_tilted(tilt):
		fault = Fault.TILTED if was_tilted else Fault.SETTLED
	elif _worst_dip() > FLAT_ENOUGH:
		fault = Fault.SETTLED if pad.patches_packed() < pad.packed.size() else Fault.ROCKS
	step = Step.TESTING
	_tell(Happening.TESTED)
	return true


## The test has played out, so say what it found.
func show_result() -> void:
	if step == Step.TESTING:
		step = Step.PASSED if fault == Fault.NONE else Step.FAILED
		changed.emit()


func can_rewind() -> bool:
	return step == Step.FAILED or (step == Step.BUILD and not _history.is_empty())


## Take back one thing, or the whole rainy year after a failed test.
func rewind() -> bool:
	if not can_rewind():
		return false
	if step == Step.FAILED:
		_restore(_before_test)
		# The gravel cannot be reached with the skids on it.
		skids.fill(false)
		_history = _history.filter(
			func(entry: Dictionary) -> bool: return not entry.skids.has(true)
		)
		# Setting the first skid is undone already.
		_history.pop_back()
		step = Step.BUILD
		fault = Fault.NONE
		tilt = Vector2.ZERO
	else:
		_restore(_history.pop_back())
	_last_rake = Vector2.INF
	_tell(Happening.REWOUND)
	return true


## What later stages may want to know, as plain values.
func facts() -> Dictionary:
	return {"out_of_level": snappedf(tilt.length(), 0.01), "packed": pad.patches_packed()}


static func _is_tilted(slope: Vector2) -> bool:
	return maxf(absf(slope.x), absf(slope.y)) > SWINGS_AT


## The slope of the best flat fit through the gravel under the skids, over eight feet.
func _tilt() -> Vector2:
	var points := _under_skids()
	var middle := Vector3.ZERO
	for point in points:
		middle += point / points.size()
	var top := Vector2.ZERO
	var spread := Vector2.ZERO
	# The points form an even grid, so the two directions do not affect each other.
	for point in points:
		var off := point - middle
		top += Vector2(off.x, off.y) * off.z
		spread += Vector2(off.x * off.x, off.y * off.y)
	return top / spread * 96.0


func _worst_dip() -> float:
	var points := _under_skids()
	var average := 0.0
	for point in points:
		average += point.z / points.size()
	var worst := 0.0
	for point in points:
		var flat := average + (point.x * tilt.x + (point.y - plan.middle()) * tilt.y) / 96.0
		worst = maxf(worst, flat - point.z)
	return worst


## Points along each skid, with the height of the gravel as Z.
func _under_skids() -> Array[Vector3]:
	var points: Array[Vector3] = []
	for z in plan.skid_zs():
		for number in 9:
			var x := lerpf(-0.5, 0.5, number / 8.0) * (plan.width - 6.0)
			points.append(Vector3(x, z, pad.height_at(Vector2(x, z))))
	return points


func _snapshot() -> Dictionary:
	return {
		"heights": pad.heights.duplicate(),
		"packed": pad.packed.duplicate(),
		"skids": skids.duplicate()
	}


func _remember() -> void:
	_history.append(_snapshot())
	if _history.size() > MOST_UNDO:
		_history.pop_front()


func _restore(snapshot: Dictionary) -> void:
	pad.heights = snapshot.heights.duplicate()
	pad.packed = snapshot.packed.duplicate()
	pad.load = 0.0
	skids = snapshot.skids.duplicate()
	reading = null
	checked_across = false
	checked_deep = false


func _tell(what: Happening) -> void:
	happened.emit(what)
	changed.emit()
