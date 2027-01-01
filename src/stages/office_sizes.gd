class_name OfficeSizes
extends RefCounted
## The office's own sizes in inches. The front wall's floor line is zero, X runs along the
## front wall from its middle, and Z runs toward the viewer, so the back wall is at -DEPTH.

const WIDTH := 96.0
## Between the middle of the front wall and the middle of the back wall.
const DEPTH := 84.0
const FRONT_TOP := 97.125
const BACK_TOP := 78.0
const LUMBER := 1.5
const WALL_THICK := 3.5
## The side walls fit between the front and back walls.
const SIDE_LENGTH := 80.0
const DOOR_WIDE := 34.0
const DOOR_TALL := 80.0
## From the front end of the right wall to the edge of the doorway.
const DOOR_FROM := 4.5


## The height of the rafters' underside, this far behind the middle of the front wall.
static func roof_line(behind: float) -> float:
	return lerpf(FRONT_TOP, BACK_TOP, behind / DEPTH)


static func slope() -> float:
	return atan2(FRONT_TOP - BACK_TOP, DEPTH)
