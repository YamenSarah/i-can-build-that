class_name WindowWallLevel
extends RefCounted
## The story of the window wall: which wall the player is on and what they may do there.
## Knows nothing about graphics, so tests can play the whole level without a screen.

signal changed
signal happened(what: Happening)

enum Phase {
	## Follow the plan on the front wall.
	FRAME,
	## Work out how to hold up the window.
	FIX,
	## Pull the front wall apart.
	EXPLORE,
	## Nail the front wall together and test it in the wind.
	NAIL,
	## Find out that the side window needs no header.
	SIDE,
	## The crew copies the front wall onto the neighbors' offices.
	CREW,
	## Trace the weight for the inspector.
	INSPECT,
	DONE,
}
enum Happening {
	PLACED,
	PULLED,
	ROOF_SET,
	REWOUND,
	GOAL,
	MOVED_ON,
	TRACED,
	TRACED_WRONG,
	NAIL_TAPPED,
	NEXT_STUD,
	LAID_DOWN,
	GUST,
}
## Where the front wall is in the nailing part: standing with no nails, lying on the ground
## to be nailed, or standing again after a gust.
enum NailStep { LOOSE, LYING, TESTED }

const Q_COUNT := 2

var phase := Phase.FRAME
var front := WallSite.new(WallPlan.front())
var side: WallSite
var door: WallSite
var goal_pulled_header := false
var goal_pulled_spare := false
var goal_pulled_side_header := false
var nails: NailJob
var nail_step := NailStep.LOOSE
var last_hit := NailJob.Hit.STARTED
var trace: WeightTrace
var last_answer := WeightTrace.Answer.RIGHT
var last_tapped: StringName
var questions_answered := 0


## The wall the player is working on.
func site() -> WallSite:
	if phase == Phase.SIDE:
		return side
	if phase == Phase.CREW:
		return door
	return front


func tools() -> Array[WallSite.Tool]:
	var found: Array[WallSite.Tool] = [WallSite.Tool.PULL, WallSite.Tool.STUD]
	if phase == Phase.FRAME:
		return found
	if is_tracing() or phase == Phase.DONE:
		return []
	if phase == Phase.NAIL:
		found = []
		if is_nailing():
			found.append(WallSite.Tool.HAMMER)
			if nails.has_gun:
				found.append(WallSite.Tool.NAIL_GUN)
		return found
	for tool in WallSite.BEAM_SIZES:
		if WallSite.BEAM_SIZES[tool] in site().plan.beams:
			found.append(tool)
	return found


func is_nailing() -> bool:
	return phase == Phase.NAIL and nail_step == NailStep.LYING


func is_tracing() -> bool:
	return phase == Phase.INSPECT


func spots_for(tool: WallSite.Tool) -> Dictionary[StringName, WallPart]:
	if not tool in tools():
		return {}
	return site().spots_for(tool, phase == Phase.FRAME)


func place(tool: WallSite.Tool, spot: StringName) -> bool:
	var spots := spots_for(tool)
	if not spots.has(spot):
		return false
	site().place(spots[spot])
	_after(Happening.PLACED)
	return true


func pull(id: StringName) -> bool:
	if not WallSite.Tool.PULL in tools() or not site().pull(id):
		return false
	var met_goal := _check_goals(id)
	_after(Happening.PULLED)
	if met_goal:
		happened.emit(Happening.GOAL)
	return true


## Tap the top plate while the wall lies on the ground. X runs along the wall and Z across
## the plate, in inches from the wall's left end and the plate's middle.
func tap_nail(x: float, z: float, seconds: float, with_gun := false) -> NailJob.Hit:
	if not is_nailing():
		return NailJob.Hit.NOWHERE
	last_hit = nails.tap(x, z, seconds, with_gun)
	_after(Happening.NAIL_TAPPED)
	return last_hit


## Lay the wall down to nail it, or stand it up in the wind.
func nail_or_test() -> void:
	if phase != Phase.NAIL:
		return
	if nail_step == NailStep.TESTED:
		nail_step = NailStep.LYING
		last_hit = NailJob.Hit.STARTED
		nails.go_to_first_loose()
		_after(Happening.LAID_DOWN)
		return
	nails.drop_open_nail()
	nail_step = NailStep.TESTED
	_after(Happening.GUST)


## The orange button sets the roof, or tests the nails in the wind.
func can_use_roof_button() -> bool:
	if phase != Phase.NAIL:
		return not site().roof_on
	if is_nailing():
		return nails.is_last()
	return not can_move_on()


## Skip the framing, for someone who has already done it.
func skip_to_nailing() -> void:
	if phase >= Phase.NAIL:
		return
	front = WallSite.new(WallPlan.front())
	front.parts[WallPlan.BEAM] = front.plan.beam_of(WallPlan.BeamSize.TWO_2X6)
	for id in front.plan.plan_studs + ([&"jack_left", &"jack_right"] as Array[StringName]):
		front.parts[id] = front.plan.vertical(id, front.beam())
	front.roof_on = true
	front.settle()
	goal_pulled_header = true
	goal_pulled_spare = true
	phase = Phase.EXPLORE
	move_on()


func set_roof() -> bool:
	if tools().is_empty() or not site().set_roof():
		return false
	_after(Happening.ROOF_SET)
	return true


func can_rewind() -> bool:
	if is_nailing():
		return not nails.nails.is_empty()
	return not tools().is_empty() and site().can_rewind()


func rewind() -> bool:
	if not can_rewind():
		return false
	if is_nailing():
		nails.undo()
		last_hit = NailJob.Hit.STARTED
	else:
		site().rewind()
	_after(Happening.REWOUND)
	return true


## Whether this part of the level is finished, so the player can go on when they like.
func can_move_on() -> bool:
	if site().outcome != WallSite.Outcome.HOLDS:
		return false
	match phase:
		Phase.EXPLORE:
			return goal_pulled_header and goal_pulled_spare
		Phase.NAIL:
			if is_nailing():
				return not nails.is_last()
			return nail_step == NailStep.TESTED and nails.loose().is_empty()
		Phase.SIDE:
			return goal_pulled_side_header
		Phase.CREW:
			return true
		Phase.INSPECT:
			return trace.is_finished()
	return false


func move_on() -> bool:
	if not can_move_on():
		return false
	if is_nailing():
		nails.next_joint()
		last_hit = NailJob.Hit.STARTED
		_after(Happening.NEXT_STUD)
		return true
	match phase:
		Phase.EXPLORE:
			nails = NailJob.new(front)
			nail_step = NailStep.LOOSE
			phase = Phase.NAIL
		Phase.NAIL:
			side = WallSite.new(WallPlan.side())
			side.parts[WallPlan.BEAM] = side.plan.beam_of(WallPlan.BeamSize.TWO_2X6)
			for id: StringName in [&"jack_left", &"jack_right"]:
				side.parts[id] = side.plan.vertical(id, side.beam())
			side.roof_on = true
			side.settle()
			phase = Phase.SIDE
		Phase.SIDE:
			door = WallSite.new(WallPlan.door())
			door.copy_from(front)
			phase = Phase.CREW
		Phase.CREW:
			phase = Phase.INSPECT
			trace = WeightTrace.new(front.report, &"jack_left")
			last_tapped = &""
		Phase.INSPECT:
			questions_answered += 1
			last_tapped = &""
			if questions_answered < Q_COUNT:
				trace = WeightTrace.new(front.report, _busiest_cripple())
			else:
				phase = Phase.DONE
	_after(Happening.MOVED_ON)
	return true


## Answer the inspector by tapping the next piece the weight goes through.
func trace_through(id: StringName) -> void:
	if not is_tracing() or trace.is_finished() or not front.parts.has(id):
		return
	last_tapped = id
	last_answer = trace.tap(id)
	var right := last_answer in [WeightTrace.Answer.RIGHT, WeightTrace.Answer.FINISHED]
	_after(Happening.TRACED if right else Happening.TRACED_WRONG)
	if last_answer == WeightTrace.Answer.FINISHED:
		happened.emit(Happening.GOAL)


func _after(what: Happening) -> void:
	if phase == Phase.FRAME and front.is_broken():
		phase = Phase.FIX
	elif phase == Phase.FIX and front.outcome == WallSite.Outcome.HOLDS:
		phase = Phase.EXPLORE
	happened.emit(what)
	changed.emit()


func _check_goals(id: StringName) -> bool:
	var before := [goal_pulled_header, goal_pulled_spare, goal_pulled_side_header]
	var holds := site().outcome == WallSite.Outcome.HOLDS
	if site().roof_on and phase == Phase.EXPLORE:
		if id == WallPlan.BEAM and site().outcome == WallSite.Outcome.FAILS:
			goal_pulled_header = true
		elif holds:
			goal_pulled_spare = true
	elif phase == Phase.SIDE and id == WallPlan.BEAM and holds:
		goal_pulled_side_header = true
	return before != [goal_pulled_header, goal_pulled_spare, goal_pulled_side_header]


## The short stud under the window that carries the most.
func _busiest_cripple() -> StringName:
	var best: StringName
	for part: WallPart in front.parts.values():
		if part.kind == WallPart.Kind.CRIPPLE:
			if not best or front.report.carried_by(part.id) > front.report.carried_by(best):
				best = part.id
	return best
