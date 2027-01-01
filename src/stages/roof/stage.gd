class_name RoofStage
extends Stage
## Stage 5, the roof: connects its rules to the rafters, the clips, the storm and the buttons.

const INCH := Blueprint.INCH
## How far the first rafter is held above the wall while its notch is marked, in inches.
const HELD := 9.0
const STORM := 2.6
## The clip the player nails, in the middle of the front wall.
const FIRST_CLIP := 3
const NAIL := Color(0.93, 0.95, 1.0)
const HOLE := Color(0.10, 0.14, 0.24)
const TRACED := Color(0.95, 0.40, 0.05)
const ROOF_VIEW := Vector3(0.0, 1.5, -1.0)

var level := RoofLevel.new()
var roof: RoofFrame

var _wind: WindView
var _guides: Node3D
var _outline: Node3D
var _holes: Node3D
var _marks: Node3D
var _glows: Node3D
var _storming: Tween
var _waiting := false
var _stroke_from := Vector2.ZERO
var _notch_from := Vector2.ZERO


func begin() -> void:
	roof = RoofFrame.new()
	_wind = WindView.new()
	_guides = Node3D.new()
	_outline = Node3D.new()
	_holes = Node3D.new()
	_marks = Node3D.new()
	_glows = Node3D.new()
	for node: Node3D in [roof, _wind, _guides, _outline, _holes, _marks, _glows]:
		add_child(node)
	_draw_guides()
	level.changed.connect(_refresh)
	level.happened.connect(_on_happened)
	_hold_first()
	_refresh()


func tap(at: Vector2) -> void:
	if _waiting:
		return
	match level.phase:
		RoofLevel.Phase.CLIP:
			var near := Picker.pick(camera, at, Transform3D.IDENTITY, _hole_boxes())
			if near:
				level.tap_hole(int(String(near)))
		RoofLevel.Phase.EXPLORE:
			var boxes: Dictionary[StringName, AABB] = {}
			for joint in roof.clips.size():
				if level.clips.clipped[joint]:
					boxes[StringName(str(joint))] = _box_of(roof.clips[joint])
			var near := Picker.pick(camera, at, Transform3D.IDENTITY, boxes)
			if near:
				level.pull_clip(int(String(near)))
		RoofLevel.Phase.ASK:
			level.trace(_piece_under(at))


func wants_stroke(at: Vector2) -> bool:
	return level.phase == RoofLevel.Phase.NOTCH and not level.job.is_cut and _on_rafter(at).x < INF


## The notch follows the finger from where it was, so the finger never covers it.
func stroke_started(at: Vector2) -> void:
	_stroke_from = _on_rafter(at)
	_notch_from = Vector2(level.job.offset, level.job.depth)


func stroke_moved(at: Vector2) -> void:
	var now := _on_rafter(at, 1000.0)
	if now.x < INF:
		var moved := now - _stroke_from
		level.move_notch(_notch_from.x + moved.x, _notch_from.y + moved.y)


func test() -> void:
	if not _waiting:
		level.act()


func next() -> void:
	if _waiting:
		return
	if level.phase == RoofLevel.Phase.DONE:
		finish(
			{
				"notch_depth": level.job.depth,
				"clip_nails": mini(level.clips.upper, level.clips.lower),
			}
		)
	else:
		level.move_on()


func rewind() -> void:
	if not _waiting:
		level.rewind()


func _on_happened(what: RoofLevel.Happening) -> void:
	match what:
		RoofLevel.Happening.CUT:
			sounds.play(&"split")
			roof.set_notch(level.job.offset, level.job.depth)
			_lift_first()
		RoofLevel.Happening.TRIED:
			_drop_rafters(1)
		RoofLevel.Happening.NEW_BOARD:
			sounds.play(&"place")
			_hold_first()
		RoofLevel.Happening.SHEETED:
			sounds.play(&"roof")
			_build(roof.show_sheets)
		RoofLevel.Happening.NAILED:
			sounds.play(&"gun")
		RoofLevel.Happening.PULLED:
			sounds.play(&"pull")
		RoofLevel.Happening.UNDONE:
			sounds.play(&"rewind")
			_put_roof_back()
		RoofLevel.Happening.STORM:
			_blow()
		RoofLevel.Happening.TRACED:
			sounds.play(&"right", 1.0 + 0.12 * level.traced)
		RoofLevel.Happening.WRONG:
			sounds.play(&"wrong")
		RoofLevel.Happening.GOAL:
			if level.phase == RoofLevel.Phase.DONE:
				sounds.play(&"passed")
		RoofLevel.Happening.MOVED_ON:
			_show_phase()


func _show_phase() -> void:
	_put_roof_back()
	match level.phase:
		RoofLevel.Phase.RAFTERS:
			for index in roof.rafters.size():
				roof.rafters[index].visible = true
			_build(roof.show_rafters.bind(1))
			_drop_rafters(roof.rafters.size())
			camera.go_to(ROOF_VIEW, 0.0, deg_to_rad(-32.0), 6.0, deg_to_rad(20.0))
		RoofLevel.Phase.CLIP:
			sounds.play(&"place")
			roof.clips[FIRST_CLIP].visible = true
			var corner := roof.clip_corner(FIRST_CLIP).origin
			var spot := corner + Vector3(0.02, 0.0, 0.0)
			camera.go_to(spot, 0.0, deg_to_rad(42.0), 0.62, deg_to_rad(-2.0))
		RoofLevel.Phase.CLIPPED:
			sounds.play(&"hammer")
			camera.go_to(ROOF_VIEW, 0.0, deg_to_rad(28.0), 5.6, deg_to_rad(8.0))
		RoofLevel.Phase.ASK:
			sounds.play(&"goal")
			camera.go_to(Vector3(0.2, 1.6, 0.0), 0.0, deg_to_rad(30.0), 4.2, deg_to_rad(4.0))


## Hold the first rafter over the walls, ready to mark.
func _hold_first() -> void:
	roof.set_notch(0.0, 0.0)
	for index in roof.rafters.size():
		roof.reset(index)
		roof.rafters[index].visible = index == 0
	roof.show_rafters(1.0)
	roof.show_sheets(0.0)
	for sheet in roof.sheets:
		sheet.visible = false
	_lift_first()
	var upright := camera.keep_aspect == Camera3D.KEEP_WIDTH
	camera.go_to(
		Vector3(-1.2, 2.56, -0.08), -PI / 2.0, 0.0, 1.15 if upright else 0.95, deg_to_rad(3.0)
	)


func _lift_first() -> void:
	roof.rafters[0].transform = _held()


func _held() -> Transform3D:
	return RafterShape.resting(roof.x_of(0), 0.0, HELD)


func _drop_rafters(count: int) -> void:
	_waiting = true
	var fit := level.job.fit()
	var last: Tween
	for index in count:
		roof.reset(index)
		roof.rafters[index].transform = roof.rafters[index].transform.translated(
			Vector3(0, HELD * INCH, 0)
		)
		last = roof.settle(index, fit, 0.3 + 0.12 * index)
	last.tween_callback(
		func() -> void:
			_waiting = false
			sounds.play(&"roof" if fit == RafterJob.Fit.SITS else &"creak")
			_refresh()
	)


## Turn a drawing into wood.
func _build(show: Callable) -> void:
	# Bound arguments come last, which is where show_rafters takes its first index.
	create_tween().tween_method(show, 0.0, 1.0, 1.0 / Blueprint.BUILD_SPEED)


func _blow() -> void:
	_waiting = true
	sounds.play(&"wind")
	_wind.rotation.y = PI / 2.0
	_wind.blow(STORM)
	_storming = create_tween()
	_storming.tween_method(_rattle, 0.0, 1.0, STORM * 0.5)
	var steps := level.clips.storm()
	for failed in steps:
		_storming.tween_callback(_let_go.bind(failed))
		_storming.tween_interval(0.22)
	if level.lifted:
		_storming.tween_callback(sounds.play.bind(&"creak"))
		(
			_storming
			. tween_property(roof.lid, "transform", _blown_off(), 1.1)
			. set_ease(Tween.EASE_IN)
			. set_trans(Tween.TRANS_QUAD)
		)
	else:
		_storming.tween_method(_rattle, 0.0, 1.0, STORM * 0.4)
	_storming.tween_callback(_end_storm)


func _rattle(along: float) -> void:
	roof.lid.position.y = absf(sin(along * 46.0)) * sin(along * PI) * 0.012


func _let_go(joints: PackedInt32Array) -> void:
	sounds.play(&"bend")
	for joint in joints:
		var clip := roof.clips[joint]
		if clip.visible:
			clip.rotation.z = 0.5
			clip.position.y += 0.04


## Turned up about its back edge, and carried away.
func _blown_off() -> Transform3D:
	var hinge := Vector3(0, OfficeSizes.BACK_TOP, -OfficeSizes.DEPTH) * INCH
	var turn := Transform3D(Basis(Vector3.RIGHT, -1.1), Vector3.ZERO)
	return (
		Transform3D(Basis.IDENTITY, hinge + Vector3(0, 0.5, -0.9)) * turn.translated_local(-hinge)
	)


func _end_storm() -> void:
	_waiting = false
	sounds.play(&"creak" if level.lifted else &"goal")
	_refresh()


func _put_roof_back() -> void:
	if _storming:
		_storming.kill()
	roof.lid.transform = Transform3D.IDENTITY
	for joint in roof.clips.size():
		roof.clips[joint].transform = roof.clip_corner(joint)


## Where a tap is on the held rafter, as inches along it and up from its bottom edge.
## X is INF when it misses by more than this many inches.
func _on_rafter(at: Vector2, slack := 7.0) -> Vector2:
	var into := _held().affine_inverse()
	var from := into * camera.project_ray_origin(at)
	var way := into.basis * camera.project_ray_normal(at)
	var hit: Variant = Plane(Vector3.RIGHT, 0.0).intersects_ray(from, way)
	if hit == null:
		return Vector2.INF
	var spot := Vector2(
		RafterShape.long() / 2.0 - (hit as Vector3).z / INCH,
		(hit as Vector3).y / INCH + RafterJob.TALL / 2.0
	)
	var board := Rect2(0, 0, RafterShape.long(), RafterJob.TALL)
	return spot if board.grow(slack).has_point(spot) else Vector2.INF


## The end of the front wall's top, and lines up from both of its faces to the rafter.
func _draw_guides() -> void:
	var x := (-OfficeSizes.WIDTH / 2.0 - 0.5) * INCH
	var half := OfficeSizes.WALL_THICK / 2.0
	var top := OfficeSizes.FRONT_TOP
	var points := PackedVector3Array()
	for z: float in [-half, half]:
		points.append(Vector3(x, (top - 8.0) * INCH, z * INCH))
		points.append(Vector3(x, (top + HELD + 2.0) * INCH, z * INCH))
	points.append(Vector3(x, top * INCH, -half * INCH))
	points.append(Vector3(x, top * INCH, half * INCH))
	_guides.add_child(Blueprint.lines(points, 0.0035))
	var label := Blueprint.words("top of\nthe wall", 0.045)
	label.position = Vector3(x, (top - 3.0) * INCH, 6.5 * INCH)
	label.rotation.y = -PI / 2.0
	_guides.add_child(label)
	# The sun never reaches this side of the office.
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(-2.2, 3.1, 0.4)
	lamp.omni_range = 3.5
	lamp.light_energy = 1.6
	lamp.light_color = Color("fff0da")
	_guides.add_child(lamp)


## The notch as a pencil drawing on the rafter, until it is cut.
func _draw_outline() -> void:
	for child in _outline.get_children():
		child.queue_free()
	if level.phase != RoofLevel.Phase.NOTCH or level.job.is_cut:
		return
	var depth := maxf(level.job.depth, RafterJob.STEP)
	var corners := RafterShape.notch(RafterShape.true_spot() + level.job.offset, depth)
	var points := PackedVector3Array()
	for index in 3:
		for corner: Vector2 in [corners[index], corners[(index + 1) % 3]]:
			var spot := RafterShape.local(corner.x, corner.y)
			points.append(_held() * (spot - Vector3(0.85 * INCH, 0, 0)))
	var lines := Blueprint.lines(points, 0.006)
	(lines.multimesh.mesh as BoxMesh).material = Blueprint.ink(Color.WHITE)
	_outline.add_child(lines)


func _hole_boxes() -> Dictionary[StringName, AABB]:
	var boxes: Dictionary[StringName, AABB] = {}
	for index in RoofClips.HOLES * 2:
		if not index in level.holes:
			var size := Vector3.ONE * 0.5 * INCH
			boxes[StringName(str(index))] = AABB(roof.hole(FIRST_CLIP, index) - size / 2.0, size)
	return boxes


func _draw_holes() -> void:
	for child in _holes.get_children():
		child.queue_free()
	if level.phase != RoofLevel.Phase.CLIP:
		return
	for index in RoofClips.HOLES * 2:
		var dot := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = (0.24 if index in level.holes else 0.17) * INCH
		ball.height = ball.radius * 2.0
		ball.radial_segments = 10
		ball.rings = 5
		dot.mesh = ball
		dot.position = roof.hole(FIRST_CLIP, index)
		dot.material_override = Blueprint.ink(NAIL if index in level.holes else HOLE)
		_holes.add_child(dot)


func _box_of(node: MeshInstance3D) -> AABB:
	return node.transform * node.mesh.get_aabb()


## The inspector's pieces, as boxes in front of the office.
func _piece_boxes() -> Dictionary[StringName, AABB]:
	var boxes: Dictionary[StringName, AABB] = {}
	var half := OfficeSizes.WIDTH / 2.0
	var top := OfficeSizes.FRONT_TOP
	for index in roof.rafters.size():
		var tip := roof.home_of(index) * RafterShape.local(0.0, RafterJob.TALL / 2.0)
		var size := Vector3(1.6, RafterJob.TALL, 8.0) * INCH
		boxes[StringName("rafter_%d" % index)] = AABB(tip - size / 2.0, size)
		boxes[StringName("clip_%d" % index)] = _box_of(roof.clips[index])
	boxes[&"plate"] = _slab(Vector3(-half, top - 3.0, 1.0), Vector3(half * 2.0, 3.0, 1.5))
	for x in WallPlan.front().rafter_spots:
		if x < 24.0 or x > 72.0:
			boxes[StringName("stud_%d" % int(x))] = _slab(
				Vector3(x - half - 0.75, 1.5, 1.0), Vector3(1.5, top - 4.5, 1.5)
			)
	boxes[&"floor"] = _slab(Vector3(-half, -6.0, 1.0), Vector3(half * 2.0, 6.5, 3.5))
	return boxes


func _piece_under(at: Vector2) -> StringName:
	var hit := Picker.pick(camera, at, Transform3D.IDENTITY, _piece_boxes())
	return StringName(String(hit).get_slice("_", 0))


static func _slab(at: Vector3, size: Vector3) -> AABB:
	return AABB(at * INCH, size * INCH)


## Color the pieces traced so far, and draw the hidden ones as if the panels were glass.
func _draw_trace() -> void:
	for child in _marks.get_children():
		child.queue_free()
	if level.phase < RoofLevel.Phase.ASK:
		return
	var found := RoofLevel.CHAIN.slice(0, level.traced)
	var boxes := _piece_boxes()
	for id in boxes:
		var kind := StringName(String(id).get_slice("_", 0))
		var box := MeshInstance3D.new()
		var shape := BoxMesh.new()
		shape.size = boxes[id].size + Vector3.ONE * 0.004
		box.mesh = shape
		box.position = boxes[id].get_center()
		var material := Blueprint.lumber(shape.size, 0.0, LumberMesh.SEE_THROUGH)
		material.set_shader_parameter(&"mark", TRACED)
		material.set_shader_parameter(&"mark_amount", 0.9 if kind in found else 0.0)
		box.material_override = material
		box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_marks.add_child(box)


func _refresh() -> void:
	_guides.visible = level.phase == RoofLevel.Phase.NOTCH
	_draw_outline()
	_draw_holes()
	_draw_trace()
	for sheet in roof.sheets:
		sheet.visible = level.phase >= RoofLevel.Phase.RAFTERS and level.job.holds()
	for joint in roof.clips.size():
		var first := level.phase == RoofLevel.Phase.CLIP and joint == FIRST_CLIP
		roof.clips[joint].visible = level.clips.clipped[joint] or first
	if _waiting:
		hud.wait_with(
			"Here it comes." if level.phase >= RoofLevel.Phase.SHEETS else "Down it goes."
		)
		return
	hud.set_message(RoofText.message(level))
	hud.set_goals(RoofText.goals(level))
	hud.set_main(RoofText.main_button(level))
	hud.set_next(RoofText.next_button(level))
	var rewinds := level.phase in [RoofLevel.Phase.CLIP, RoofLevel.Phase.EXPLORE]
	hud.set_rewind(rewinds, level.can_rewind())
	hud.set_notes(RoofText.notes(level), "What the roof teaches you gets written down here.")
