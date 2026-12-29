class_name WindowWallPlan
extends RefCounted
## The drawing for the office's front wall: exact sizes, and every spot a piece can go.
## Eight foot wall, four foot window, studs every 16 inches.

const WIDTH := 96.0
const LUMBER := 1.5
const STUD_BOTTOM := 1.5
const STUD_TOP := 94.125
const PLATE_TOP := 97.125
## The hole in the framing that the window drops into.
const OPENING := Rect2(24.0, 40.625, 48.0, 48.0)
const BEAM_LEFT := 22.5
const BEAM_RIGHT := 73.5
const RAFTER_SPOTS: Array[float] = [0.75, 16.0, 32.0, 48.0, 64.0, 80.0, 95.25]
const RAFTER_POUNDS := 200.0
const WINDOW_POUNDS := 60.0

const TOP_PLATE := &"top_plate"
const BOTTOM_PLATE := &"bottom_plate"
const SILL := &"sill"
const BEAM := &"beam"
const PLAN_STUDS: Array[StringName] = [
	&"stud_16", &"king_left", &"king_right", &"stud_80",
]

enum BeamSize { ONE_2X4, TWO_2X6 }


## What is already built when the level opens.
static func starting_parts() -> Array[WallPart]:
	var parts: Array[WallPart] = [
		WallPart.make(BOTTOM_PLATE, WallPart.Kind.BOTTOM_PLATE, Rect2(0, 0, WIDTH, LUMBER)),
		WallPart.make(
			TOP_PLATE, WallPart.Kind.TOP_PLATE,
			Rect2(0, STUD_TOP, WIDTH, LUMBER * 2.0), 3.5, 1.5, 2
		),
		WallPart.make(
			SILL, WallPart.Kind.SILL,
			Rect2(OPENING.position.x, OPENING.position.y - LUMBER, OPENING.size.x, LUMBER)
		),
	]
	for id: StringName in [
		&"stud_0", &"stud_96",
		&"cripple_24", &"cripple_32", &"cripple_48", &"cripple_64", &"cripple_72",
	]:
		parts.append(vertical(id))
	return parts


## Every vertical spot in the wall: its kind and the x of its center.
static func vertical_spots() -> Dictionary[StringName, Array]:
	return {
		&"stud_0": [WallPart.Kind.STUD, 0.75],
		&"stud_16": [WallPart.Kind.STUD, 16.0],
		&"king_left": [WallPart.Kind.KING_STUD, 21.75],
		&"jack_left": [WallPart.Kind.JACK_STUD, 23.25],
		&"post_32": [WallPart.Kind.WINDOW_POST, 32.0],
		&"post_48": [WallPart.Kind.WINDOW_POST, 48.0],
		&"post_64": [WallPart.Kind.WINDOW_POST, 64.0],
		&"jack_right": [WallPart.Kind.JACK_STUD, 72.75],
		&"king_right": [WallPart.Kind.KING_STUD, 74.25],
		&"stud_80": [WallPart.Kind.STUD, 80.0],
		&"stud_96": [WallPart.Kind.STUD, 95.25],
		&"cripple_24": [WallPart.Kind.CRIPPLE, 24.75],
		&"cripple_32": [WallPart.Kind.CRIPPLE, 32.0],
		&"cripple_48": [WallPart.Kind.CRIPPLE, 48.0],
		&"cripple_64": [WallPart.Kind.CRIPPLE, 64.0],
		&"cripple_72": [WallPart.Kind.CRIPPLE, 71.25],
	}


## Cut a 2x4 to fit a spot. Posts and jacks stop under the beam if there is one.
static func vertical(id: StringName, beam: WallPart = null) -> WallPart:
	var spot: Array = vertical_spots()[id]
	var kind: WallPart.Kind = spot[0]
	var center: float = spot[1]
	var from_y := STUD_BOTTOM
	var to_y := STUD_TOP
	match kind:
		WallPart.Kind.CRIPPLE:
			to_y = OPENING.position.y - LUMBER
		WallPart.Kind.WINDOW_POST:
			from_y = OPENING.position.y
			to_y = beam.bottom() if beam else STUD_TOP
		WallPart.Kind.JACK_STUD:
			to_y = beam.bottom() if beam else STUD_TOP
	return WallPart.make(id, kind, Rect2(center - LUMBER / 2.0, from_y, LUMBER, to_y - from_y))


static func beam_of(size: BeamSize) -> WallPart:
	var height := 3.5 if size == BeamSize.ONE_2X4 else 5.5
	var layers := 1 if size == BeamSize.ONE_2X4 else 2
	var rect := Rect2(BEAM_LEFT, STUD_TOP - height, BEAM_RIGHT - BEAM_LEFT, height)
	return WallPart.make(BEAM, WallPart.Kind.BEAM, rect, 1.5, height, layers)


## Each rafter brings the same weight. The end ones carry half as much roof.
static func roof_loads() -> Array[PointLoad]:
	var loads: Array[PointLoad] = []
	for index in RAFTER_SPOTS.size():
		var at_end := index == 0 or index == RAFTER_SPOTS.size() - 1
		loads.append(PointLoad.make(
			TOP_PLATE, RAFTER_SPOTS[index], RAFTER_POUNDS / 2.0 if at_end else RAFTER_POUNDS
		))
	return loads


static func window_loads() -> Array[PointLoad]:
	return [
		PointLoad.make(SILL, 32.0, WINDOW_POUNDS / 2.0),
		PointLoad.make(SILL, 64.0, WINDOW_POUNDS / 2.0),
	]
