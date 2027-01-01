class_name ShingleRoof
extends RefCounted
## Rows of shingles on the office roof, and where water finds a way between them.
## The player lays a starter row and two full rows. The crew copies those two up the roof.

enum Cut { WHOLE, SIX_OFF, HALF }


class Leak:
	var row: int
	## Inches from the left edge. For a row tucked the wrong way this is the middle.
	var x: float
	## True when the row was laid before the one below it.
	var tucked: bool

	func _init(at_row: int, at_x: float, is_tucked: bool) -> void:
		row = at_row
		x = at_x
		tucked = is_tucked


const SHINGLE := 36.0
const WIDTH := 96.0
## How much of each row stays in the open, in inches up the slope.
const SHOWING := 5.0
## Joints this close to one in the row below let water through.
const APART := 6.0
## The starter row, then two rows that show.
const BY_HAND := 3
const ROWS := 22
## Width of the first piece in a row, in inches.
const FIRST_PIECE: Dictionary[Cut, float] = {Cut.WHOLE: 36.0, Cut.SIX_OFF: 30.0, Cut.HALF: 18.0}

## Row to the cut that starts it.
var cuts: Dictionary[int, Cut] = {}
## Rows in the order they went down.
var laid: Array[int] = []
var crew_done := false


func lay(row: int, cut: Cut) -> bool:
	if row < 0 or row >= BY_HAND or row in laid:
		return false
	laid.append(row)
	cuts[row] = cut
	return true


## Lift a row, and any row nailed down over it.
func lift(row: int) -> bool:
	if not row in laid:
		return false
	laid.resize(laid.find(row))
	for other: int in cuts.keys():
		if not other in laid:
			cuts.erase(other)
	return true


func is_ready_for_crew() -> bool:
	return laid.size() == BY_HAND


## The row laid by hand that this one is a copy of.
static func pattern_row(row: int) -> int:
	return row if row < BY_HAND else 1 + (row - 1) % 2


func rows() -> int:
	return ROWS if crew_done else BY_HAND


func is_laid(row: int) -> bool:
	return row in laid if row < BY_HAND else crew_done


## Where two shingles in this row meet, in inches from the left edge.
func joints(row: int) -> Array[float]:
	var found: Array[float] = []
	if not is_laid(row):
		return found
	var x: float = FIRST_PIECE[cuts[pattern_row(row)]]
	while x < WIDTH:
		found.append(x)
		x += SHINGLE
	return found


## Whether this row sits on top of the one below it, as it should.
func laps_over(row: int) -> bool:
	var upper := pattern_row(row)
	var lower := pattern_row(row - 1)
	if upper < lower:
		# The crew works upward, so its first row always goes over the last one by hand.
		# From there on it repeats how the two rows went down.
		return row == BY_HAND or laid.find(1) < laid.find(2)
	return laid.find(upper) > laid.find(lower)


## How many of the crew's rows leak because they copied the player.
func copied_leaks() -> int:
	var bad: Dictionary[int, bool] = {}
	for leak in leaks():
		if leak.row >= BY_HAND:
			bad[leak.row] = true
	return bad.size()


func leaks() -> Array[Leak]:
	var found: Array[Leak] = []
	for row in range(1, rows()):
		if not is_laid(row) or not is_laid(row - 1):
			continue
		if not laps_over(row):
			found.append(Leak.new(row, WIDTH / 2.0, true))
			continue
		for x in joints(row):
			for below in joints(row - 1):
				if absf(x - below) < APART:
					found.append(Leak.new(row, x, false))
	return found
