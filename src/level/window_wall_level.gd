class_name WindowWallLevel
extends RefCounted
## The rules of the window wall level: what the player may do, and what happens next.
## Knows nothing about graphics, so tests can play the whole level without a screen.

signal changed

enum Phase { FRAME, FIX, EXPLORE, DONE }
enum Tool { PULL, STUD, SMALL_BEAM, BIG_BEAM }
enum Outcome { NOT_TESTED, HOLDS, FAILS, WINDOW_BLOCKED, WINDOW_FELL }


class Snapshot:
	var parts: Dictionary[StringName, WallPart]
	var roof_on: bool
	var pulled: StringName
	var pulled_pounds: float


var phase := Phase.FRAME
var parts: Dictionary[StringName, WallPart] = {}
var roof_on := false
var outcome := Outcome.NOT_TESTED
var report := LoadReport.new()
## The last part pulled while the roof was on, and what it was carrying.
var pulled: StringName
var pulled_pounds := 0.0
var goal_pulled_header := false
var goal_pulled_spare := false

var _history: Array[Snapshot] = []


func _init() -> void:
	for part in WindowWallPlan.starting_parts():
		parts[part.id] = part


func beam() -> WallPart:
	return parts.get(WindowWallPlan.BEAM)


func is_broken() -> bool:
	return outcome in [Outcome.FAILS, Outcome.WINDOW_FELL]


func window_is_in() -> bool:
	return roof_on and outcome != Outcome.WINDOW_BLOCKED


func can_rewind() -> bool:
	return not _history.is_empty()


func tools() -> Array[Tool]:
	if phase == Phase.FRAME:
		return [Tool.PULL, Tool.STUD]
	return [Tool.PULL, Tool.STUD, Tool.SMALL_BEAM, Tool.BIG_BEAM]


## The pieces this tool could add right now, keyed by spot.
func spots_for(tool: Tool) -> Dictionary[StringName, WallPart]:
	var spots: Dictionary[StringName, WallPart] = {}
	if is_broken() or not tool in tools():
		return spots
	match tool:
		Tool.STUD:
			for id in WindowWallPlan.vertical_spots():
				var part := WindowWallPlan.vertical(id, beam())
				var needs_plan := part.kind in [WallPart.Kind.JACK_STUD, WallPart.Kind.WINDOW_POST]
				if phase == Phase.FRAME and needs_plan:
					continue
				if part.kind == WallPart.Kind.WINDOW_POST and window_is_in():
					continue
				if not parts.has(id) and _is_clear(part):
					spots[id] = part
		Tool.SMALL_BEAM, Tool.BIG_BEAM:
			if not beam():
				spots[WindowWallPlan.BEAM] = WindowWallPlan.beam_of(
					WindowWallPlan.BeamSize.ONE_2X4 if tool == Tool.SMALL_BEAM
					else WindowWallPlan.BeamSize.TWO_2X6
				)
	return spots


func place(tool: Tool, spot: StringName) -> bool:
	var spots := spots_for(tool)
	if not spots.has(spot):
		return false
	_remember()
	parts[spot] = spots[spot]
	if spot == WindowWallPlan.BEAM:
		_recut_posts()
	pulled = &""
	_settle()
	return true


func can_pull(id: StringName) -> bool:
	return (
		parts.has(id) and not is_broken()
		and not id in [WindowWallPlan.TOP_PLATE, WindowWallPlan.BOTTOM_PLATE]
	)


func pull(id: StringName) -> bool:
	if not can_pull(id):
		return false
	_remember()
	pulled = id if roof_on else &""
	pulled_pounds = report.carried_by(id)
	parts.erase(id)
	_settle()
	_check_goals(id)
	changed.emit()
	return true


func set_roof() -> bool:
	if roof_on:
		return false
	_remember()
	roof_on = true
	pulled = &""
	_settle()
	return true


## Undo the last step. Always free.
func rewind() -> bool:
	if _history.is_empty():
		return false
	var last: Snapshot = _history.pop_back()
	parts = last.parts
	roof_on = last.roof_on
	pulled = last.pulled
	pulled_pounds = last.pulled_pounds
	_settle()
	return true


func _remember() -> void:
	var snapshot := Snapshot.new()
	snapshot.parts = parts.duplicate()
	snapshot.roof_on = roof_on
	snapshot.pulled = pulled
	snapshot.pulled_pounds = pulled_pounds
	_history.append(snapshot)


func _is_clear(part: WallPart) -> bool:
	var room := part.rect.grow(-0.1)
	return not parts.values().any(
		func(other: WallPart) -> bool: return other.rect.intersects(room)
	)


## A new beam changes how long the posts under it need to be.
func _recut_posts() -> void:
	for id: StringName in parts.keys():
		if parts[id].kind in [WallPart.Kind.JACK_STUD, WallPart.Kind.WINDOW_POST]:
			parts[id] = WindowWallPlan.vertical(id, beam())


func _opening_is_clear() -> bool:
	var room := WindowWallPlan.OPENING.grow(-0.1)
	return not parts.values().any(
		func(part: WallPart) -> bool: return part.rect.intersects(room)
	)


## Work out what the wall does now.
func _settle() -> void:
	report = LoadReport.new()
	outcome = Outcome.NOT_TESTED
	if roof_on:
		var clear := _opening_is_clear()
		var loads := WindowWallPlan.roof_loads()
		if clear:
			loads.append_array(WindowWallPlan.window_loads())
		var wood: Array[WallPart] = []
		wood.assign(parts.values())
		report = LoadSolver.solve(wood, loads)
		if not report.holds():
			outcome = Outcome.FAILS
		elif not clear:
			outcome = Outcome.WINDOW_BLOCKED
		elif not parts.has(WindowWallPlan.SILL):
			outcome = Outcome.WINDOW_FELL
		else:
			outcome = Outcome.HOLDS
	if phase == Phase.FRAME and is_broken():
		phase = Phase.FIX
	elif phase == Phase.FIX and outcome == Outcome.HOLDS:
		phase = Phase.EXPLORE
	changed.emit()


func _check_goals(id: StringName) -> void:
	if phase != Phase.EXPLORE or not roof_on:
		return
	if id == WindowWallPlan.BEAM and outcome == Outcome.FAILS:
		goal_pulled_header = true
	elif outcome == Outcome.HOLDS:
		goal_pulled_spare = true
	if goal_pulled_header and goal_pulled_spare:
		phase = Phase.DONE
