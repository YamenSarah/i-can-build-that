class_name BracingSite
extends RefCounted
## The office's four walls, the panels on them, and what sideways wind does to them.
## The strengths are rounded teaching numbers, not design values.

enum Wind { FROM_SIDE, FROM_FRONT }

## Wind pressure in pounds per square foot.
const WIND := 20.0
## Pounds a foot of well-nailed panel resists with a nail every inch. A nail every 6 inches
## gives 240, which is close to common tables for this kind of panel.
const ONE_INCH_NAILS := 1440.0
const STRONGEST := 480.0


class WallPanel:
	var id: StringName
	var wall: StringName
	## From the wall's left end, seen from outside, and up from the floor.
	var rect: Rect2

	func _init(panel_id: StringName, on_wall: StringName, at: Rect2) -> void:
		id = panel_id
		wall = on_wall
		rect = at


## The result for one wall: what pushes on it and what it can resist, in pounds.
class WallResult:
	var push := 0.0
	var resists := 0.0

	func holds() -> bool:
		return resists >= push

	## How far the wall leans at the top, in radians.
	func lean() -> float:
		if push <= 0.0:
			return 0.0
		if holds():
			return 0.012 * push / resists
		return lerpf(0.42, 0.16, resists / push)


## Full-height pieces between the corners and the openings. Panels above and below an opening
## are left out, because they do little to stop a wall folding.
var spots: Dictionary[StringName, WallPanel] = {}
var panels: Array[StringName] = []
## Inches between nails along the panels' edges.
var spacing := 0.0


func _init() -> void:
	var front := WallPlan.front()
	var side := WallPlan.side()
	_add(&"front_1", &"front", 0.0, front.opening.position.x, OfficeSizes.FRONT_TOP)
	_add(&"front_2", &"front", front.opening.end.x, front.width, OfficeSizes.FRONT_TOP)
	_add(&"back_1", &"back", 0.0, 48.0, OfficeSizes.BACK_TOP)
	_add(&"back_2", &"back", 48.0, 96.0, OfficeSizes.BACK_TOP)
	_add(&"left_1", &"left", 0.0, side.opening.position.x, OfficeSizes.BACK_TOP)
	_add(&"left_2", &"left", side.opening.end.x, side.width, OfficeSizes.BACK_TOP)
	var past_door := OfficeSizes.DOOR_FROM + OfficeSizes.DOOR_WIDE
	# The slope makes this one shorter toward the back, so use its middle.
	var tall := OfficeSizes.roof_line((past_door + OfficeSizes.SIDE_LENGTH) / 2.0 + 1.75)
	_add(&"right_1", &"right", past_door, OfficeSizes.SIDE_LENGTH, tall)


func _add(id: StringName, wall: StringName, from: float, to: float, tall: float) -> void:
	spots[id] = WallPanel.new(id, wall, Rect2(from, 0.0, to - from, tall))


## Wind is stopped by the walls that run the same way it blows.
static func walls_against(wind: Wind) -> Array[StringName]:
	if wind == Wind.FROM_SIDE:
		return [&"front", &"back"]
	return [&"left", &"right"]


## Half of the wind on a wall goes into the floor. The other half goes up to the roof line, and
## the two walls beside it share that.
static func push_on_each(wind: Wind) -> float:
	var wide := OfficeSizes.DEPTH if wind == Wind.FROM_SIDE else OfficeSizes.WIDTH
	var tall := OfficeSizes.FRONT_TOP
	if wind == Wind.FROM_SIDE:
		tall = (OfficeSizes.FRONT_TOP + OfficeSizes.BACK_TOP) / 2.0
	return WIND * (wide / 12.0) * (tall / 12.0) / 4.0


## Narrow panels tip before their nails give out, so they count for less.
func panel_strength(id: StringName) -> float:
	if not id in panels or spacing <= 0.0:
		return 0.0
	var size := spots[id].rect.size
	var per_foot := minf(STRONGEST, ONE_INCH_NAILS / spacing)
	return per_foot * size.x / 12.0 * minf(1.0, 2.0 * size.x / size.y)


func blow(wind: Wind) -> Dictionary[StringName, WallResult]:
	var found: Dictionary[StringName, WallResult] = {}
	for wall in walls_against(wind):
		var result := WallResult.new()
		result.push = push_on_each(wind)
		for id in panels:
			if spots[id].wall == wall:
				result.resists += panel_strength(id)
		found[wall] = result
	return found


## The walls that fold in wind from either direction.
func folding() -> Array[StringName]:
	var found: Array[StringName] = []
	for wind: Wind in Wind.values():
		var results := blow(wind)
		for wall in results:
			if not results[wall].holds():
				found.append(wall)
	return found


func nail_count() -> int:
	var count := 0
	for id in panels:
		count += PanelNailing.nails_for(spots[id].rect.size, spacing).size()
	return count
