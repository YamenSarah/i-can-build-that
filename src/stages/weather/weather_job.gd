class_name WeatherJob
extends RefCounted
## The story of stage 6: flash a window, lay the first shingles, then sit out a storm.
## Knows nothing about graphics, so tests can play the whole stage without a screen.

signal changed
signal happened(what: Happening)

enum Phase { FLASH, SHINGLE, STORM, DONE }
enum Happening { PLACED, PULLED, REWOUND, RAINED, CREW, MOVED_ON }

## Weeks of weather between finishing the roof and looking for stains.
const WEEKS := 6

var phase := Phase.FLASH
var flashing := Flashing.new()
var roof := ShingleRoof.new()
## Whether rain has fallen on the work as it stands now.
var rained := false

var _past: Array[Dictionary] = []


func add_layer(layer: Flashing.Layer) -> bool:
	if phase != Phase.FLASH or flashing.has(layer):
		return false
	_remember()
	flashing.add(layer)
	_after(Happening.PLACED)
	return true


func peel_layer(layer: Flashing.Layer) -> bool:
	if phase != Phase.FLASH or not flashing.has(layer):
		return false
	_remember()
	flashing.peel(layer)
	_after(Happening.PULLED)
	return true


func lay_row(row: int, cut: ShingleRoof.Cut) -> bool:
	if phase != Phase.SHINGLE or row < 0 or row >= ShingleRoof.BY_HAND or row in roof.laid:
		return false
	_remember()
	roof.lay(row, cut)
	_after(Happening.PLACED)
	return true


func lift_row(row: int) -> bool:
	if phase != Phase.SHINGLE or not row in roof.laid:
		return false
	_remember()
	roof.lift(row)
	_after(Happening.PULLED)
	return true


## The next thing for the main button to do, if there is one.
func can_act() -> bool:
	match phase:
		Phase.FLASH:
			return flashing.has(Flashing.Layer.WINDOW) and not rained
		Phase.SHINGLE:
			return roof.is_ready_for_crew()
		Phase.STORM:
			return not rained or leaks_anywhere()
	return false


## Send the rain, hand the roof to the crew, or go back to fix what leaked.
func act() -> bool:
	if not can_act():
		return false
	if phase == Phase.SHINGLE:
		roof.crew_done = true
		rained = false
		phase = Phase.STORM
		_past.clear()
		_after(Happening.CREW)
	elif phase == Phase.STORM and rained:
		roof.crew_done = false
		rained = false
		# The window comes first, because the crew copied it onto the other openings.
		phase = Phase.SHINGLE if flashing.leaks().is_empty() else Phase.FLASH
		_after(Happening.REWOUND)
	else:
		rained = true
		happened.emit(Happening.RAINED)
		changed.emit()
	return true


func can_rewind() -> bool:
	return not _past.is_empty()


func rewind() -> bool:
	if not can_rewind():
		return false
	var before: Dictionary = _past.pop_back()
	flashing.order.assign(before.order)
	roof.laid.assign(before.laid)
	roof.cuts.assign(before.cuts)
	_after(Happening.REWOUND)
	return true


func leaks_anywhere() -> bool:
	return not flashing.leaks().is_empty() or not roof.leaks().is_empty()


## Untested work can be left as it is, and comes back later. A leak the player has seen cannot.
func can_move_on() -> bool:
	match phase:
		Phase.FLASH:
			return flashing.is_complete() and not (rained and not flashing.leaks().is_empty())
		Phase.STORM:
			return not rained or not leaks_anywhere()
	return false


## What later stages need to know: the places where rain gets in.
func facts() -> Dictionary:
	var found: Array[String] = []
	if not flashing.leaks().is_empty():
		# The crew copied the first window, mistakes included.
		found.append_array(["front_window", "side_window", "door"])
	if not roof.leaks().is_empty():
		found.append("roof")
	return {"leaks": found}


func move_on() -> bool:
	if not can_move_on():
		return false
	phase = Phase.SHINGLE if phase == Phase.FLASH else Phase.DONE
	_past.clear()
	_after(Happening.MOVED_ON)
	return true


func _remember() -> void:
	(
		_past
		. append(
			{
				"order": flashing.order.duplicate(),
				"laid": roof.laid.duplicate(),
				"cuts": roof.cuts.duplicate(),
			}
		)
	)


func _after(what: Happening) -> void:
	rained = false
	happened.emit(what)
	changed.emit()
