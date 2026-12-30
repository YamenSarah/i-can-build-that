class_name WeightView
extends Node3D
## Draws the path weight takes through the wall, and where it gets stuck.

const FLOW := preload("res://shaders/flow.gdshader")
const STUCK_COLOR := Color(1.0, 0.27, 0.2)

var _wall: WallView
var _lines: Array[MeshInstance3D] = []
var _flows: Array[LoadReport.Flow] = []
var _stuck: Array[Node3D] = []
var _stuck_items: Array[LoadReport.Stranded] = []
var _time := 0.0


func setup(wall: WallView) -> void:
	_wall = wall


func show_report(report: LoadReport) -> void:
	for child in get_children():
		child.queue_free()
	_lines.clear()
	_stuck.clear()
	_flows = report.flows.filter(func(flow: LoadReport.Flow) -> bool: return flow.pounds > 1.0)
	_stuck_items = report.stranded
	for flow in _flows:
		_lines.append(_make_line(flow))
	for item in _stuck_items:
		_stuck.append(_make_stuck())
	if report.stranded_pounds() > 0.0:
		var x := 0.0
		for item in _stuck_items:
			x += item.at.x / _stuck_items.size()
		_label(
			"%d lb with\nnowhere to go" % roundi(report.stranded_pounds()),
			Vector2(x, _wall.site.plan.opening.get_center().y),
			Color(1.0, 0.62, 0.55),
			48
		)
	_label_posts(report)


func _label_posts(report: LoadReport) -> void:
	for part: WallPart in _wall.site.parts.values():
		var pounds := report.carried_by(part.id)
		if part.is_horizontal() or pounds < 25.0 or part.id in report.falling:
			continue
		if part.kind == WallPart.Kind.CRIPPLE and pounds < 50.0:
			continue
		# Jacks sit right beside other studs, so their numbers go higher up.
		var height := 27.0 if part.kind == WallPart.Kind.JACK_STUD else 12.0
		_label("%d lb" % roundi(pounds), Vector2(part.middle().x, height), Color(1.0, 0.9, 0.6), 38)


func _label(text: String, at: Vector2, color: Color, size: int) -> void:
	var label := Label3D.new()
	label.text = text
	label.position = LumberMesh.to_local_point(_wall.site.plan, at, 5.0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 10
	label.outline_render_priority = 9
	label.font_size = size * 2
	label.pixel_size = 0.0013
	label.modulate = color
	label.outline_size = 22
	label.outline_modulate = Color(0.08, 0.1, 0.14, 0.95)
	add_child(label)


func _make_line(flow: LoadReport.Flow) -> MeshInstance3D:
	var line := MeshInstance3D.new()
	line.mesh = BoxMesh.new()
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = FLOW
	material.render_priority = 5
	material.set_shader_parameter(&"path_length", flow.from.distance_to(flow.to) * LumberMesh.INCH)
	line.material_override = material
	add_child(line)
	return line


func _make_stuck() -> Node3D:
	var ball := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.05
	mesh.height = 0.1
	ball.mesh = mesh
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = STUCK_COLOR
	material.no_depth_test = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.render_priority = 6
	ball.material_override = material
	add_child(ball)
	return ball


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	for index in _lines.size():
		_place_line(_lines[index], _flows[index])
	for index in _stuck.size():
		_stuck[index].position = _on_part(_stuck_items[index].part_id, _stuck_items[index].at)
		_stuck[index].scale = Vector3.ONE * (1.0 + 0.3 * sin(_time * 7.0 + index))


## Follow the wood as it bends.
func _on_part(part_id: StringName, point: Vector2) -> Vector3:
	return LumberMesh.to_local_point(
		_wall.site.plan, point - Vector2(0, _wall.drop_of(part_id, point.x))
	)


func _place_line(line: MeshInstance3D, flow: LoadReport.Flow) -> void:
	var from := _on_part(flow.part_id, flow.from)
	var to := _on_part(flow.part_id, flow.to)
	var path := to - from
	if path.length() < 0.001:
		line.visible = false
		return
	line.visible = true
	var thick := 0.004 + 0.0018 * sqrt(flow.pounds)
	# The flow shader pulses along Y, so Y points down the path.
	var down := path.normalized()
	var side := Vector3.BACK.cross(down).normalized()
	line.transform = Transform3D(
		Basis(side * thick, down * path.length(), Vector3.BACK * thick), (from + to) / 2.0
	)
