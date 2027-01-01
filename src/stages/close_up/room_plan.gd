class_name RoomPlan
extends RefCounted
## Sizes of the office's inside, in inches, and where everything on its back wall is.
## On a wall, x runs to the right as seen from inside the room and y runs up from the floor.

const WIDTH := 96.0
## From the front studs to the back studs, center to center.
const DEPTH := 84.0
const BACK_HEIGHT := 78.0
const BAY_BOTTOM := 1.5
const BAY_TOP := 75.0
const LUMBER := 1.5
const STUD_DEPTH := 3.5
const BAYS := 6
## The cable enters at the left corner and runs through these studs to the outlet.
const CABLE_HEIGHT := 18.0
const CABLE_STUDS: Array[int] = [0, 1, 2, 3]
const OUTLET_BAY := 3
## The same places the power stage puts its boxes.
const OUTLET := Vector2(61.1, CABLE_HEIGHT)
## The light switch is on the last stud. Its cable is stapled up the side of that stud, out of
## the way of the insulation.
const SWITCH := Vector2(93.3, 48.0)
## One wall panel is this wide, so its edge lands on the middle stud.
const PANEL_WIDTH := 48.0
const PANEL_THICK := 0.5
const SIDE_WIDTH := 80.0
const SIDE_HEIGHT := 78.0
## The side window's hole, as seen from inside.
const SIDE_WINDOW := Rect2(25.0, 35.5, 30.0, 34.0)


static func stud(index: int) -> float:
	return lerpf(LUMBER / 2.0, WIDTH - LUMBER / 2.0, float(index) / BAYS)


static func stud_near(x: float) -> int:
	return clampi(roundi((x - LUMBER / 2.0) / (WIDTH - LUMBER) * BAYS), 0, BAYS)


## The open space between two studs.
static func bay(index: int) -> Rect2:
	var left := stud(index) + LUMBER / 2.0
	var right := stud(index + 1) - LUMBER / 2.0
	return Rect2(left, BAY_BOTTOM, right - left, BAY_TOP - BAY_BOTTOM)


## The bay at this point across the wall. A stud counts as part of the bay beside it.
static func bay_at(x: float) -> int:
	if x < 0.0 or x > WIDTH:
		return -1
	return clampi(int((x - LUMBER / 2.0) / (WIDTH - LUMBER) * BAYS), 0, BAYS - 1)


static func has_cable(bay_index: int) -> bool:
	return bay_index <= OUTLET_BAY
