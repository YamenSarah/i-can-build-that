class_name WallPlan
extends RefCounted
## The drawing for one wall: exact sizes in inches, and every spot a piece can go.
## Spots have the same names in every wall, so a crew can copy one wall onto another.

enum BeamSize { ONE_2X4, TWO_2X6, TWO_2X10 }

const LUMBER := 1.5
const STUD_BOTTOM := 1.5

const TOP_PLATE := &"top_plate"
const BOTTOM_PLATE := &"bottom_plate"
const SILL := &"sill"
const BEAM := &"beam"

var width: float
var stud_top: float
## The hole in the framing that the window or door drops into.
var opening: Rect2
var beams: Array[BeamSize] = []
var rafter_spots: Array[float] = []
## Weight from each rafter. The end ones carry half as much roof.
var rafter_pounds: float
var window_pounds := 0.0
var has_sill := true
## Spot name to its kind and the x of its center.
var spots: Dictionary[StringName, Array] = {}
## Spots the plan shows from the start.
var plan_studs: Array[StringName] = []
## Spots already filled when the wall opens.
var built: Array[StringName] = []


## The office's front wall: eight feet long with a four foot window.
static func front() -> WallPlan:
	var plan := WallPlan.new()
	plan.width = 96.0
	plan.stud_top = 94.125
	plan.opening = Rect2(24.0, 40.625, 48.0, 48.0)
	plan.beams = [BeamSize.ONE_2X4, BeamSize.TWO_2X6]
	plan.rafter_spots = [0.75, 16.0, 32.0, 48.0, 64.0, 80.0, 95.25]
	plan.rafter_pounds = 200.0
	plan.window_pounds = 60.0
	plan._add_frame(16.0, 80.0)
	plan._add_posts([32.0, 48.0, 64.0])
	plan.plan_studs = [&"stud_left", &"king_left", &"king_right", &"stud_right"]
	plan.built = [&"end_left", &"end_right"]
	plan.built.append_array(plan._cripples())
	return plan


## The office's side wall. The rafters run alongside it, so almost no roof rests on it.
static func side() -> WallPlan:
	var plan := WallPlan.new()
	plan.width = 80.0
	plan.stud_top = 75.0
	plan.opening = Rect2(25.0, 35.5, 30.0, 34.0)
	plan.beams = [BeamSize.ONE_2X4, BeamSize.TWO_2X6]
	plan.rafter_spots = [0.75, 11.5, 30.0, 40.0, 50.0, 68.5, 79.25]
	plan.rafter_pounds = 10.0
	plan.window_pounds = 30.0
	plan._add_frame(11.5, 68.5)
	plan._add_posts([33.0, 40.0, 47.0])
	for id: StringName in plan.spots:
		if plan.spots[id][0] != WallPart.Kind.WINDOW_POST:
			plan.built.append(id)
	return plan


## A neighbor's front wall: ten feet long with a five foot door, under a heavier roof.
static func door() -> WallPlan:
	var plan := WallPlan.new()
	plan.width = 120.0
	plan.stud_top = 94.125
	plan.opening = Rect2(30.0, STUD_BOTTOM, 60.0, 83.0)
	plan.beams = [BeamSize.TWO_2X6, BeamSize.TWO_2X10]
	plan.rafter_spots = [0.75, 16.0, 32.0, 48.0, 64.0, 80.0, 96.0, 104.0, 119.25]
	plan.rafter_pounds = 600.0
	plan.has_sill = false
	plan._add_frame(16.0, 104.0)
	plan._add_posts([48.0, 64.0, 80.0])
	return plan


func beam_left() -> float:
	return opening.position.x - LUMBER


func beam_right() -> float:
	return opening.end.x + LUMBER


func plate_top() -> float:
	return stud_top + LUMBER * 2.0


## What is already built when the wall opens.
func starting_parts() -> Array[WallPart]:
	var parts: Array[WallPart] = [
		WallPart.make(BOTTOM_PLATE, WallPart.Kind.BOTTOM_PLATE, Rect2(0, 0, width, LUMBER)),
		WallPart.make(
			TOP_PLATE,
			WallPart.Kind.TOP_PLATE,
			Rect2(0, stud_top, width, LUMBER * 2.0),
			3.5,
			LUMBER,
			2
		),
	]
	if has_sill:
		var at := opening.position - Vector2(0, LUMBER)
		var size := Vector2(opening.size.x, LUMBER)
		parts.append(WallPart.make(SILL, WallPart.Kind.SILL, Rect2(at, size)))
	for id in built:
		parts.append(vertical(id))
	return parts


## Cut a 2x4 to fit a spot. Posts and jacks stop under the beam if there is one.
func vertical(id: StringName, beam: WallPart = null) -> WallPart:
	var kind: WallPart.Kind = spots[id][0]
	var center: float = spots[id][1]
	var from_y := STUD_BOTTOM
	var to_y := stud_top
	match kind:
		WallPart.Kind.CRIPPLE:
			to_y = opening.position.y - LUMBER
		WallPart.Kind.WINDOW_POST:
			from_y = opening.position.y
			to_y = beam.bottom() if beam else stud_top
		WallPart.Kind.JACK_STUD:
			to_y = beam.bottom() if beam else stud_top
	return WallPart.make(id, kind, Rect2(center - LUMBER / 2.0, from_y, LUMBER, to_y - from_y))


func beam_of(size: BeamSize) -> WallPart:
	var height: float = {BeamSize.ONE_2X4: 3.5, BeamSize.TWO_2X6: 5.5, BeamSize.TWO_2X10: 9.25}[size]
	var layers := 1 if size == BeamSize.ONE_2X4 else 2
	var rect := Rect2(beam_left(), stud_top - height, beam_right() - beam_left(), height)
	return WallPart.make(BEAM, WallPart.Kind.BEAM, rect, LUMBER, height, layers)


func roof_loads() -> Array[PointLoad]:
	var loads: Array[PointLoad] = []
	for index in rafter_spots.size():
		var at_end := index == 0 or index == rafter_spots.size() - 1
		var pounds := rafter_pounds / 2.0 if at_end else rafter_pounds
		loads.append(PointLoad.make(TOP_PLATE, rafter_spots[index], pounds))
	return loads


func window_loads() -> Array[PointLoad]:
	if not has_sill:
		return []
	return [
		PointLoad.make(SILL, opening.position.x + 8.0, window_pounds / 2.0),
		PointLoad.make(SILL, opening.end.x - 8.0, window_pounds / 2.0),
	]


## The studs around an opening, and the ones between it and the ends of the wall.
func _add_frame(stud_left: float, stud_right: float) -> void:
	spots[&"end_left"] = [WallPart.Kind.STUD, LUMBER / 2.0]
	spots[&"stud_left"] = [WallPart.Kind.STUD, stud_left]
	spots[&"king_left"] = [WallPart.Kind.KING_STUD, beam_left() - LUMBER / 2.0]
	spots[&"jack_left"] = [WallPart.Kind.JACK_STUD, beam_left() + LUMBER / 2.0]
	spots[&"jack_right"] = [WallPart.Kind.JACK_STUD, beam_right() - LUMBER / 2.0]
	spots[&"king_right"] = [WallPart.Kind.KING_STUD, beam_right() + LUMBER / 2.0]
	spots[&"stud_right"] = [WallPart.Kind.STUD, stud_right]
	spots[&"end_right"] = [WallPart.Kind.STUD, width - LUMBER / 2.0]


## Three posts that could stand in the opening, and the short studs under a window.
func _add_posts(centers: Array[float]) -> void:
	var names: Array[String] = ["1", "2", "3"]
	for index in centers.size():
		spots[StringName("post_" + names[index])] = [WallPart.Kind.WINDOW_POST, centers[index]]
	if not has_sill:
		return
	var left := opening.position.x + LUMBER / 2.0
	var right := opening.end.x - LUMBER / 2.0
	spots[&"cripple_left"] = [WallPart.Kind.CRIPPLE, left]
	for index in centers.size():
		spots[StringName("cripple_" + names[index])] = [WallPart.Kind.CRIPPLE, centers[index]]
	spots[&"cripple_right"] = [WallPart.Kind.CRIPPLE, right]


func _cripples() -> Array[StringName]:
	var found: Array[StringName] = []
	for id: StringName in spots:
		if spots[id][0] == WallPart.Kind.CRIPPLE:
			found.append(id)
	return found
