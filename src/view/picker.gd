class_name Picker
extends RefCounted
## Finds what a tap meant. Studs are thin on a phone, so near misses still count.

const FINGER := 26.0


## Boxes are in the wall's own space, and wall says where that wall stands.
static func pick(
	camera: Camera3D, at: Vector2, wall: Transform3D, boxes: Dictionary[StringName, AABB]
) -> StringName:
	var hit := _under_finger(camera, at, wall, boxes)
	if hit != &"":
		return hit
	var best: StringName = &""
	var best_miss := FINGER
	for id in boxes:
		if camera.is_position_behind(wall * boxes[id].get_center()):
			continue
		var miss := _miss(camera, at, wall, boxes[id])
		if miss < best_miss:
			best = id
			best_miss = miss
	return best


## The nearest piece directly under the tap, if there is one.
static func _under_finger(
	camera: Camera3D, at: Vector2, wall: Transform3D, boxes: Dictionary[StringName, AABB]
) -> StringName:
	var to_wall := wall.affine_inverse()
	var from := to_wall * camera.project_ray_origin(at)
	var along := to_wall.basis * camera.project_ray_normal(at)
	var hit: StringName = &""
	var nearest := INF
	for id in boxes:
		var point: Variant = boxes[id].intersects_ray(from, along)
		if point != null and from.distance_to(point) < nearest:
			hit = id
			nearest = from.distance_to(point)
	return hit


## Pixels from the tap to the outline of the box on screen.
static func _miss(camera: Camera3D, at: Vector2, wall: Transform3D, box: AABB) -> float:
	var corners := PackedVector2Array()
	for index in 8:
		corners.append(camera.unproject_position(wall * box.get_endpoint(index)))
	var outline := Geometry2D.convex_hull(corners)
	var nearest := INF
	for index in outline.size() - 1:
		var close := Geometry2D.get_closest_point_to_segment(at, outline[index], outline[index + 1])
		nearest = minf(nearest, at.distance_to(close))
	return nearest
