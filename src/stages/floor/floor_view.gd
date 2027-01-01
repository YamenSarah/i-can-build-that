class_name FloorView
extends Node3D
## Shows a FloorLevel in 3D. It only reads the level and never changes it.

signal test_over
## The walker just put a foot down on a bad spot.
signal complained
signal sheet_landed

const INCH := Blueprint.INCH
const SEE_THROUGH := preload("res://shaders/lumber_see_through.gdshader")
const FOAM := Color("c9708c")
const GLUE := Color("efe3b4")
const STEEL := Color("e8eef5")
const BAD := Color("d8372b")
const COLD := Color("bfe4ff")
## Inches a sound floor dips under someone. Bigger than real, so that it shows.
const DIP := 0.25
const WALK_SECONDS := 5.0
const SNOW_SECONDS := 2.2
const BENDS := 33

var boxes: Dictionary[StringName, AABB] = {}
var nailing: NailingView
var flow: FloorFlow
## Where the walker is, in inches from the middle of the floor. INF when nobody is there.
var walker_x := INF

var _level: FloorLevel
var _pieces: Dictionary[StringName, MeshInstance3D] = {}
var _shown: Dictionary[StringName, float] = {}
var _sheets: Array[MeshInstance3D] = []
var _glue := MultiMeshInstance3D.new()
var _screws := MultiMeshInstance3D.new()
var _marks := Node3D.new()
var _nailing_job: NailJob
var _nail_frame := Node3D.new()
var _walker := PersonView.new(Color("8fc1ee"), Color.WHITE)
var _weather := FallingWeather.new()
var _drill := FloorTools.drill()
var _gun := FloorTools.caulk_gun()
var _ring := MeshInstance3D.new()
var _ring_ink := Blueprint.ink(Color.WHITE)
var _cold := Node3D.new()
var _words := Blueprint.words("creak!", 0.16)
var _offered: Array[StringName] = []
var _test: Tween
var _laying: Tween
var _flowing := false
var _looking_under := false
var _time := 0.0
var _last_step := 0


func _init(level: FloorLevel) -> void:
	name = "Floor"
	_level = level
	var plan := level.plan
	for index in 2:
		_add_piece(StringName("rim_%d" % index), plan.rim_size(), plan.rim_at(index), true)
	for index in level.joists.size():
		_add_piece(StringName("joist_%d" % index), plan.joist_size(), plan.joist_at(index), false)
	for index in level.foam.size():
		var bay := plan.bay(index)
		var size := Vector3(bay.size.x - 0.3, FloorPlan.FOAM_THICK, bay.size.y - 0.3)
		var top := FloorPlan.JOIST_TOP - 0.2
		var at := Vector3(bay.get_center().x, top - size.y / 2.0, bay.get_center().y)
		var id := StringName("foam_%d" % index)
		_add_piece(id, size, at, false)
		_pieces[id].material_override = Blueprint.painted(size * INCH, FOAM)
		Blueprint.show_built(_pieces[id], 0.0)
	for sheet in plan.sheets():
		var node := sheet_piece(sheet)
		_sheets.append(node)
		add_child(node)
	_set_up_batch(_glue, GLUE, Vector3(0.7, 0.35, 1.0))
	_set_up_batch(_screws, STEEL, Vector3.ONE)
	flow = FloorFlow.new(plan)
	_words.modulate = Color("ffd9a8")
	_words.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_words.no_depth_test = true
	_build_ring()
	for node: Node3D in [_marks, _nail_frame, _walker, _weather, _drill, _gun, _cold, _words, flow]:
		node.visible = false
		add_child(node)
	_mark_sheet()


## One floor sheet, with its flakes on top. It can bend along X.
static func sheet_piece(sheet: Rect2) -> MeshInstance3D:
	var size := Vector3(sheet.size.x, FloorPlan.SHEET_THICK, sheet.size.y - 0.12)
	var at := Vector3(sheet.get_center().x, -FloorPlan.SHEET_THICK / 2.0, sheet.get_center().y)
	var node := Blueprint.piece(size, at)
	(node.mesh as BoxMesh).subdivide_width = 47
	var material := node.material_override as ShaderMaterial
	material.set_shader_parameter(&"flaky", 1.0)
	material.set_shader_parameter(&"flakes", Blueprint.FLAKES)
	material.set_shader_parameter(&"wall_half", sheet.size.x / 2.0 * INCH)
	return node


## Ask for taps on these pieces.
func offer(ids: Array[StringName]) -> void:
	_offered = ids


func is_built(id: StringName) -> bool:
	return _goal(id) > 0.0


## Bring everything in line with the level.
func sync() -> void:
	var step := _level.step
	var covered := step >= FloorLevel.Step.TESTING
	_sheets[0].visible = step >= FloorLevel.Step.SCREW
	_sheets[1].visible = covered
	_marks.visible = step == FloorLevel.Step.SCREW
	_draw_glue()
	_draw_screws()
	if step != FloorLevel.Step.TESTING and step != FloorLevel.Step.FAILED:
		_stop_test()
	_nail_frame.visible = step == FloorLevel.Step.NAIL
	if step == FloorLevel.Step.NAIL:
		if not nailing or _nailing_job != _level.nails:
			_set_up_nailing()
		nailing.sync()
	if step != FloorLevel.Step.GLUE:
		_gun.visible = false
	_see_through(_flowing or (covered and (_looking_under or _level.joists.has(false))))


## Turn the sheets to glass, so the joists under them can be picked.
func look_under(on: bool) -> void:
	_looking_under = on


func show_flow(on: bool) -> void:
	_flowing = on
	sync()


## Drop the first sheet onto the glue.
func lay_first_sheet() -> void:
	_lay([_sheets[0]])


func lay_second_sheet() -> void:
	_lay([_sheets[1]])


## Where a tap meets a flat level surface this many inches up, seen from above, or INF.
func point_at(camera: Camera3D, at: Vector2, height: float) -> Vector2:
	var into := global_transform.affine_inverse()
	var from := into * camera.project_ray_origin(at)
	var along := into.basis * camera.project_ray_normal(at)
	var hit: Variant = Plane(Vector3.UP, height * INCH).intersects_ray(from, along)
	if hit == null:
		return Vector2.INF
	return Vector2((hit as Vector3).x, (hit as Vector3).z) / INCH


func hold_gun(at: Vector2) -> void:
	_gun.visible = at != Vector2.INF
	if _gun.visible:
		_gun.position = Vector3(at.x, FloorPlan.JOIST_TOP + 0.3, at.y) * INCH


## Snow for a winter, then someone walks across from left to right.
func play_test(first_time: bool) -> void:
	_stop_test()
	_last_step = 0
	var half := _level.plan.width / 2.0 - 10.0
	_test = create_tween()
	if first_time:
		_test.tween_interval(0.9)
		_test.tween_callback(_weather.snow.bind(SNOW_SECONDS + 1.0))
		_test.tween_interval(SNOW_SECONDS)
	if _level.fault == FloorLevel.Fault.COLD:
		_test.tween_callback(_show_cold)
	_test.tween_method(_walk_to, -half, half, WALK_SECONDS)
	_test.tween_interval(0.4)
	_test.tween_callback(test_over.emit)


func _walk_to(x: float) -> void:
	walker_x = x
	_walker.visible = true
	var dip := _dip_at(x)
	_walker.stand_at(Vector3(x * INCH, -dip * INCH, _level.plan.middle() * INCH), PI / 2.0)
	# A little bob with every step.
	var stride := (x + _level.plan.width / 2.0) / 9.0
	_walker.position.y += absf(sin(stride * PI)) * 0.03
	_bend_sheets(x, dip)
	_twist_joists(x)
	if int(stride) != _last_step:
		_last_step = int(stride)
		_put_foot_down(x)


func _put_foot_down(x: float) -> void:
	var bad := false
	match _level.fault:
		FloorLevel.Fault.CREAKS:
			bad = _last_step % 2 == 0
			_words.text = "creak!"
		FloorLevel.Fault.BOUNCES:
			bad = _level.dips[_bay_at(x)] > 1.5
			_words.text = "whoa!"
		FloorLevel.Fault.LOOSE:
			bad = _last_step % 2 == 0
			_words.text = "wobble!"
		FloorLevel.Fault.COLD:
			bad = not _level.foam[_bay_at(x)]
			_words.text = "brrr!"
	_words.visible = bad
	if bad:
		_words.position = _walker.position + Vector3(0.0, 1.85, 0.0)
		complained.emit()


## How far the floor is down under someone here, in inches.
func _dip_at(x: float) -> float:
	var dip := DIP * _level.dips[_bay_at(x)] * _along_gap(x)
	if _level.fault == FloorLevel.Fault.LOOSE:
		dip += 0.5
	return dip


func _bay_at(x: float) -> int:
	return clampi(int((x + _level.plan.width / 2.0) / FloorPlan.SPACING), 0, _level.foam.size() - 1)


## 0 over a joist and 1 halfway between two of them.
func _along_gap(x: float) -> float:
	var gap := _gap_around(x)
	return sin(clampf((x - gap.x) / maxf(gap.y - gap.x, 0.1), 0.0, 1.0) * PI)


## The joists on either side of this point.
func _gap_around(x: float) -> Vector2:
	var xs := _level.plan.joist_xs()
	var gap := Vector2(-_level.plan.width / 2.0, _level.plan.width / 2.0)
	for index in xs.size():
		if _level.joists[index]:
			if xs[index] <= x:
				gap.x = xs[index]
			else:
				gap.y = minf(gap.y, xs[index])
	return gap


func _bend_sheets(x: float, dip: float) -> void:
	var gap := _gap_around(x)
	var curve := PackedFloat32Array()
	for index in BENDS:
		var at := lerpf(-0.5, 0.5, index / float(BENDS - 1)) * _level.plan.width
		var inside := clampf((at - gap.x) / maxf(gap.y - gap.x, 0.1), 0.0, 1.0)
		curve.append(dip * sin(inside * PI))
	for sheet in _sheets:
		var material := sheet.material_override as ShaderMaterial
		material.set_shader_parameter(&"bend", curve)
		material.set_shader_parameter(&"bend_scale", INCH)


## Joists held by too few nails roll over as the weight crosses them.
func _twist_joists(x: float) -> void:
	if _level.fault != FloorLevel.Fault.LOOSE:
		return
	var xs := _level.plan.joist_xs()
	for index in xs.size():
		var off := x - xs[index]
		var roll := clampf(off / 8.0, -1.0, 1.0) * maxf(0.0, 1.0 - absf(off) / 22.0)
		_pieces[StringName("joist_%d" % index)].rotation.z = -roll * 0.28


func _stop_test() -> void:
	if _test:
		_test.kill()
		_test = null
	_weather.stop()
	_words.visible = false
	_cold.visible = false
	_walker.visible = false
	walker_x = INF
	for index in _level.joists.size():
		_pieces[StringName("joist_%d" % index)].rotation.z = 0.0
	for sheet in _sheets:
		(sheet.material_override as ShaderMaterial).set_shader_parameter(&"bend_scale", 0.0)


## Cold air coming up through the gaps nobody filled.
func _show_cold() -> void:
	for child in _cold.get_children():
		child.queue_free()
	_cold.visible = true
	for index in _level.foam.size():
		if _level.foam[index]:
			continue
		var bay := _level.plan.bay(index)
		var frost := Blueprint.piece(
			Vector3(bay.size.x, 0.1, bay.size.y - 4.0),
			Vector3(bay.get_center().x, 0.1, bay.get_center().y)
		)
		var ink := Blueprint.ink(Color(COLD, 0.5))
		ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		frost.material_override = ink
		frost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_cold.add_child(frost)


func _lay(sheets: Array[MeshInstance3D]) -> void:
	if _laying:
		_laying.kill()
	_laying = create_tween()
	for sheet in sheets:
		var rest := -FloorPlan.SHEET_THICK / 2.0 * INCH
		sheet.position.y = rest + 0.7
		_laying.tween_property(sheet, "position:y", rest, 0.45).set_ease(Tween.EASE_IN).set_trans(
			Tween.TRANS_QUAD
		)
	_laying.tween_callback(sheet_landed.emit)


func _process(delta: float) -> void:
	_time += delta
	for id in _pieces:
		var goal := _goal(id)
		if _shown[id] != goal:
			_shown[id] = move_toward(_shown[id], goal, delta * Blueprint.BUILD_SPEED)
			Blueprint.show_built(_pieces[id], _shown[id])
		var open := id in _offered
		# Foam is only drawn on the plan while it is being offered, so the joists stay clear.
		_pieces[id].visible = _shown[id] > 0.0 or open or String(id).begins_with("joist")
		var glow := 0.16 + 0.10 * sin(_time * 4.0) if open else 0.0
		(_pieces[id].material_override as ShaderMaterial).set_shader_parameter(&"beckon", glow)
	_follow_drill()
	flow.visible = _flowing and _level.step >= FloorLevel.Step.TESTING
	if flow.visible:
		_walker.visible = true
		var at := walker_x
		if at == INF:
			at = 40.0 * sin(_time * 0.45)
			_walker.stand_at(Vector3(at, 0, _level.plan.middle()) * INCH, PI / 2.0)
		flow.show_weight(Vector2(at, _level.plan.middle()), _standing())


func _standing() -> Array[float]:
	var found: Array[float] = []
	var xs := _level.plan.joist_xs()
	for index in xs.size():
		if _level.joists[index]:
			found.append(xs[index])
	return found


## Keep the drill on the screw being driven, with a ring that closes as the head goes flush.
func _follow_drill() -> void:
	var screw: ScrewJob.Screw = _level.screws.driving if _level.screws else null
	_drill.visible = screw != null
	_ring.visible = screw != null
	if not screw:
		return
	var up := maxf(0.0, 1.0 - screw.depth) * 2.0
	_drill.position = Vector3(screw.at.x, up, screw.at.y) * INCH
	_drill.rotation.y = 0.6
	var size := 1.0 + 3.0 * maxf(0.0, 1.0 - screw.depth)
	_ring.scale = Vector3(size, 1.0, size)
	_ring.position = Vector3(screw.at.x, 0.12, screw.at.y) * INCH
	if screw.depth > ScrewJob.DEEPEST:
		_ring_ink.albedo_color = Color(1.0, 0.35, 0.28)
	elif screw.depth >= ScrewJob.SHALLOWEST:
		_ring_ink.albedo_color = Color(0.35, 0.95, 0.5)
	else:
		_ring_ink.albedo_color = Color.WHITE
	_draw_screws()


func _goal(id: StringName) -> float:
	var words := String(id).split("_")
	var index := int(words[1])
	match words[0]:
		"joist":
			return 1.0 if _level.joists[index] else 0.0
		"foam":
			return 1.0 if _level.foam[index] else 0.0
	return 1.0


func _add_piece(id: StringName, size: Vector3, at: Vector3, built: bool) -> void:
	var node := Blueprint.piece(size, at, built)
	add_child(node)
	_pieces[id] = node
	_shown[id] = 1.0 if built else 0.0
	boxes[id] = AABB((at - size / 2.0) * INCH, size * INCH)


func _see_through(on: bool) -> void:
	for sheet in _sheets:
		var material := sheet.material_override as ShaderMaterial
		material.shader = SEE_THROUGH if on else Blueprint.SOLID
	for index in _level.foam.size():
		var material := _pieces[StringName("foam_%d" % index)].material_override as ShaderMaterial
		material.shader = (
			SEE_THROUGH if on and _level.step >= FloorLevel.Step.TESTING else Blueprint.SOLID
		)


func _set_up_batch(node: MultiMeshInstance3D, color: Color, size: Vector3) -> void:
	node.multimesh = MultiMesh.new()
	node.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	if node == _screws:
		# Screws that hold nothing stand out.
		node.multimesh.use_colors = true
		var head := CylinderMesh.new()
		head.top_radius = 0.55 * INCH
		head.bottom_radius = 0.40 * INCH
		head.height = INCH
		head.radial_segments = 10
		head.rings = 0
		node.multimesh.mesh = head
	else:
		var box := BoxMesh.new()
		box.size = size * INCH
		node.multimesh.mesh = box
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.vertex_color_use_as_albedo = node == _screws
	material.roughness = 0.4
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _draw_glue() -> void:
	var glue := _level.glue
	var spots: Array[Vector2] = []
	if _level.step == FloorLevel.Step.GLUE:
		for joist in glue.joists:
			for piece in GlueRun.PIECES:
				if glue.has_piece(joist, piece):
					spots.append(glue.middle_of(joist, piece))
	var long := glue.sheet.size.y / GlueRun.PIECES + 0.1
	_glue.multimesh.instance_count = spots.size()
	for index in spots.size():
		var at := Vector3(spots[index].x, FloorPlan.JOIST_TOP + 0.15, spots[index].y) * INCH
		_glue.multimesh.set_instance_transform(
			index, Transform3D(Basis().scaled(Vector3(1, 1, long)), at)
		)


## The player's screws, and the crew's copies of them once the whole floor is down.
func _draw_screws() -> void:
	var heads: Array[Vector3] = []
	var bad := 0
	if _level.screws and _level.step >= FloorLevel.Step.SCREW:
		for screw in _level.screws.screws:
			if screw != _level.screws.driving and not screw.holds():
				bad |= 1 << heads.size()
			var above := clampf((1.0 - screw.depth) * 2.0, -0.05, 2.0)
			heads.append(Vector3(screw.at.x, above, screw.at.y))
		if _level.step >= FloorLevel.Step.TESTING:
			heads.append_array(_crew_screws())
	_screws.multimesh.instance_count = heads.size()
	for index in heads.size():
		var above := heads[index].y + 0.05
		var at := Vector3(heads[index].x, above / 2.0, heads[index].z) * INCH
		var tall := Basis().scaled(Vector3(1.0, maxf(above, 0.05), 1.0))
		_screws.multimesh.set_instance_transform(index, Transform3D(tall, at))
		var is_bad := index < 60 and bad & (1 << index)
		_screws.multimesh.set_instance_color(index, BAD if is_bad else Color.WHITE)


func _crew_screws() -> Array[Vector3]:
	var heads: Array[Vector3] = []
	var best := _level.screws.best_joist()
	for sheet in _level.plan.sheets():
		for index in _level.screws.joists.size():
			if index == best and sheet == _level.screws.sheet:
				continue
			for inches in _level.screw_pattern():
				if inches < sheet.size.y:
					heads.append(Vector3(_level.screws.joists[index], 0.0, sheet.end.y - inches))
	return heads


## Dashed lines over the joists, with a cross line every foot, the way a chalk line and a tape
## measure would leave them.
func _mark_sheet() -> void:
	var dashes := PackedVector3Array()
	var sheet := _level.plan.sheets()[0]
	for x in _level.plan.joist_xs():
		for dash in 12:
			var z := sheet.end.y - 0.6 - dash * 4.0
			dashes.append_array([Vector3(x, 0.05, z) * INCH, Vector3(x, 0.05, z - 2.4) * INCH])
		for foot in 4:
			var z := sheet.end.y - 6.0 - foot * 12.0
			dashes.append_array(
				[Vector3(x - 1.4, 0.05, z) * INCH, Vector3(x + 1.4, 0.05, z) * INCH]
			)
	var lines := Blueprint.lines(dashes, 0.005)
	(lines.multimesh.mesh as BoxMesh).material = Blueprint.ink(Color("1d3d68"))
	_marks.add_child(lines)


func _build_ring() -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = 0.75 * INCH
	torus.outer_radius = 1.05 * INCH
	torus.rings = 32
	torus.ring_segments = 6
	_ring.mesh = torus
	_ring.material_override = _ring_ink
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.visible = false
	add_child(_ring)


## The nailing view works on a flat plate, so turn its plate to be the face of the front board.
func _set_up_nailing() -> void:
	if nailing:
		nailing.queue_free()
	var face := WallPlan.new()
	face.width = _level.plan.width
	face.stud_top = -WallPlan.LUMBER * 2.0
	nailing = NailingView.new(face, _level.nails)
	_nailing_job = _level.nails
	_nail_frame.add_child(nailing)
	_nail_frame.rotation.x = PI / 2.0
	_nail_frame.position = (
		Vector3(0, FloorPlan.JOIST_TOP - FloorPlan.JOIST_TALL / 2.0, _level.plan.front) * INCH
	)
