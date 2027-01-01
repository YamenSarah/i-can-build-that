class_name BracingLevel
extends RefCounted
## The story of the bracing stage: watch bare studs fold, nail one panel, let the crew copy it,
## and take panels off to see which ones matter. No graphics.

signal changed
signal happened(what: Happening)

enum Phase { BARE, NAIL, COVERED, EXPLORE, ASK, DONE }
enum Happening { NAILED, SPACED, UNDONE, MOVED_ON, WIND, PULLED, TIGHTENED, GOAL, WRONG }

const FIRST := &"front_1"

var phase := Phase.BARE
var site := BracingSite.new()
var nailing := PanelNailing.new(site.spots[FIRST].rect.size)
## Whether the walls have been through the wind as they are now.
var is_tested := false
## The first wind that folded something, or -1.
var folded_in := -1
var goal_spare := false
var goal_needed := false
var last_answer: StringName

var _pulled: Array[StringName] = []


func can_test() -> bool:
	return phase in [Phase.BARE, Phase.COVERED, Phase.EXPLORE] and not is_tested


## Blow from the side, then from the front if everything still stands.
func test() -> void:
	if not can_test():
		return
	is_tested = true
	folded_in = -1
	for wind: BracingSite.Wind in BracingSite.Wind.values():
		if folded_in < 0 and not folding(wind).is_empty():
			folded_in = wind
	happened.emit(Happening.WIND)
	if phase == Phase.COVERED and folded_in < 0:
		phase = Phase.EXPLORE
	elif phase == Phase.EXPLORE and not _pulled.is_empty():
		var met := not (goal_spare if folded_in < 0 else goal_needed)
		goal_spare = goal_spare or folded_in < 0
		goal_needed = goal_needed or folded_in >= 0
		if met:
			happened.emit(Happening.GOAL)
	changed.emit()


func folding(wind: BracingSite.Wind) -> Array[StringName]:
	var found: Array[StringName] = []
	var results := site.blow(wind)
	for wall in results:
		if not results[wall].holds():
			found.append(wall)
	return found


func tap_nail(height: float) -> void:
	if phase != Phase.NAIL or not nailing.tap(height):
		return
	_after(Happening.SPACED if nailing.spacing > 0.0 else Happening.NAILED)


## Put a nail between every two, on every panel.
func tighten() -> void:
	if not can_tighten():
		return
	site.spacing = PanelNailing.closer(site.spacing)
	is_tested = false
	_after(Happening.TIGHTENED)


func can_tighten() -> bool:
	return phase == Phase.COVERED and is_tested and folded_in >= 0


func pull(id: StringName) -> void:
	if phase != Phase.EXPLORE or not id in site.panels or is_folded():
		return
	site.panels.erase(id)
	_pulled.append(id)
	is_tested = false
	_after(Happening.PULLED)


func is_folded() -> bool:
	return is_tested and folded_in >= 0


func can_rewind() -> bool:
	match phase:
		Phase.NAIL:
			return not nailing.placed.is_empty()
		Phase.EXPLORE:
			return not _pulled.is_empty()
	return false


func rewind() -> void:
	if not can_rewind():
		return
	if phase == Phase.NAIL:
		nailing.undo()
	else:
		site.panels.append(_pulled.pop_back())
		is_tested = false
		folded_in = -1
	_after(Happening.UNDONE)


func can_move_on() -> bool:
	match phase:
		Phase.BARE:
			return is_tested
		Phase.NAIL:
			return nailing.spacing > 0.0
		Phase.EXPLORE:
			return goal_spare and goal_needed
	return false


func move_on() -> bool:
	if not can_move_on():
		return false
	match phase:
		Phase.BARE:
			phase = Phase.NAIL
		Phase.NAIL:
			site.spacing = nailing.spacing
			site.panels.assign(site.spots.keys())
			phase = Phase.COVERED
		Phase.EXPLORE:
			# The crew put back whatever is still off.
			while not _pulled.is_empty():
				site.panels.append(_pulled.pop_back())
			last_answer = &""
			phase = Phase.ASK
	is_tested = false
	folded_in = -1
	_after(Happening.MOVED_ON)
	return true


## The inspector asks which wall is stopping wind on the front from folding the office.
func answer(wall: StringName) -> void:
	if phase != Phase.ASK or not wall:
		return
	last_answer = wall
	if wall in BracingSite.walls_against(BracingSite.Wind.FROM_FRONT):
		phase = Phase.DONE
		_after(Happening.GOAL)
	else:
		_after(Happening.WRONG)


func _after(what: Happening) -> void:
	happened.emit(what)
	changed.emit()
