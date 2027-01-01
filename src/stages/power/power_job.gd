class_name PowerJob
extends RefCounted
## The story of stage 7: drill, pull cable, wire an outlet, follow the loop to a light, and try
## a wall screw. Knows nothing about graphics, so tests can play the whole stage.

signal changed
signal happened(what: Happening)

enum Phase { DRILL, CABLE, WIRE, LIGHT, CHECK, DONE }
enum Happening {
	DRILLED,
	PLATED,
	CABLE_IN,
	BREAKER,
	TESTED,
	REFUSED,
	JOINED,
	SWITCHED,
	PULLED,
	GOAL,
	SCREWED,
	REWOUND,
	MOVED_ON,
}

var phase := Phase.DRILL
var run := StudRun.new()
var outlet := OutletWiring.new()
var light := LightLoop.new()
var last_drilled := StudRun.Drilled.NOWHERE
## The electrician joined the cable at the breaker box, and left it switched on.
var breaker_on := true
## Whether the tester has shown that the wires are dead since the breaker last moved.
var checked_dead := false
## The player reached for a wire without knowing it was dead.
var refused := false
## What the tester is showing, if it is out.
var tester_out := false
var goal_broke_loop := false
var goal_spare_part := false
var screws_in := false
var pulling := false

var _past: Array[Dictionary] = []


func drill(stud: int, depth: float) -> StudRun.Drilled:
	if phase != Phase.DRILL or stud < 0 or stud >= StudRun.STUDS or run.is_drilled(stud):
		return StudRun.Drilled.NOWHERE
	if depth < 0.0 or depth > StudRun.DEPTH:
		return StudRun.Drilled.NOWHERE
	_remember()
	last_drilled = run.drill(stud, depth)
	_after(Happening.DRILLED)
	return last_drilled


func can_plate() -> bool:
	return phase in [Phase.DRILL, Phase.CABLE, Phase.CHECK]


func add_plate(stud: int) -> bool:
	if not can_plate() or stud < 0 or stud >= StudRun.STUDS:
		return false
	if not run.is_drilled(stud) or run.plates[stud]:
		return false
	_remember()
	run.add_plate(stud)
	screws_in = false
	_after(Happening.PLATED)
	return true


## Called every frame while the player holds the cable button.
func pull_cable(seconds: float) -> void:
	if phase != Phase.CABLE:
		return
	var was_out := run.spare() > 0.0
	run.pull(seconds)
	if not was_out and run.spare() > 0.0:
		_after(Happening.CABLE_IN)


func hold_cable(on: bool) -> void:
	pulling = on and phase == Phase.CABLE
	changed.emit()


func flip_breaker() -> bool:
	if phase != Phase.WIRE:
		return false
	breaker_on = not breaker_on
	checked_dead = false
	tester_out = false
	refused = false
	_after(Happening.BREAKER)
	return true


func use_tester() -> bool:
	if phase != Phase.WIRE:
		return false
	tester_out = true
	refused = false
	checked_dead = not breaker_on
	_after(Happening.TESTED)
	return true


func join(wire: OutletWiring.Wire, screw: OutletWiring.Screw) -> bool:
	if phase != Phase.WIRE:
		return false
	if not checked_dead:
		refused = true
		_after(Happening.REFUSED)
		return false
	if outlet.joined.get(wire, -1) == screw:
		return false
	_remember()
	outlet.join(wire, screw)
	tester_out = false
	_after(Happening.JOINED)
	return true


func flip_switch() -> bool:
	if phase != Phase.LIGHT:
		return false
	light.switch_on = not light.switch_on
	_after(Happening.SWITCHED)
	return true


func pull_part(part: LightLoop.Part) -> bool:
	if phase != Phase.LIGHT or part in light.missing:
		return false
	_remember()
	var was_lit := light.is_lit()
	light.pull(part)
	var before := [goal_broke_loop, goal_spare_part]
	if was_lit:
		goal_broke_loop = goal_broke_loop or not light.is_lit()
		goal_spare_part = goal_spare_part or light.is_lit()
	_after(Happening.PULLED)
	if before != [goal_broke_loop, goal_spare_part]:
		happened.emit(Happening.GOAL)
	return true


## Drive a screw into every stud, as the wall panels will.
func try_screws() -> bool:
	if phase != Phase.CHECK or screws_in:
		return false
	screws_in = true
	_after(Happening.SCREWED)
	return true


func can_rewind() -> bool:
	return not _past.is_empty()


func rewind() -> bool:
	if not can_rewind():
		return false
	var before: Dictionary = _past.pop_back()
	run.holes.assign(before.holes)
	run.plates.assign(before.plates)
	outlet.joined.assign(before.joined)
	light.missing.assign(before.missing)
	last_drilled = StudRun.Drilled.NOWHERE
	tester_out = false
	screws_in = false
	_after(Happening.REWOUND)
	return true


## Bare cable in reach of a screw does not stop the player. It comes back in the next stage.
func can_move_on() -> bool:
	match phase:
		Phase.DRILL:
			return run.all_drilled() and run.too_far_back().is_empty()
		Phase.CABLE:
			return run.has_enough() and not pulling
		Phase.WIRE:
			return breaker_on and tester_out and outlet.reading() == OutletWiring.Reading.GOOD
		Phase.LIGHT:
			return goal_broke_loop and goal_spare_part
		Phase.CHECK:
			return not screws_in or run.bare_studs().is_empty()
	return false


func move_on() -> bool:
	if not can_move_on():
		return false
	if phase == Phase.CABLE:
		run.trim()
	elif phase == Phase.LIGHT:
		light.missing.clear()
		light.switch_on = true
	phase = (phase + 1) as Phase
	_past.clear()
	_after(Happening.MOVED_ON)
	return true


## What later stages need to know.
func facts() -> Dictionary:
	return {
		"bare_studs": run.bare_studs(),
		"circuit_works": outlet.reading() == OutletWiring.Reading.GOOD,
	}


func _remember() -> void:
	(
		_past
		. append(
			{
				"holes": run.holes.duplicate(),
				"plates": run.plates.duplicate(),
				"joined": outlet.joined.duplicate(),
				"missing": light.missing.duplicate(),
			}
		)
	)


func _after(what: Happening) -> void:
	happened.emit(what)
	changed.emit()
