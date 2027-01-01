# gdlint: disable=max-public-methods
class_name FloorLevel
extends RefCounted
## The rules of stage 2: nail the first joist, set the rest, fill the gaps with foam, glue and
## screw the floor down, then have someone walk on it. Knows nothing about graphics.

signal changed
signal happened(what: Happening)

enum Step {
	## Set one joist.
	FIRST,
	## Nail its end.
	NAIL,
	## The other joists, and the foam between them.
	FILL,
	## Run glue along the joists.
	GLUE,
	## Screw the first sheet down.
	SCREW,
	## Someone is walking on it, or a winter is passing.
	TESTING,
	FAILED,
	PASSED,
}
enum Happening {
	PLACED,
	PULLED,
	REWOUND,
	MOVED_ON,
	NAIL_TAPPED,
	GLUED,
	SCREW_STARTED,
	SCREWED,
	SHEETS_DOWN,
	TESTED
}
## What the test found, in the order the player has to put it right.
enum Fault { NONE, LOOSE, BOUNCES, COLD, CREAKS }

const JOIST_NAILS := 3
## A bay wider than this bounces.
const WIDEST := 17.0
const GLUE_ENOUGH := 0.75
## A screw at least this often along each joist. A little more than the 12 inches taught.
const SCREW_GAP := 15.0

var plan: FloorPlan
var step := Step.FIRST
var fault := Fault.NONE
var joists: Array[bool] = []
var foam: Array[bool] = []
var first_joist := -1
var nails: NailJob
var last_hit := NailJob.Hit.STARTED
var glue: GlueRun
var screws: ScrewJob
var last_screw := ScrewJob.Result.NOWHERE
## Whether the player has taken a joist out of the finished floor, to see what it did.
var has_pulled_one := false
## How far the floor dips under the walker in each bay, compared with a good floor.
var dips: Array[float] = []

var _order: Array[Array] = []
var _was_finished := false


func _init(floor_plan := FloorPlan.new()) -> void:
	plan = floor_plan
	joists.resize(plan.joist_count())
	joists.fill(false)
	foam.resize(plan.joist_count() - 1)
	foam.fill(false)
	glue = GlueRun.new(plan.sheets()[0])


func tools() -> Array[StringName]:
	match step:
		Step.FIRST:
			return [&"joist"]
		Step.NAIL:
			return [&"hammer"]
		Step.FILL:
			return [&"joist", &"foam", &"pull"]
		Step.GLUE:
			return [&"caulk_gun"]
		Step.SCREW:
			return [&"drill"]
		Step.PASSED:
			return [&"joist", &"pull"]
	return []


## The numbers of the joists or bays this tool can be used on now.
func spots_for(tool: StringName) -> Array[int]:
	var found: Array[int] = []
	if not tool in tools():
		return found
	match tool:
		&"joist":
			for index in joists.size():
				if not joists[index]:
					found.append(index)
		&"foam":
			for index in foam.size():
				if not foam[index] and joists[index] and joists[index + 1]:
					found.append(index)
	return found


func place_joist(index: int) -> bool:
	if not index in spots_for(&"joist"):
		return false
	joists[index] = true
	_order.append([&"joist", index])
	if step == Step.FIRST:
		first_joist = index
		nails = NailJob.at_points(
			[plan.joist_xs()[index] + plan.width / 2.0], plan.JOIST_TALL / 2.0
		)
		nails.enough = JOIST_NAILS
		last_hit = NailJob.Hit.STARTED
		step = Step.NAIL
	_tell(Happening.PLACED)
	return true


func place_foam(index: int) -> bool:
	if not index in spots_for(&"foam"):
		return false
	foam[index] = true
	_order.append([&"foam", index])
	_tell(Happening.PLACED)
	return true


func can_pull(index: int) -> bool:
	return &"pull" in tools() and index >= 0 and joists[index]


func pull_joist(index: int) -> bool:
	if not can_pull(index):
		return false
	joists[index] = false
	_order.append([&"pulled", index, _foam_beside(index)])
	# Foam has nothing to sit between once its joist is gone.
	if step == Step.FILL:
		for bay in _bays_beside(index):
			foam[bay] = false
	else:
		has_pulled_one = true
	_tell(Happening.PULLED)
	return true


func pull_foam(index: int) -> bool:
	if step != Step.FILL or index < 0 or not foam[index]:
		return false
	foam[index] = false
	_order.append([&"pulled_foam", index])
	_tell(Happening.PULLED)
	return true


## Tap the front board. X runs along it from its left end and Y is down from its middle.
func tap_nail(x: float, y: float, seconds: float) -> NailJob.Hit:
	if step != Step.NAIL:
		return NailJob.Hit.NOWHERE
	last_hit = nails.tap(x, y, seconds)
	_tell(Happening.NAIL_TAPPED)
	return last_hit


func run_glue(from: Vector2, to: Vector2) -> void:
	if step == Step.GLUE and glue.run(from, to) > 0:
		_tell(Happening.GLUED)


func start_screw(at: Vector2) -> bool:
	if step != Step.SCREW or not screws.start(at):
		return false
	_tell(Happening.SCREW_STARTED)
	return true


func hold_screw(seconds: float) -> void:
	if step == Step.SCREW:
		screws.hold(seconds)


func let_go_of_screw() -> void:
	if step != Step.SCREW or not screws.driving:
		return
	last_screw = screws.let_go()
	_tell(Happening.SCREWED)


func can_move_on() -> bool:
	match step:
		Step.NAIL:
			return not nails.nails.is_empty() and not nails.open_nail()
		Step.FILL:
			# The sheets need something under both ends.
			return joists[0] and joists[-1]
		Step.GLUE:
			return true
		Step.PASSED:
			return not joists.has(false)
	return false


## Go on to the next step. Nothing here checks the work, because the test will.
func move_on() -> bool:
	if not can_move_on() or step == Step.PASSED:
		return false
	_order.clear()
	match step:
		Step.NAIL:
			step = Step.FILL
		Step.FILL:
			step = Step.GLUE
			glue.joists.clear()
			for index in joists.size():
				if joists[index]:
					glue.joists[index] = plan.joist_xs()[index]
		Step.GLUE:
			step = Step.SCREW
			last_screw = ScrewJob.Result.NOWHERE
			# Someone who came back to fix something else keeps their screws.
			if not screws or screws.joists != _standing():
				screws = ScrewJob.new(plan.sheets()[0], _standing())
	_tell(Happening.MOVED_ON)
	return true


func can_test() -> bool:
	if step == Step.SCREW:
		return screws.best_joist() >= 0 and not screws.driving
	return step == Step.PASSED and _order.size() > 0


## The crew screws down everything else the way the player did, and someone walks across.
func test() -> bool:
	if not can_test():
		return false
	_was_finished = step == Step.PASSED
	_order.clear()
	fault = Fault.NONE
	if nails.good_nails(0) < JOIST_NAILS:
		fault = Fault.LOOSE
	elif _widest_bay() > WIDEST:
		fault = Fault.BOUNCES
	elif foam.has(false):
		fault = Fault.COLD
	elif is_glue_thin() or is_screw_gap_wide():
		fault = Fault.CREAKS
	_work_out_dips()
	step = Step.TESTING
	if not _was_finished:
		happened.emit(Happening.SHEETS_DOWN)
	_tell(Happening.TESTED)
	return true


func show_result() -> void:
	if step == Step.TESTING:
		step = Step.PASSED if fault == Fault.NONE else Step.FAILED
		changed.emit()


func is_glue_thin() -> bool:
	return thinnest_glue() < GLUE_ENOUGH


func thinnest_glue() -> float:
	var least := 1.0
	for joist in glue.joists:
		least = minf(least, glue.cover(joist))
	return least


func screw_gap() -> float:
	return ScrewJob.widest_gap(screw_pattern(), plan.sheets()[0].size.y)


func is_screw_gap_wide() -> bool:
	return screw_gap() > SCREW_GAP


## Where the crew puts screws along every joist, in inches from the front of a sheet.
func screw_pattern() -> Array[float]:
	return screws.pattern(screws.best_joist()) if screws else [] as Array[float]


func can_rewind() -> bool:
	match step:
		Step.NAIL:
			return true
		Step.FILL, Step.PASSED:
			return not _order.is_empty()
		Step.GLUE:
			return not glue.is_empty()
		Step.SCREW:
			return not screws.driving
		Step.FAILED:
			return true
	return false


## Take back the last thing. After a failed test, go back to the step that needs fixing.
func rewind() -> bool:
	if not can_rewind():
		return false
	match step:
		Step.NAIL:
			last_hit = NailJob.Hit.STARTED
			if not nails.undo():
				joists[first_joist] = false
				_order.clear()
				step = Step.FIRST
		Step.FILL, Step.PASSED:
			_undo(_order.pop_back())
		Step.GLUE:
			glue.clear()
		Step.SCREW:
			last_screw = ScrewJob.Result.NOWHERE
			if not screws.undo():
				step = Step.GLUE
		Step.FAILED:
			_go_back_to_fix()
	_tell(Happening.REWOUND)
	return true


func facts() -> Dictionary:
	return {
		"joist_spacing": _widest_bay(),
		"foam_bays": foam.count(true),
		"glued": not is_glue_thin(),
		"screw_gap": snappedf(screw_gap(), 0.1),
	}


func _go_back_to_fix() -> void:
	if _was_finished:
		# The floor was fine until the player took it apart.
		joists.fill(true)
		step = Step.PASSED
	else:
		match fault:
			Fault.LOOSE:
				step = Step.NAIL
				last_hit = NailJob.Hit.STARTED
			Fault.BOUNCES, Fault.COLD:
				step = Step.FILL
			Fault.CREAKS:
				step = Step.GLUE if is_glue_thin() else Step.SCREW
				last_screw = ScrewJob.Result.NOWHERE
	fault = Fault.NONE
	dips.clear()


func _undo(entry: Array) -> void:
	match entry[0]:
		&"joist":
			joists[entry[1]] = false
		&"foam":
			foam[entry[1]] = false
		&"pulled":
			joists[entry[1]] = true
			for bay: int in entry[2]:
				foam[bay] = true
		&"pulled_foam":
			foam[entry[1]] = true


func _bays_beside(joist: int) -> Array[int]:
	var found: Array[int] = []
	for bay: int in [joist - 1, joist]:
		if bay >= 0 and bay < foam.size():
			found.append(bay)
	return found


func _foam_beside(joist: int) -> Array[int]:
	return _bays_beside(joist).filter(func(bay: int) -> bool: return foam[bay])


func _standing() -> Array[float]:
	var found: Array[float] = []
	var xs := plan.joist_xs()
	for index in joists.size():
		if joists[index]:
			found.append(xs[index])
	return found


## The widest distance between two joists that stand side by side, middle to middle. A sheet
## that hangs past the last joist bends like one across twice that distance.
func _widest_bay() -> float:
	var standing := _standing()
	if standing.is_empty():
		return plan.width
	var xs := plan.joist_xs()
	var widest := maxf(standing[0] - xs[0], xs[-1] - standing[-1]) * 2.0
	for index in standing.size() - 1:
		widest = maxf(widest, standing[index + 1] - standing[index])
	return widest


## A sheet bends with the cube of the distance it has to cross, so a double gap bends eight
## times as far.
func _work_out_dips() -> void:
	dips.clear()
	var standing := _standing()
	for bay in foam.size():
		var middle := (plan.joist_xs()[bay] + plan.joist_xs()[bay + 1]) / 2.0
		var gap := 0.0
		for index in standing.size() - 1:
			if standing[index] < middle and standing[index + 1] > middle:
				gap = standing[index + 1] - standing[index]
		if gap == 0.0:
			gap = plan.SPACING * 2.0
		dips.append(pow(gap / plan.SPACING, 3.0))


func _tell(what: Happening) -> void:
	happened.emit(what)
	changed.emit()
