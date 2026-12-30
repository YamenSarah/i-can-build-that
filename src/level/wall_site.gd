class_name WallSite
extends RefCounted
## One wall being built: its pieces, whether the roof is on, and how it is holding up.
## Knows nothing about graphics or the story, so tests can use it directly.

enum Tool { PULL, STUD, SMALL_BEAM, BIG_BEAM, HUGE_BEAM, HAMMER, NAIL_GUN }
enum Outcome { NOT_TESTED, HOLDS, FAILS, WINDOW_BLOCKED, WINDOW_FELL }

const BEAM_SIZES: Dictionary[Tool, WallPlan.BeamSize] = {
	Tool.SMALL_BEAM: WallPlan.BeamSize.ONE_2X4,
	Tool.BIG_BEAM: WallPlan.BeamSize.TWO_2X6,
	Tool.HUGE_BEAM: WallPlan.BeamSize.TWO_2X10,
}


class Snapshot:
	var parts: Dictionary[StringName, WallPart]
	var roof_on: bool
	var pulled: StringName
	var pulled_pounds: float


var plan: WallPlan
var parts: Dictionary[StringName, WallPart] = {}
var roof_on := false
var outcome := Outcome.NOT_TESTED
var report := LoadReport.new()
## The last part pulled while the roof was on, and what it was carrying.
var pulled: StringName
var pulled_pounds := 0.0

var _history: Array[Snapshot] = []


func _init(wall_plan: WallPlan) -> void:
	plan = wall_plan
	for part in plan.starting_parts():
		parts[part.id] = part


func beam() -> WallPart:
	return parts.get(WallPlan.BEAM)


func is_broken() -> bool:
	return outcome in [Outcome.FAILS, Outcome.WINDOW_FELL]


func window_is_in() -> bool:
	return roof_on and outcome != Outcome.WINDOW_BLOCKED


func can_rewind() -> bool:
	return not _history.is_empty()


## The pieces this tool could add right now, keyed by spot.
## With only_plan, leaves out the spots the plan does not mention.
func spots_for(tool: Tool, only_plan := false) -> Dictionary[StringName, WallPart]:
	var found: Dictionary[StringName, WallPart] = {}
	if is_broken():
		return found
	if tool == Tool.STUD:
		for id in plan.spots:
			var part := plan.vertical(id, beam())
			if only_plan and part.kind in [WallPart.Kind.JACK_STUD, WallPart.Kind.WINDOW_POST]:
				continue
			if part.kind == WallPart.Kind.WINDOW_POST and window_is_in():
				continue
			if not parts.has(id) and _is_clear(part):
				found[id] = part
	elif BEAM_SIZES.has(tool) and BEAM_SIZES[tool] in plan.beams and not beam():
		found[WallPlan.BEAM] = plan.beam_of(BEAM_SIZES[tool])
	return found


func place(part: WallPart) -> void:
	_remember()
	parts[part.id] = part
	if part.id == WallPlan.BEAM:
		_recut_posts()
	pulled = &""
	settle()


func can_pull(id: StringName) -> bool:
	return (
		parts.has(id) and not is_broken() and not id in [WallPlan.TOP_PLATE, WallPlan.BOTTOM_PLATE]
	)


func pull(id: StringName) -> bool:
	if not can_pull(id):
		return false
	_remember()
	pulled = id if roof_on else &""
	pulled_pounds = report.carried_by(id)
	parts.erase(id)
	settle()
	return true


func set_roof() -> bool:
	if roof_on:
		return false
	_remember()
	roof_on = true
	pulled = &""
	settle()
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
	settle()
	return true


## Frame this wall the way another one is framed, including whatever is missing from it.
func copy_from(other: WallSite) -> void:
	if other.beam():
		for size in plan.beams:
			var copied := plan.beam_of(size)
			if is_equal_approx(copied.rect.size.y, other.beam().rect.size.y):
				parts[WallPlan.BEAM] = copied
	for id in plan.spots:
		if other.parts.has(id):
			parts[id] = plan.vertical(id, beam())
	settle()


## Studs that belong in this wall but are not there.
func missing_studs() -> Array[StringName]:
	var found: Array[StringName] = []
	for id in plan.spots:
		if plan.spots[id][0] in [WallPart.Kind.STUD, WallPart.Kind.KING_STUD]:
			if not parts.has(id):
				found.append(id)
	return found


## Work out what the wall does now.
func settle() -> void:
	report = LoadReport.new()
	outcome = Outcome.NOT_TESTED
	if not roof_on:
		return
	var clear := _opening_is_clear()
	var loads := plan.roof_loads()
	if clear:
		loads.append_array(plan.window_loads())
	var wood: Array[WallPart] = []
	wood.assign(parts.values())
	report = LoadSolver.solve(wood, loads)
	# A beam with nothing under it comes down even when no weight rests on it.
	if not report.holds() or WallPlan.BEAM in report.falling:
		outcome = Outcome.FAILS
	elif not clear:
		outcome = Outcome.WINDOW_BLOCKED
	elif plan.has_sill and not parts.has(WallPlan.SILL):
		outcome = Outcome.WINDOW_FELL
	else:
		outcome = Outcome.HOLDS


func _remember() -> void:
	var snapshot := Snapshot.new()
	snapshot.parts = parts.duplicate()
	snapshot.roof_on = roof_on
	snapshot.pulled = pulled
	snapshot.pulled_pounds = pulled_pounds
	_history.append(snapshot)


func _is_clear(part: WallPart) -> bool:
	return _nothing_in(part.rect)


func _opening_is_clear() -> bool:
	return _nothing_in(plan.opening)


func _nothing_in(space: Rect2) -> bool:
	var room := space.grow(-0.1)
	for part: WallPart in parts.values():
		if part.rect.intersects(room):
			return false
	return true


## A new beam changes how long the posts under it need to be.
func _recut_posts() -> void:
	for id: StringName in parts.keys():
		if parts[id].kind in [WallPart.Kind.JACK_STUD, WallPart.Kind.WINDOW_POST]:
			parts[id] = plan.vertical(id, beam())
