class_name OfficeFault
extends RefCounted
## Something an earlier stage got wrong, such as a bad lap in the flashing. The damp wood can
## be seen and fixed until the panels go up. After that only a stain shows.

enum Place { BACK, SIDE, FLOOR }

const SIDE_SPOT := Vector2(40.0, 24.0)

var id: StringName
var place: Place
## On a wall, from its left end and the floor. On the floor, from the left wall and the front.
var at: Vector2
## What was wrong, told once the player finds it.
var cause: String
var opened := false
var fixed := false


static func make(name: StringName, on: Place, spot: Vector2, because: String) -> OfficeFault:
	var fault := OfficeFault.new()
	fault.id = name
	fault.place = on
	fault.at = spot
	fault.cause = because
	return fault


## Turn the ids the weather stage sends into places where the water shows up.
static func from_leaks(leaks: Array) -> Array[OfficeFault]:
	var found: Array[OfficeFault] = []
	for leak: Variant in leaks:
		match str(leak):
			"roof":
				var because := "a roof layer that laps the wrong way"
				found.append(make(&"roof", Place.BACK, Vector2(72.0, 66.0), because))
			"side_window":
				var because := "flashing under the side window that laps the wrong way"
				found.append(make(&"side_window", Place.SIDE, SIDE_SPOT, because))
			"front_window":
				var because := "flashing under the front window that laps the wrong way"
				found.append(make(&"front_window", Place.FLOOR, Vector2(40.0, 8.0), because))
			"door":
				var because := "flashing at the door that laps the wrong way"
				found.append(make(&"door", Place.FLOOR, Vector2(86.0, 22.0), because))
	return found


## The bay it sits in, or -1 if it is somewhere other than the back wall.
func bay() -> int:
	return RoomPlan.bay_at(at.x) if place == Place.BACK else -1
