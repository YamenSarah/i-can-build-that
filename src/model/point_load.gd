class_name PointLoad
extends RefCounted
## Weight pressing down on one spot of one part.

var part_id: StringName
var x: float
var pounds: float


static func make(on_part: StringName, at_x: float, weight: float) -> PointLoad:
	var load_point := PointLoad.new()
	load_point.part_id = on_part
	load_point.x = at_x
	load_point.pounds = weight
	return load_point
