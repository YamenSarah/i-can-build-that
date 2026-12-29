class_name Picker
extends RefCounted
## Finds what a tap meant. Studs are thin on a phone, so near misses still count.

const FINGER := 26.0


static func pick(camera: Camera3D, at: Vector2, boxes: Dictionary[StringName, AABB]) -> StringName:
	var best: StringName = &""
	var best_miss := FINGER
	var best_depth := INF
	for id in boxes:
		var box := boxes[id]
		if camera.is_position_behind(box.get_center()):
			continue
		var miss := _miss(camera, at, box)
		var depth := camera.global_position.distance_to(box.get_center())
		if miss < best_miss or (miss == best_miss and best != &"" and depth < best_depth):
			best = id
			best_miss = miss
			best_depth = depth
	return best


## Pixels from the tap to the outline of the box on screen. 0 is a direct hit.
static func _miss(camera: Camera3D, at: Vector2, box: AABB) -> float:
	var corners := PackedVector2Array()
	for index in 8:
		corners.append(camera.unproject_position(box.get_endpoint(index)))
	var outline := Geometry2D.convex_hull(corners)
	if Geometry2D.is_point_in_polygon(at, outline):
		return 0.0
	var nearest := INF
	for index in outline.size() - 1:
		var close := Geometry2D.get_closest_point_to_segment(at, outline[index], outline[index + 1])
		nearest = minf(nearest, at.distance_to(close))
	return nearest
