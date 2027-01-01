class_name FloorPlan
extends RefCounted
## The drawing for everything under the walls: gravel, skids, joists and floor sheets. All sizes
## are real, in inches. X runs along the front, Z runs toward the player, and the top of the
## floor is Y = 0. Skids run along the front, joists cross them, and sheets cross the joists.

const LUMBER := 1.5
const SHEET_THICK := 0.75
const JOIST_TALL := 5.5
const SKID := 3.5
const JOIST_TOP := -SHEET_THICK
const SKID_TOP := JOIST_TOP - JOIST_TALL
const GRAVEL_TOP := SKID_TOP - SKID
const GRAVEL_DEEP := 4.0
## Joists sit this far apart, middle to middle.
const SPACING := 16.0
const SHEET_WIDE := 48.0
## Gravel reaches this far past the floor on every side.
const PAD_MARGIN := 12.0
## The walls are half this thick on either side of the lines they stand on.
const WALL_HALF := 1.75
const FOAM_THICK := 4.0

var width: float
var front: float
var back: float


## Depth is from the middle of the front wall to the middle of the back one.
func _init(wide := 96.0, depth := 84.0) -> void:
	width = wide
	front = WALL_HALF
	back = -depth - WALL_HALF


func depth() -> float:
	return front - back


func middle() -> float:
	return (front + back) / 2.0


## The middle of each joist, from left to right. The outside faces line up with the walls.
func joist_xs() -> Array[float]:
	var found: Array[float] = []
	var half := width / 2.0
	for index in joist_count():
		found.append(clampf(-half + index * SPACING, -half + LUMBER / 2.0, half - LUMBER / 2.0))
	return found


func joist_count() -> int:
	return ceili(width / SPACING) + 1


func joist_size() -> Vector3:
	return Vector3(LUMBER, JOIST_TALL, depth() - LUMBER * 2.0)


func joist_at(index: int) -> Vector3:
	return Vector3(joist_xs()[index], JOIST_TOP - JOIST_TALL / 2.0, middle())


func rim_size() -> Vector3:
	return Vector3(width, JOIST_TALL, LUMBER)


## The boards across the ends of the joists: the front one, then the back one.
func rim_at(index: int) -> Vector3:
	var z := front - LUMBER / 2.0 if index == 0 else back + LUMBER / 2.0
	return Vector3(0.0, JOIST_TOP - JOIST_TALL / 2.0, z)


func skid_zs() -> Array[float]:
	return [front - PAD_MARGIN, middle(), back + PAD_MARGIN]


func skid_size() -> Vector3:
	return Vector3(width, SKID, SKID)


func skid_at(index: int) -> Vector3:
	return Vector3(0.0, SKID_TOP - SKID / 2.0, skid_zs()[index])


## The gap between joist number index and the next one, seen from above.
func bay(index: int) -> Rect2:
	var xs := joist_xs()
	var left := xs[index] + LUMBER / 2.0
	return Rect2(left, back + LUMBER, xs[index + 1] - LUMBER / 2.0 - left, joist_size().z)


## Floor sheets seen from above, front one first. The last is cut to fit.
func sheets() -> Array[Rect2]:
	var found: Array[Rect2] = []
	var edge := front
	while edge > back + 0.1:
		var deep := minf(SHEET_WIDE, edge - back)
		found.append(Rect2(-width / 2.0, edge - deep, width, deep))
		edge -= deep
	return found


func pad() -> Rect2:
	return Rect2(-width / 2.0, back, width, depth()).grow(PAD_MARGIN)


## Cubic yards, which is how gravel is sold.
func gravel_yards() -> float:
	return pad().get_area() * GRAVEL_DEEP / pow(36.0, 3.0)


func foam_square_feet() -> float:
	var area := 0.0
	for index in joist_count() - 1:
		area += bay(index).get_area()
	return area / 144.0
