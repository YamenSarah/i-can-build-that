class_name BenchView
extends Node3D
## The workbench and the toolbox in 3D. Zero is the ground under the middle of the bench.

signal toolbox_landed

const INCH := Blueprint.INCH
const SEE_THROUGH := preload("res://shaders/lumber_see_through.gdshader")
const FLOW := preload("res://shaders/flow.gdshader")
const LONG := 48.0
const DEEP := 22.0
const LEG_TOP := 32.5
const LEG_X := 19.0
const SHELF_Y := 9.0
const TOP_THICK := 1.5
const TOOLBOX := Vector3(22.0, 10.0, 11.0)
const TOOLBOX_RED := Color("a8322a")
const STEEL := Color("c9d0d6")
const NO_WAY_DOWN := Color(1.0, 0.62, 0.55)

var job: BenchJob

var _pieces: Dictionary[StringName, Node3D] = {}
## Every board on its own, so a tap between the legs reaches what is behind them.
var _boards: Dictionary[StringName, Array] = {}
## How much of each piece is real, from 0 for a drawing to 1.
var _built: Dictionary[StringName, float] = {}
var _toolbox := Node3D.new()
var _toolbox_built := 0.0
var _weight := Node3D.new()
var _weight_on := false
var _was_fallen := false
var _move: Tween
## Pieces on their way out, so a quick rewind can stop them.
var _pulls: Dictionary[StringName, Tween] = {}
var _time := 0.0


func _init(bench_job: BenchJob) -> void:
	name = "Bench"
	job = bench_job
	for side: Array in [[BenchJob.LEFT_LEGS, -LEG_X], [BenchJob.RIGHT_LEGS, LEG_X]]:
		var x: float = side[1]
		for z: float in [-DEEP / 2.0 + 2.5, DEEP / 2.0 - 2.5]:
			_add(side[0], Vector3(3.5, LEG_TOP, 1.5), Vector3(x, LEG_TOP / 2.0, z))
		# Rails join each pair, under the top and under the shelf.
		for y: float in [LEG_TOP - 1.75, SHELF_Y - 1.75]:
			_add(side[0], Vector3(1.5, 3.5, DEEP - 6.5), Vector3(x, y, 0))
	for index in 4:
		var z := (index - 1.5) * DEEP / 4.0
		var board := Vector3(LONG, TOP_THICK, DEEP / 4.0 - 0.1)
		_add(BenchJob.TOP, board, Vector3(0, LEG_TOP + TOP_THICK / 2.0, z))
	for index in 2:
		var board := Vector3(LEG_X * 2.0 + 3.5, 0.75, 7.0)
		_add(BenchJob.SHELF, board, Vector3(0, SHELF_Y + 0.375, (index - 0.5) * 7.2))
	_make_toolbox()
	_weight.name = "Weight"
	add_child(_weight)


func _ready() -> void:
	sync()


## Catch up with the rules: what is built, and whether it all came down.
func sync() -> void:
	for id in _pieces:
		if id in job.built:
			_put_back(id)
		elif job.step >= BenchJob.Step.PULL and _pieces[id].visible and not _pulls.has(id):
			_pull_out(id)
	if job.has_fallen() != _was_fallen:
		_was_fallen = job.has_fallen()
		_settle(_was_fallen)
	_draw_weight()


## The piece under a tap, out of these, or an empty name.
func pick(camera: Camera3D, at: Vector2, ids: Array[StringName]) -> StringName:
	var boxes: Dictionary[StringName, AABB] = {}
	for id in ids:
		for index in _boards[id].size():
			boxes[StringName("%s/%d" % [id, index])] = _boards[id][index]
	return StringName(String(Picker.pick(camera, at, global_transform, boxes)).get_slice("/", 0))


func set_weight_view(on: bool) -> void:
	_weight_on = on
	for piece: Node3D in _pieces.values():
		for node: MeshInstance3D in piece.get_children():
			(node.material_override as ShaderMaterial).shader = (
				SEE_THROUGH if on else Blueprint.SOLID
			)
	_draw_weight()


func drop_toolbox() -> void:
	_toolbox.visible = true
	var home := _toolbox_home()
	_toolbox.transform = home.translated(Vector3(0, 0.55, 0))
	var tween := create_tween()
	tween.tween_method(_show_toolbox, 0.0, 1.0, 0.45)
	tween.tween_property(_toolbox, "transform", home, 0.28).set_ease(Tween.EASE_IN).set_trans(
		Tween.TRANS_QUAD
	)
	tween.tween_callback(toolbox_landed.emit)


func _process(delta: float) -> void:
	_time += delta
	var spots := job.spots()
	for id in _pieces:
		var target := 1.0 if id in job.built else 0.0
		if _pieces[id].visible and _built[id] < target:
			_show_built(id, move_toward(_built[id], target, delta * Blueprint.BUILD_SPEED))
		var beckon := 0.28 + 0.18 * sin(_time * 4.0) if id in spots else 0.0
		for node: MeshInstance3D in _pieces[id].get_children():
			(node.material_override as ShaderMaterial).set_shader_parameter(&"beckon", beckon)


func _add(id: StringName, size: Vector3, at: Vector3) -> void:
	if not _pieces.has(id):
		_pieces[id] = Node3D.new()
		_pieces[id].name = String(id)
		_built[id] = 0.0
		_boards[id] = []
		add_child(_pieces[id])
	_pieces[id].add_child(Blueprint.piece(size, at, false))
	_boards[id].append(AABB((at - size / 2.0) * INCH, size * INCH))


func _show_built(id: StringName, amount: float) -> void:
	_built[id] = amount
	for node: MeshInstance3D in _pieces[id].get_children():
		Blueprint.show_built(node, amount)


func _make_toolbox() -> void:
	_toolbox.name = "Toolbox"
	_toolbox.visible = false
	add_child(_toolbox)
	var body := Vector3(TOOLBOX.x, TOOLBOX.y * 0.66, TOOLBOX.z)
	var lid := Vector3(TOOLBOX.x + 0.6, TOOLBOX.y * 0.3, TOOLBOX.z + 0.6)
	_paint(body, Vector3(0, body.y / 2.0, 0), TOOLBOX_RED)
	_paint(lid, Vector3(0, body.y + lid.y / 2.0, 0), TOOLBOX_RED.darkened(0.12))
	for x: float in [-4.0, 4.0]:
		_paint(Vector3(0.9, 2.2, 0.9), Vector3(x, TOOLBOX.y + 0.9, 0), STEEL)
		_paint(Vector3(1.6, 2.4, 0.5), Vector3(x * 1.6, body.y, TOOLBOX.z / 2.0 + 0.4), STEEL)
	_paint(Vector3(9.4, 0.9, 1.1), Vector3(0, TOOLBOX.y + 2.2, 0), STEEL)


func _paint(size: Vector3, at: Vector3, color: Color) -> void:
	var node := Blueprint.piece(size, at, false)
	node.material_override = Blueprint.painted(size * INCH, color)
	_toolbox.add_child(node)


func _show_toolbox(amount: float) -> void:
	_toolbox_built = amount
	for node: MeshInstance3D in _toolbox.get_children():
		Blueprint.show_built(node, amount)


func _toolbox_home() -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(0, LEG_TOP + TOP_THICK, 0) * INCH)


## Slide a piece toward the player and rub it out. It is there again after a rewind.
func _pull_out(id: StringName) -> void:
	var piece := _pieces[id]
	var tween := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_pulls[id] = tween
	tween.tween_property(piece, "position:z", 0.6, 0.3)
	tween.parallel().tween_method(
		func(amount: float) -> void: _show_built(id, amount), 1.0, 0.0, 0.3
	)
	tween.tween_callback(piece.hide)


func _put_back(id: StringName) -> void:
	if _pulls.has(id):
		_pulls[id].kill()
		_pulls.erase(id)
		_pieces[id].position.z = 0.0
	_pieces[id].visible = true


## Let everything that lost its support fall, or put it all back.
func _settle(fallen: bool) -> void:
	if _move:
		_move.kill()
	_move = create_tween().set_parallel()
	if not fallen:
		_move.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		for id in _pieces:
			_move.tween_property(_pieces[id], "transform", Transform3D.IDENTITY, 0.45)
		_move.tween_property(_toolbox, "transform", _toolbox_home(), 0.45)
		return
	_move.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if job.pulled == BenchJob.TOP:
		var lands := SHELF_Y + 0.75 if BenchJob.SHELF in job.built else 0.0
		var spot := Transform3D(Basis(Vector3.BACK, 0.05), Vector3(0, lands, 0) * INCH)
		_move.tween_property(_toolbox, "transform", spot, 0.4)
		return
	# Everything tips toward the side that lost its legs, turning on the legs that are left.
	var side := -1.0 if job.pulled == BenchJob.LEFT_LEGS else 1.0
	var top_turn := asin(LEG_TOP / (LEG_X + LONG / 2.0))
	_move.tween_method(_tip.bind(BenchJob.TOP, LEG_TOP, side), 0.0, top_turn, 0.45)
	var shelf_turn := asin(SHELF_Y / (LEG_X * 2.0 + 1.75))
	_move.tween_method(_tip.bind(BenchJob.SHELF, SHELF_Y, side), 0.0, shelf_turn, 0.3)
	_move.tween_method(_slide_toolbox.bind(side, top_turn), 0.0, 1.0, 0.75)


func _tip(turn: float, id: StringName, height: float, side: float) -> void:
	_pieces[id].transform = _tipped(turn, height, side)


func _tipped(turn: float, height: float, side: float) -> Transform3D:
	var hinge := Vector3(-side * LEG_X, height, 0) * INCH
	var basis := Basis(Vector3.BACK, -side * turn)
	return Transform3D(basis, hinge - basis * hinge)


## The toolbox rides the top down, slides off its low end, and stops on the ground.
func _slide_toolbox(along: float, side: float, top_turn: float) -> void:
	var ride := minf(along / 0.6, 1.0)
	var on_top := _tipped(top_turn * ride, LEG_TOP, side) * _toolbox_home()
	on_top = on_top.translated_local(Vector3(side * 12.0 * ride * ride, 0, 0) * INCH)
	var ground := Transform3D(Basis(Vector3.UP, 0.25), Vector3(side * 38.0, 0, 3.0) * INCH)
	_toolbox.transform = on_top.interpolate_with(ground, smoothstep(0.55, 1.0, along))


func _draw_weight() -> void:
	for child in _weight.get_children():
		child.queue_free()
	if not _weight_on or not job.loaded:
		return
	if job.has_fallen():
		var at := Vector3(0, 46.0, 0)
		_label("%d lb with\nno way down" % roundi(BenchJob.TOOLBOX_POUNDS), at, NO_WAY_DOWN)
		return
	var middle := LEG_TOP + TOP_THICK / 2.0
	_flow(Vector3(0, LEG_TOP + TOP_THICK + 5.0, 0), Vector3(0, middle, 0), 0.03)
	for side: float in [-1.0, 1.0]:
		_flow(Vector3(0, middle, 0), Vector3(side * LEG_X, middle, 0), 0.02)
		for z: float in [-DEEP / 2.0 + 2.5, DEEP / 2.0 - 2.5]:
			_flow(Vector3(side * LEG_X, middle, 0), Vector3(side * LEG_X, middle, z), 0.014)
			_flow(Vector3(side * LEG_X, middle, z), Vector3(side * LEG_X, 0, z), 0.014)
		var pounds := job.carried_by(BenchJob.LEFT_LEGS if side < 0.0 else BenchJob.RIGHT_LEGS)
		_label("%d lb" % roundi(pounds), Vector3(side * (LEG_X + 7.0), 18.0, 9.0), Color("ffe699"))


## A line of pulses, in inches from one point to the next.
func _flow(from: Vector3, to: Vector3, thick: float) -> void:
	var path := (to - from) * INCH
	var line := MeshInstance3D.new()
	line.mesh = BoxMesh.new()
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = FLOW
	material.render_priority = 5
	material.set_shader_parameter(&"path_length", path.length())
	line.material_override = material
	# The flow shader pulses along Y, so Y points down the path.
	var down := path.normalized()
	var side := down.cross(Vector3.BACK if absf(down.z) < 0.9 else Vector3.UP).normalized()
	line.transform = Transform3D(
		Basis(side * thick, path, side.cross(down) * thick), from * INCH + path / 2.0
	)
	_weight.add_child(line)


func _label(text: String, at: Vector3, color: Color) -> void:
	var label := Label3D.new()
	label.text = text
	label.position = at * INCH
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 10
	label.outline_render_priority = 9
	label.font_size = 104
	label.pixel_size = 0.0009
	label.modulate = color
	label.outline_size = 22
	label.outline_modulate = Color(0.08, 0.1, 0.14, 0.95)
	_weight.add_child(label)
