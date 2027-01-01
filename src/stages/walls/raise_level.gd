class_name RaiseLevel
extends RefCounted
## The second half of the walls stage: cut the two pieces the door wall still needs, then tilt
## up the other three walls. No graphics.

signal changed
signal happened(what: Happening)

enum Phase { JACK, HEADER, RAISE, DOORWAY, DONE }
enum Happening { MARKED, CUT, NEW_BOARD, MOVED_ON, CHOSEN, LIFTED, UP, DROPPED, BRACED, DOOR_CUT }

const JACK := OfficeSizes.DOOR_TALL - OfficeSizes.LUMBER
const HEADER := OfficeSizes.DOOR_WIDE + OfficeSizes.LUMBER * 2.0

var phase := Phase.JACK
var cutting := CutJob.new(96.0, JACK)
## Looking at the cut piece in the wall, instead of at the bench.
var is_trying := false
var raising := RaiseJob.new()


func is_at_bench() -> bool:
	return phase in [Phase.JACK, Phase.HEADER] and not is_trying


func move_mark(to: float) -> void:
	if not is_at_bench():
		return
	var before := cutting.mark
	cutting.move_mark(to)
	if before != cutting.mark:
		_after(Happening.MARKED)


## The orange button: cut, or go back to the bench after a cut that missed.
func cut() -> void:
	if not phase in [Phase.JACK, Phase.HEADER]:
		return
	if is_trying:
		if cutting.result == CutJob.Result.FITS:
			return
		cutting.take_new_board()
		is_trying = false
		_after(Happening.NEW_BOARD)
		return
	var before := cutting.board
	cutting.cut()
	if cutting.board < before:
		is_trying = true
		_after(Happening.CUT)


func can_move_on() -> bool:
	return is_trying and cutting.result == CutJob.Result.FITS


func move_on() -> bool:
	if not can_move_on():
		return false
	is_trying = false
	if phase == Phase.JACK:
		phase = Phase.HEADER
		cutting = CutJob.new(60.0, HEADER)
	else:
		phase = Phase.RAISE
	_after(Happening.MOVED_ON)
	return true


func choose(wall: StringName) -> void:
	if phase == Phase.RAISE and wall != raising.current and raising.choose(wall):
		_after(Happening.CHOSEN)


func hold() -> void:
	if phase == Phase.RAISE and raising.hold():
		_after(Happening.LIFTED)


func let_go() -> void:
	if raising.state != RaiseJob.State.LIFTING:
		return
	raising.let_go()
	if raising.state == RaiseJob.State.STANDING:
		if raising.is_done():
			phase = Phase.DOORWAY
		raising.current = &""
		_after(Happening.UP)
	else:
		_after(Happening.DROPPED)


func step(delta: float) -> void:
	if phase != Phase.RAISE:
		return
	var before := raising.state
	raising.step(delta)
	if raising.state == before:
		return
	if raising.state == RaiseJob.State.FALLING:
		_after(Happening.DROPPED)
	else:
		changed.emit()


func can_brace() -> bool:
	return (
		phase == Phase.RAISE
		and raising.current != &""
		and raising.state == RaiseJob.State.FLAT
		and not raising.current in raising.braced
	)


func brace() -> void:
	if can_brace() and raising.add_brace():
		_after(Happening.BRACED)


## The bottom plate ran across the doorway to keep the wall stiff. Now it can go.
func cut_doorway() -> void:
	if phase == Phase.DOORWAY:
		phase = Phase.DONE
		_after(Happening.DOOR_CUT)


func _after(what: Happening) -> void:
	happened.emit(what)
	changed.emit()
