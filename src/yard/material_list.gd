class_name MaterialList
extends RefCounted
## The materials each stage needs. Every count comes from the office's sizes, so changing a
## size changes the lists. Simplified for teaching; a working builder should check it.

const SHEET := 32.0
const STUD_SPACING := 16.0
const FOOT := 12.0
## How far the roof reaches past the walls.
const OVERHANG := 12.0


static func for_stage(stage: StringName) -> Array[MaterialCount]:
	var found: Array[MaterialCount] = []
	match stage:
		&"base":
			found = [_gravel(), _skids()]
		&"floor":
			found = [
				_row(&"joists", "Floor joists", "joist"),
				_cover(&"floor_sheets", "Floor sheets", "sheet", "Floor", floor_area(), SHEET),
				_floor_foam(),
			]
		&"walls":
			found = [_row(&"studs", "Studs in the back wall", "stud"), _nails(), _header()]
		&"bracing":
			found = [_wall_panels(), _panel_nails()]
		&"roof":
			found = [_row(&"rafters", "Rafters", "rafter"), _clips(), _roof_sheets()]
		&"weather":
			found = [_shingles()]
		&"power":
			found = [_outlets(), _staples()]
		&"close_up":
			found = [_wall_boards(), _batts()]
		&"finish":
			found = [_paint(), _planks(), _trim()]
	return found


## Areas are in square feet.
static func floor_area() -> float:
	return OfficeSizes.WIDTH * OfficeSizes.DEPTH / 144.0


static func wall_area() -> float:
	var front_and_back := OfficeSizes.WIDTH * (OfficeSizes.FRONT_TOP + OfficeSizes.BACK_TOP)
	var sides := OfficeSizes.DEPTH * (OfficeSizes.FRONT_TOP + OfficeSizes.BACK_TOP)
	return roundf((front_and_back + sides) / 144.0)


static func roof_area() -> float:
	var rise := OfficeSizes.FRONT_TOP - OfficeSizes.BACK_TOP
	var slope := Vector2(OfficeSizes.DEPTH, rise).length() + OVERHANG * 2.0
	return roundf(slope * (OfficeSizes.WIDTH + OVERHANG * 2.0) / 144.0)


## The walls' length without the doorway, in feet.
static func around() -> float:
	var inches := (OfficeSizes.WIDTH + OfficeSizes.DEPTH) * 2.0 - OfficeSizes.DOOR_WIDE
	return roundf(inches / FOOT)


static func _row(id: StringName, title: String, unit: String) -> MaterialCount:
	return MaterialCount.make(id, title, unit, unit + "s").along(OfficeSizes.WIDTH, STUD_SPACING)


static func _cover(
	id: StringName, title: String, unit: String, what: String, area: float, each: float
) -> MaterialCount:
	return MaterialCount.make(id, title, unit, unit + "s").cover(what, area, each)


static func _gravel() -> MaterialCount:
	var pad := _floor_plan().pad().size / FOOT
	var count := MaterialCount.make(&"gravel", "Gravel", "half yard", "half yards")
	var cubic := roundf(pad.x * pad.y * FloorPlan.GRAVEL_DEEP / FOOT)
	count.steps = [
		"Pad: %s by %s feet, 4 inches deep" % [count.number(pad.x), count.number(pad.y)],
		"That is about %s cubic feet" % count.number(cubic),
		"Gravel comes by the half yard, which is 13.5 cubic feet",
	]
	count.total = ceilf(cubic / 13.5)
	count.steps.append(
		"%s ÷ 13.5 = %s, so %s" % [count.number(cubic), count.number(cubic / 13.5), count.amount()]
	)
	count.marks = int(count.total)
	count.last_used = cubic / 13.5 - (count.total - 1.0)
	count.sketch = MaterialCount.Sketch.AREA
	return count


static func _skids() -> MaterialCount:
	var count := MaterialCount.make(&"skids", "Skids", "skid", "skids")
	count.total = _floor_plan().skid_zs().size()
	count.steps = [
		(
			"One %s inches in from the front, and one from the back"
			% count.number(FloorPlan.PAD_MARGIN)
		),
		"One more in the middle, so the joists do not sag = %s" % count.amount(),
	]
	count.marks = int(count.total)
	count.sketch = MaterialCount.Sketch.ROW
	return count


static func _floor_plan() -> FloorPlan:
	return FloorPlan.new(OfficeSizes.WIDTH, OfficeSizes.DEPTH)


static func _floor_foam() -> MaterialCount:
	var count := _row(&"floor_foam", "Floor insulation", "joist")
	count.unit = "piece"
	count.units = "pieces"
	count.total -= 1.0
	count.steps[-1] = "One between each pair of joists = %s" % count.amount()
	return count


static func _nails() -> MaterialCount:
	var count := _row(&"nails", "Nails for the back wall studs", "stud")
	count.unit = "end"
	count.units = "stud ends"
	count.times(2, "ends")
	count.unit = "nail"
	count.units = "nails"
	return count.times(2, "nails in each end")


static func _header() -> MaterialCount:
	var opening := WallPlan.front().opening.size.x
	var count := MaterialCount.make(&"header", "Header over the window", "2x6", "2x6s")
	count.total = 2
	count.steps = [
		"The window opening is %s inches wide" % count.number(opening),
		"Plus 1 1/2 inches on each end, to sit on the jack studs",
		"Each piece is %s inches long" % count.number(opening + WallPlan.LUMBER * 2.0),
		"Two side by side carry more than one = 2 2x6s",
	]
	return count


static func _wall_panels() -> MaterialCount:
	return _cover(&"wall_panels", "Wall panels", "panel", "All four walls", wall_area(), SHEET)


static func _panel_nails() -> MaterialCount:
	var count := MaterialCount.make(&"panel_nails", "Nails in one panel", "nail", "nails")
	count.total = 64
	count.steps = [
		"Edges of a 4 by 8 panel: 24 feet, a nail every 6 inches = 48",
		"Two studs behind the middle: 16 feet, a nail every 12 inches = 16",
		"48 + 16 = 64 nails",
	]
	return count


static func _clips() -> MaterialCount:
	var count := _row(&"clips", "Metal clips", "rafter")
	count.unit = "clip"
	count.units = "clips"
	return count.times(2, "ends, a clip on each")


static func _roof_sheets() -> MaterialCount:
	return _cover(&"roof_sheets", "Roof sheets", "sheet", "Roof", roof_area(), SHEET)


static func _shingles() -> MaterialCount:
	var count := MaterialCount.make(&"shingles", "Shingles", "bundle", "bundles")
	return count.cover("Roof", roof_area(), 33.0, 0.15)


static func _outlets() -> MaterialCount:
	var count := MaterialCount.make(&"outlets", "Outlets", "outlet", "outlets")
	count.total = ceilf(around() / 12.0)
	count.steps = [
		"No spot along a wall should be more than 6 feet from an outlet",
		"So one outlet serves 12 feet of wall",
		"Walls without the doorway: %s feet" % count.number(around()),
		"%s ÷ 12 = %s" % [count.number(around()), count.number(around() / 12.0)],
		"Round up = %s" % count.amount(),
	]
	return count


static func _staples() -> MaterialCount:
	var count := MaterialCount.make(&"staples", "Cable staples", "staple", "staples")
	return count.along(around() * FOOT, 54.0)


static func _wall_boards() -> MaterialCount:
	var area := wall_area() + floor_area()
	return _cover(&"wall_boards", "Drywall", "sheet", "Walls and ceiling", area, SHEET)


static func _batts() -> MaterialCount:
	var count := _row(&"batts", "Insulation in the back wall", "stud")
	count.unit = "batt"
	count.units = "batts"
	count.total -= 1.0
	count.steps[-1] = "One between each pair of studs = %s" % count.amount()
	return count


static func _paint() -> MaterialCount:
	var count := MaterialCount.make(&"paint", "Wall paint", "gallon", "gallons")
	return count.cover("Walls, two coats", wall_area() * 2.0, 350.0)


static func _planks() -> MaterialCount:
	var count := MaterialCount.make(&"planks", "Floor planks", "box", "boxes")
	return count.cover("Floor", floor_area(), 20.0, 0.1)


static func _trim() -> MaterialCount:
	var count := MaterialCount.make(&"trim", "Trim along the floor", "length", "lengths")
	count.total = ceilf(around() / 8.0)
	count.steps = [
		"Walls without the doorway: %s feet" % count.number(around()),
		"Trim comes in 8 foot lengths",
		"%s ÷ 8 = %s" % [count.number(around()), count.number(around() / 8.0)],
		"Round up = %s" % count.amount(),
	]
	return count
