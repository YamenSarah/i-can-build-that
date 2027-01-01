class_name PanelScrews
extends RefCounted
## The screws that hold the wall panels. Hold to drive one and let go at the right depth.
## Times come in from outside, so tests need no clock.

enum Depth { PROUD, GOOD, TORN }
enum Result { NOWHERE, PROUD, GOOD, TORN, MISSED_STUD, HIT_PLATE, HIT_CABLE }


class Screw:
	var at: Vector2
	## 1 is just below the paper, which is where it should stop.
	var sunk := 0.0
	var in_stud := true
	var by_crew := false

	func depth() -> Depth:
		if sunk < GOOD_FROM:
			return Depth.PROUD
		return Depth.GOOD if sunk <= GOOD_TO else Depth.TORN

	func holds() -> bool:
		return in_stud and depth() == Depth.GOOD


## Seconds of holding that sink a screw to just the right depth.
const DRIVE_SECONDS := 0.9
const GOOD_FROM := 0.88
const GOOD_TO := 1.16
const DEEPEST := 1.5
## Holding this close to a screw that sticks out drives it further.
const SAME_SCREW := 2.2
## How near the cable's height a screw in a stud hits the cable.
const CABLE_REACH := 1.6
## How far in the tip of a screw gets before it meets the cable.
const CABLE_DEPTH := 0.5
## By hand, before the crew takes over.
const BY_HAND := 4
const STUDS_BY_HAND := 2
const CREW_ROWS: Array[float] = [6.0, 18.0, 30.0, 42.0, 54.0, 66.0]

var screws: Array[Screw] = []
## Studs with a steel plate in front of the cable.
var plates: Array[int] = []
## Studs where a screw went into the cable.
var cable_hits: Array[int] = []

var _driving: Screw
var _sunk_before := 0.0
var _blocked := false


func _init(plated: Array[int]) -> void:
	plates = plated


func is_driving() -> bool:
	return _driving != null


## Press the drill against the panel.
func start(at: Vector2) -> bool:
	if _driving or not Rect2(0, 0, RoomPlan.PANEL_WIDTH, RoomPlan.BACK_HEIGHT).has_point(at):
		return false
	_driving = _near(at)
	if not _driving:
		_driving = Screw.new()
		_driving.at = at
		_driving.in_stud = _is_on_stud(at)
		screws.append(_driving)
	_sunk_before = _driving.sunk
	_blocked = _driving.in_stud and _at_cable(_driving.at) and _stud(_driving) in plates
	return true


## How deep the screw is after holding for this long.
func hold(seconds: float) -> float:
	if not _driving:
		return 0.0
	_driving.sunk = minf(_sunk_before + seconds / DRIVE_SECONDS, DEEPEST)
	if _blocked:
		_driving.sunk = minf(_driving.sunk, 0.4)
	return _driving.sunk


func release(seconds: float) -> Result:
	if not _driving:
		return Result.NOWHERE
	hold(seconds)
	var screw := _driving
	_driving = null
	if _blocked:
		screws.erase(screw)
		return Result.HIT_PLATE
	if not screw.in_stud:
		screws.erase(screw)
		return Result.MISSED_STUD
	if _check_cable(screw):
		return Result.HIT_CABLE
	match screw.depth():
		Depth.PROUD:
			return Result.PROUD
		Depth.TORN:
			return Result.TORN
	return Result.GOOD


func ready_for_crew() -> bool:
	var studs := {}
	for screw in screws:
		studs[_stud(screw)] = true
	return screws.size() >= BY_HAND and studs.size() >= STUDS_BY_HAND


## The crew drives the rest, to the same depths the player did.
func crew_finishes() -> void:
	var pattern: Array[float] = []
	for screw in screws:
		pattern.append(screw.sunk)
	if pattern.is_empty():
		pattern = [1.0]
	var by_hand := screws.duplicate()
	var count := 0
	for stud in RoomPlan.BAYS + 1:
		for row in CREW_ROWS:
			var at := Vector2(RoomPlan.stud(stud), row)
			if _at_cable(at) and stud in plates:
				continue
			var taken := func(other: Screw) -> bool: return other.at.distance_to(at) < 5.0
			if by_hand.any(taken):
				continue
			var screw := Screw.new()
			screw.at = at
			screw.by_crew = true
			screw.sunk = pattern[count % pattern.size()]
			count += 1
			screws.append(screw)
			_check_cable(screw)


## Screws that will show through paint.
func flaws() -> Array[Vector2]:
	var found: Array[Vector2] = []
	for screw in screws:
		if not screw.holds():
			found.append(screw.at)
	return found


func _check_cable(screw: Screw) -> bool:
	var stud := _stud(screw)
	if screw.sunk < CABLE_DEPTH or not _at_cable(screw.at) or stud in plates:
		return false
	if not stud in cable_hits:
		cable_hits.append(stud)
	return true


func _stud(screw: Screw) -> int:
	return RoomPlan.stud_near(screw.at.x)


func _is_on_stud(at: Vector2) -> bool:
	return absf(at.x - RoomPlan.stud(RoomPlan.stud_near(at.x))) <= RoomPlan.LUMBER / 2.0 + 0.25


func _at_cable(at: Vector2) -> bool:
	return (
		absf(at.y - RoomPlan.CABLE_HEIGHT) <= CABLE_REACH
		and RoomPlan.stud_near(at.x) in RoomPlan.CABLE_STUDS
	)


func _near(at: Vector2) -> Screw:
	for screw in screws:
		if screw.at.distance_to(at) <= SAME_SCREW and screw.depth() == Depth.PROUD:
			return screw
	return null
