class_name GlueRun
extends RefCounted
## Glue along the tops of the joists, kept in short lengths so that gaps in it can be seen.

const PIECES := 11
## How far from the middle of a joist a stroke still lands on it.
const REACH := 3.5

var sheet: Rect2
## The x of each joist, by its number in the plan.
var joists: Dictionary[int, float] = {}
var _done: Dictionary[Vector2i, bool] = {}


func _init(under: Rect2) -> void:
	sheet = under


## Run the nozzle from one point to the next. Returns how many new pieces it laid.
func run(from: Vector2, to: Vector2) -> int:
	var laid := 0
	var steps := maxi(1, ceili(from.distance_to(to) / 1.5))
	for step in steps + 1:
		var at := from.lerp(to, float(step) / steps)
		var piece := _piece_at(at)
		if piece.x >= 0 and not _done.has(piece):
			_done[piece] = true
			laid += 1
	return laid


func has_piece(joist: int, piece: int) -> bool:
	return _done.has(Vector2i(joist, piece))


## How much of this joist has glue on it, from 0 to 1.
func cover(joist: int) -> float:
	var count := 0
	for piece in PIECES:
		count += int(has_piece(joist, piece))
	return float(count) / PIECES


func is_empty() -> bool:
	return _done.is_empty()


func clear() -> void:
	_done.clear()


func copy_done() -> Dictionary[Vector2i, bool]:
	return _done.duplicate()


func set_done(done: Dictionary[Vector2i, bool]) -> void:
	_done = done.duplicate()


## The middle of a piece, seen from above. Piece 0 is at the front.
func middle_of(joist: int, piece: int) -> Vector2:
	return Vector2(joists[joist], sheet.end.y - (piece + 0.5) * sheet.size.y / PIECES)


func _piece_at(at: Vector2) -> Vector2i:
	if at.y < sheet.position.y or at.y > sheet.end.y:
		return Vector2i(-1, 0)
	for joist in joists:
		if absf(joists[joist] - at.x) <= REACH:
			var piece := int((sheet.end.y - at.y) / sheet.size.y * PIECES)
			return Vector2i(joist, clampi(piece, 0, PIECES - 1))
	return Vector2i(-1, 0)
