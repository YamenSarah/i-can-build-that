class_name CutJob
extends RefCounted
## Measure a board, mark it and cut it. A board cut long can be trimmed. A short one is scrap.

enum Result { UNCUT, LONG, FITS, SHORT }

## Marks land on the half inch, which a finger can manage.
const STEP := 0.5

var board: float
var needed: float
var mark: float
var result := Result.UNCUT
## How many boards went to the scrap pile.
var scrap := 0

var _full: float


func _init(board_length: float, needed_length: float) -> void:
	_full = board_length
	board = board_length
	needed = needed_length
	mark = board_length


func move_mark(to: float) -> void:
	if can_cut_again():
		mark = clampf(snappedf(to, STEP), STEP, board)


func can_cut_again() -> bool:
	return result in [Result.UNCUT, Result.LONG]


func cut() -> Result:
	if not can_cut_again() or mark >= board:
		return result
	board = mark
	if is_equal_approx(board, needed):
		result = Result.FITS
	else:
		result = Result.LONG if board > needed else Result.SHORT
	return result


## How far the cut board misses by. Positive is too long.
func error() -> float:
	return board - needed


func take_new_board() -> void:
	if result != Result.SHORT:
		return
	scrap += 1
	board = _full
	mark = _full
	result = Result.UNCUT
