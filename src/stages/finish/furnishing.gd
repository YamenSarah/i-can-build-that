class_name Furnishing
extends RefCounted
## What goes in the finished room, and where. Any layout works, as long as things fit and the
## lamp can reach the outlet.

enum Item { DESK, CHAIR, LAMP, SHELF, PLANT, RUG }
enum Refusal { NONE, NO_ROOM }

## Width along the wall behind it, then depth.
const SIZES: Dictionary[Item, Vector2] = {
	Item.DESK: Vector2(44, 22),
	Item.CHAIR: Vector2(18, 18),
	Item.LAMP: Vector2(11, 11),
	Item.SHELF: Vector2(28, 11),
	Item.PLANT: Vector2(13, 13),
	Item.RUG: Vector2(46, 32),
}
const NEEDED: Array[Item] = [Item.DESK, Item.CHAIR, Item.LAMP]
const CORD := 72.0
## The floor between the wall panels: x from the left wall, y from the back wall.
const ROOM := Rect2(2.5, 2.5, 91.0, 78.0)
## The door swings in here.
const DOORWAY := Rect2(64.0, 44.0, 32.0, 40.0)


class Spot:
	var at: Vector2
	## Quarter turns, so that its back is to the nearest wall.
	var turns := 0


var placed: Dictionary[Item, Spot] = {}


## Put something here, or move it here. It slides in from the walls to fit.
func place(item: Item, at: Vector2) -> Refusal:
	var spot := Spot.new()
	spot.turns = _turns_for(at) if item != Item.RUG else 0
	var half := _size(item, spot.turns) / 2.0
	spot.at = at.clamp(ROOM.position + half, ROOM.end - half)
	var area := area_of(item, spot)
	if item != Item.RUG:
		if area.intersects(DOORWAY):
			return Refusal.NO_ROOM
		for other in placed:
			if other == item or other == Item.RUG:
				continue
			if area.grow(-0.5).intersects(area_of(other, placed[other])):
				return Refusal.NO_ROOM
	placed[item] = spot
	return Refusal.NONE


func remove(item: Item) -> void:
	placed.erase(item)


func area_of(item: Item, spot: Spot) -> Rect2:
	var size := _size(item, spot.turns)
	return Rect2(spot.at - size / 2.0, size)


func is_furnished() -> bool:
	return NEEDED.all(func(item: Item) -> bool: return placed.has(item))


func cord_reaches() -> bool:
	if not placed.has(Item.LAMP):
		return false
	return placed[Item.LAMP].at.distance_to(Vector2(RoomPlan.OUTLET.x, 2.0)) <= CORD


func _size(item: Item, turns: int) -> Vector2:
	var size := SIZES[item]
	return size if turns % 2 == 0 else Vector2(size.y, size.x)


## 0 for the back wall, 1 for the left one and 3 for the right one.
func _turns_for(at: Vector2) -> int:
	var to_left := at.x
	var to_right := RoomPlan.WIDTH - at.x
	var nearest := minf(at.y, minf(to_left, to_right))
	if nearest == at.y:
		return 0
	return 1 if nearest == to_left else 3
