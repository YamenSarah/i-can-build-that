class_name BenchJob
extends RefCounted
## The rules of the first job: a small workbench that shows how the whole game is played.
## Knows nothing about graphics, so tests can play it without a screen.

signal changed
signal happened(what: Happening)

enum Step {
	## Turn the view.
	LOOK,
	## Tap the outlines to build the bench.
	BUILD,
	## Set the toolbox on it.
	LOAD,
	## Turn on weight view.
	WEIGHT,
	## Pull pieces out until something falls.
	PULL,
	## Take the fall back.
	REWIND,
	DONE,
}
enum Happening { LOOKED, PLACED, LOADED, WEIGHT_SHOWN, PULLED, FELL, REWOUND }

const LEFT_LEGS := &"left_legs"
const RIGHT_LEGS := &"right_legs"
const TOP := &"top"
const SHELF := &"shelf"
const PIECES: Array[StringName] = [LEFT_LEGS, RIGHT_LEGS, TOP, SHELF]
const TOOLBOX_POUNDS := 80.0
## How far to turn the view, in radians, before it counts as having looked around.
const ENOUGH_TURN := 0.35

var step := Step.LOOK
var built: Array[StringName] = []
var loaded := false
## The last piece pulled, until it is put back.
var pulled: StringName

var _turned := 0.0
var _history: Array[StringName] = []


## The outlines that can be built now. The top and shelf need legs to sit on.
func spots() -> Array[StringName]:
	var found: Array[StringName] = []
	if step != Step.BUILD:
		return found
	var has_legs := LEFT_LEGS in built and RIGHT_LEGS in built
	for id in PIECES:
		if not id in built and (has_legs or id in [LEFT_LEGS, RIGHT_LEGS]):
			found.append(id)
	return found


## The weight needs the top to sit on, and both pairs of legs to reach the ground.
func has_fallen() -> bool:
	return loaded and not (TOP in built and LEFT_LEGS in built and RIGHT_LEGS in built)


## What a pair of legs carries. The toolbox sits in the middle, so they share it evenly.
func carried_by(id: StringName) -> float:
	if not loaded or has_fallen() or id == SHELF:
		return 0.0
	return TOOLBOX_POUNDS if id == TOP else TOOLBOX_POUNDS / 2.0


func can_pull() -> bool:
	return step == Step.PULL


func can_rewind() -> bool:
	return not _history.is_empty()


func look(radians: float) -> void:
	if step != Step.LOOK:
		return
	_turned += absf(radians)
	if _turned >= ENOUGH_TURN:
		_go(Step.BUILD, Happening.LOOKED)


func place(id: StringName) -> bool:
	if not id in spots():
		return false
	built.append(id)
	_go(Step.LOAD if built.size() == PIECES.size() else Step.BUILD, Happening.PLACED)
	return true


func set_toolbox() -> void:
	if step != Step.LOAD:
		return
	loaded = true
	_go(Step.WEIGHT, Happening.LOADED)


func show_weight() -> void:
	if step == Step.WEIGHT:
		_go(Step.PULL, Happening.WEIGHT_SHOWN)


func pull(id: StringName) -> bool:
	if not can_pull() or not id in built:
		return false
	built.erase(id)
	_history.append(id)
	pulled = id
	if has_fallen():
		_go(Step.REWIND, Happening.FELL)
	else:
		_go(Step.PULL, Happening.PULLED)
	return true


func rewind() -> bool:
	if not can_rewind():
		return false
	built.append(_history.pop_back())
	pulled = &""
	_go(Step.DONE if step == Step.REWIND else Step.PULL, Happening.REWOUND)
	return true


func _go(next: Step, what: Happening) -> void:
	step = next
	happened.emit(what)
	changed.emit()
