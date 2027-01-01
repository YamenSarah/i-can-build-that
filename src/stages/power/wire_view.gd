class_name WireView
extends MultiMeshInstance3D
## A cable or a wire along a line of points, in meters. It can be redrawn every frame.

var points := PackedVector3Array()

var _thick: float


func _init(color: Color, thick: float, on_top := false) -> void:
	_thick = thick
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	var piece := CapsuleMesh.new()
	# One meter between the middles of the round ends, so it stretches to fit.
	piece.radius = 0.5
	piece.height = 2.0
	piece.radial_segments = 8
	piece.rings = 2
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.6
	material.no_depth_test = on_top
	piece.material = material
	multimesh.mesh = piece
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func draw(new_points: PackedVector3Array) -> void:
	points = new_points
	multimesh.instance_count = maxi(points.size() - 1, 0)
	for index in multimesh.instance_count:
		var along := points[index + 1] - points[index]
		var length := maxf(along.length(), 0.0001)
		var way := along / length
		var turn := Basis(Quaternion(Vector3.UP, way)) if way.y > -0.999 else Basis.IDENTITY
		turn = turn.scaled_local(Vector3(_thick, (length + _thick) / 2.0, _thick))
		multimesh.set_instance_transform(
			index, Transform3D(turn, (points[index] + points[index + 1]) / 2.0)
		)


## Pixels on screen from a tap to the nearest part of this wire.
func miss(camera: Camera3D, at: Vector2) -> float:
	var nearest := INF
	for index in points.size() - 1:
		var from := global_transform * points[index]
		var to := global_transform * points[index + 1]
		if camera.is_position_behind(from) or camera.is_position_behind(to):
			continue
		var close := Geometry2D.get_closest_point_to_segment(
			at, camera.unproject_position(from), camera.unproject_position(to)
		)
		nearest = minf(nearest, at.distance_to(close))
	return nearest
