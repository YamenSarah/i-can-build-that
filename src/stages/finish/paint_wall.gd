class_name PaintWall
extends RefCounted
## The back wall under a roller. The roller runs dry, so paint goes on in strokes, and paint
## shows every bump it covers.

const CELL := 3.0
const COLUMNS := 32
const ROWS := 26
const ROLLER := 9.0
## Inches one dip of paint covers.
const ONE_DIP := 190.0
## This much covered is enough for the crew to touch up the rest.
const ENOUGH := 0.9
## Width of the knife that spreads filler.
const KNIFE := 7.0

## How thick the paint is in each cell, from 0 to 1. Left to right, then bottom to top.
var cells := PackedFloat32Array()
## Screws that stick out or tore the paper, and the edges of patches.
var bumps: Array[Vector2] = []
## Bumps that were painted over and now show.
var showing: Array[Vector2] = []
var paint_left := 1.0


func _init(rough_spots: Array[Vector2] = []) -> void:
	cells.resize(COLUMNS * ROWS)
	bumps = rough_spots.duplicate()


## Every rough spot that closing the walls left behind.
static func rough_spots(screw_bumps: Array, patched_bays: Array) -> Array[Vector2]:
	var found: Array[Vector2] = []
	for bump: Array in screw_bumps:
		found.append(Vector2(bump[0], bump[1]))
	for bay: Variant in patched_bays:
		var hole := RoomPlan.bay(int(bay))
		for step in 5:
			var height := lerpf(hole.position.y + 4.0, hole.end.y - 4.0, step / 4.0)
			found.append(Vector2(hole.position.x, height))
			found.append(Vector2(hole.end.x, height))
	return found


func dip() -> void:
	paint_left = 1.0


## Roll from one point to another. Returns whether any paint went on.
func roll(from: Vector2, to: Vector2) -> bool:
	if paint_left <= 0.0:
		return false
	# The last of a dip goes on thin.
	var thick := clampf(paint_left * 4.0, 0.35, 1.0)
	paint_left = maxf(0.0, paint_left - from.distance_to(to) / ONE_DIP)
	var wet := false
	var around := Rect2(from, Vector2.ZERO).expand(to).grow(ROLLER / 2.0)
	for index in cells.size():
		var middle := cell_middle(index)
		if not around.has_point(middle):
			continue
		if not _is_under(middle, from, to, ROLLER / 2.0):
			continue
		wet = true
		cells[index] = maxf(cells[index], thick)
		if cells[index] < thick + 0.01 and thick < 1.0:
			cells[index] = minf(1.0, cells[index] + 0.1)
	for bump in bumps.duplicate():
		if _is_under(bump, from, to, ROLLER / 2.0):
			bumps.erase(bump)
			showing.append(bump)
	return wet


## Spread filler and sand it smooth. Over fresh paint this takes the paint off as well.
func fill(from: Vector2, to: Vector2) -> bool:
	var rough := _take_under(bumps, from, to)
	var painted_over := _take_under(showing, from, to)
	for bump in painted_over:
		_scrape(bump)
	return not rough.is_empty() or not painted_over.is_empty()


func covered() -> float:
	var total := 0
	for thickness in cells:
		total += int(thickness >= 0.6)
	return float(total) / cells.size()


func is_enough() -> bool:
	return covered() >= ENOUGH


## The crew touches up what is thin. They paint over bumps too.
func touch_up() -> void:
	cells.fill(1.0)
	showing.append_array(bumps)
	bumps.clear()


static func cell_middle(index: int) -> Vector2:
	return Vector2((index % COLUMNS + 0.5) * CELL, (index / COLUMNS + 0.5) * CELL)


## Remove the bumps under the knife from a list, and return them.
func _take_under(list: Array[Vector2], from: Vector2, to: Vector2) -> Array[Vector2]:
	var taken: Array[Vector2] = []
	for bump: Vector2 in list.duplicate():
		if _is_under(bump, from, to, KNIFE):
			list.erase(bump)
			taken.append(bump)
	return taken


func _scrape(around: Vector2) -> void:
	for index in cells.size():
		if cell_middle(index).distance_to(around) < 5.0:
			cells[index] = 0.0


func _is_under(point: Vector2, from: Vector2, to: Vector2, reach: float) -> bool:
	var close := Geometry2D.get_closest_point_to_segment(point, from, to)
	return absf(close.x - point.x) <= reach and absf(close.y - point.y) <= reach
