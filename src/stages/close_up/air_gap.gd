class_name AirGap
extends RefCounted
## A crack that outside air comes through, and how much of it the player has sealed.

enum Wall { BACK, SIDE }

const STEP := 2.0
## How far from the crack a finger still seals it.
const REACH := 5.0
## Sealing this much of it counts as all of it, and the rest fills itself in.
const ENOUGH := 0.9

var id: StringName
var wall: Wall
## Points about every two inches along the crack.
var points := PackedVector2Array()
var sealed: Array[bool] = []


static func along(name: StringName, on: Wall, corners: PackedVector2Array) -> AirGap:
	var gap := AirGap.new()
	gap.id = name
	gap.wall = on
	for index in maxi(corners.size() - 1, 1):
		var from := corners[index]
		var to := corners[mini(index + 1, corners.size() - 1)]
		var steps := maxi(1, int(from.distance_to(to) / STEP))
		for step in steps:
			gap.points.append(from.lerp(to, float(step) / steps))
	gap.sealed.resize(gap.points.size())
	return gap


## The cracks in the office: under the back wall, around the side window and at the outlet.
static func in_office() -> Array[AirGap]:
	var window := RoomPlan.SIDE_WINDOW
	var around := PackedVector2Array(
		[
			window.position,
			Vector2(window.end.x, window.position.y),
			window.end,
			Vector2(window.position.x, window.end.y),
			window.position,
		]
	)
	return [
		along(&"floor", Wall.BACK, [Vector2(0.0, 0.5), Vector2(RoomPlan.WIDTH, 0.5)]),
		along(&"window", Wall.SIDE, around),
		along(&"outlet", Wall.BACK, [RoomPlan.OUTLET]),
	]


func amount() -> float:
	return float(sealed.count(true)) / sealed.size()


func is_sealed() -> bool:
	return amount() >= 1.0


func is_near(at: Vector2) -> bool:
	for point in points:
		if point.distance_to(at) <= REACH:
			return true
	return false


## Run the sealant from one point to another. Returns whether that sealed anything new.
func seal(from: Vector2, to: Vector2) -> bool:
	var before := sealed.count(true)
	for index in points.size():
		var close := Geometry2D.get_closest_point_to_segment(points[index], from, to)
		if close.distance_to(points[index]) <= REACH:
			sealed[index] = true
	if amount() >= ENOUGH:
		sealed.fill(true)
	return sealed.count(true) > before


func open_up() -> void:
	sealed.fill(false)
