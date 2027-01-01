class_name WallView
extends Node3D
## Shows a WallSite in 3D. It only reads the site and never changes it.

signal roof_landed
## The weight has just arrived on the wall as it is now.
signal weight_applied
signal glass_broke
signal gust_over

## The window cracks once the wood above it has come down this far, in inches.
const CRACK_AT := 3.0
const TRACED := Color(0.95, 0.40, 0.05)
const ASKED := Color(0.25, 0.62, 1.0)
const GUST_SECONDS := 2.4

var site: WallSite
## Null for the side wall, which sits under the front wall's roof.
var roof: RoofView
var window: WindowUnit
var weight := WeightView.new()
var spot_boxes: Dictionary[StringName, AABB] = {}

## Holds everything that moves with the wall when it is laid down or leans.
var frame := Node3D.new()

var _lumber: Dictionary[StringName, LumberMesh] = {}
var _spots := Node3D.new()
var _spot_materials: Array[ShaderMaterial] = []
var _asked_label := Label3D.new()
## Holds the window, which leans with the wall but is not laid down with it.
var _leaning := Node3D.new()
var _laid := false
## 0 is standing and 1 is flat on the ground.
var _tip := 0.0
var _lean := 0.0
var _tipping: Tween
var _gust: Tween
var _load_applied := false
var _see_through := false
var _asked: StringName
var _traced: Array[StringName] = []
var _time := 0.0


func _init(wall_site: WallSite, roof_view: RoofView = null) -> void:
	name = "Wall"
	site = wall_site
	roof = roof_view
	window = WindowUnit.new(site.plan)
	add_child(frame)
	add_child(_leaning)
	_leaning.add_child(window)
	for node: Node3D in [weight, _spots, _asked_label]:
		frame.add_child(node)
	if roof:
		add_child(roof)
		roof.landed.connect(roof_landed.emit)
	window.broke.connect(glass_broke.emit)
	weight.setup(self)
	weight.visible = false
	_asked_label.text = "?"
	_asked_label.font = Blueprint.LETTERING
	_asked_label.font_size = 200
	_asked_label.pixel_size = 0.0022
	_asked_label.outline_size = 40
	_asked_label.modulate = Color.WHITE
	_asked_label.outline_modulate = Blueprint.PAPER
	_asked_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_asked_label.no_depth_test = true
	_asked_label.visible = false
	sync(false)
	window.snap()
	if roof:
		roof.snap()


## Match the site: add new pieces, remove pulled ones, and set where things are heading.
func sync(animate := true) -> void:
	for id: StringName in _lumber.keys():
		if not site.parts.has(id):
			_lumber[id].pull_out()
			_lumber.erase(id)
		elif _lumber[id].part.rect != site.parts[id].rect:
			_lumber[id].queue_free()
			_lumber.erase(id)
	for id: StringName in site.parts:
		if not _lumber.has(id):
			_lumber[id] = LumberMesh.create(site.plan, site.parts[id], animate)
			_lumber[id].set_see_through(_see_through)
			frame.add_child(_lumber[id])
	if roof:
		roof.on_wall = _is_loaded()
	window.place = _window_place()
	_load_applied = false
	weight.show_report(site.report)
	_update_glow()


## Tip the wall forward onto the ground, or stand it up again.
func lay_down(laid: bool) -> void:
	_stop_gust()
	_laid = laid
	for node: LumberMesh in _lumber.values():
		node.knocked = Vector2.ZERO
	if _tipping:
		_tipping.kill()
	_tipping = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	# Lift the roof clear first, and bring it back last.
	if laid:
		_tipping.tween_interval(0.35)
	_tipping.tween_property(self, "_tip", 1.0 if laid else 0.0, 0.9)
	_tipping.tween_callback(sync)
	sync()


## Blow on the standing wall. Loose studs, and how many nails each has, come out of place.
func blow_gust(loose: Dictionary[StringName, int]) -> void:
	_stop_gust()
	_gust = create_tween()
	var stays := loose.is_empty()
	var sway := func(along: float) -> void:
		var push := sin(along * PI) * (0.028 + 0.012 * sin(along * 38.0))
		_lean = push if stays else maxf(push, ease(clampf(along * 1.5 - 0.5, 0, 1), 2.0) * 0.16)
	_gust.tween_method(sway, 0.0, 1.0, GUST_SECONDS)
	_gust.parallel().tween_callback(_knock_loose.bind(loose)).set_delay(GUST_SECONDS * 0.4)
	_gust.tween_callback(gust_over.emit)


func _stop_gust() -> void:
	if _gust:
		_gust.kill()
	_lean = 0.0


func _knock_loose(loose: Dictionary[StringName, int]) -> void:
	for id in loose:
		if _lumber.has(id):
			var side := 1.0 if site.parts[id].middle().x > site.plan.width / 2.0 else -1.0
			_lumber[id].knocked = (
				Vector2(0.09, 0.0) if loose[id] > 0 else Vector2(side * 0.12, 1.66)
			)


func is_laid_down() -> bool:
	return _laid


func _is_loaded() -> bool:
	return site.roof_on and not _laid and _tip <= 0.0


func _place_frame() -> void:
	var up := Vector3(sin(_lean), cos(_lean), 0.0)
	var leaned := Transform3D(Basis(Vector3.RIGHT, up, Vector3.BACK), Vector3.ZERO)
	_leaning.transform = leaned
	# Flat, it rests just above the floor's edge.
	var laid := Transform3D(Basis(Vector3.RIGHT, _tip * PI / 2.0), Vector3(0, _tip * 0.05, 0))
	frame.transform = laid * leaned
	if roof:
		roof.sideways = sin(_lean) * site.plan.plate_top() * LumberMesh.INCH


## Draw the places a piece could go. They brighten and dim, to ask for a tap.
func show_spots(spots: Dictionary[StringName, WallPart]) -> void:
	for child in _spots.get_children():
		child.queue_free()
	spot_boxes.clear()
	_spot_materials.clear()
	for id in spots:
		var bounds := LumberMesh.box_of(site.plan, spots[id])
		spot_boxes[id] = bounds
		var ghost := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = bounds.size + Vector3.ONE * 0.004
		ghost.mesh = box
		ghost.position = bounds.get_center()
		var material := Blueprint.lumber(box.size, 0.0, LumberMesh.SEE_THROUGH)
		material.set_shader_parameter(&"built", 0.0)
		ghost.material_override = material
		_spot_materials.append(material)
		ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_spots.add_child(ghost)


func part_boxes() -> Dictionary[StringName, AABB]:
	var boxes: Dictionary[StringName, AABB] = {}
	for id: StringName in site.parts:
		boxes[id] = LumberMesh.box_of(site.plan, site.parts[id])
	return boxes


func set_weight_view(on: bool) -> void:
	_see_through = on
	weight.visible = on
	for node: LumberMesh in _lumber.values():
		node.set_see_through(on)
	_update_glow()


## Light up the piece the inspector asked about, and the path traced so far.
func show_trace(asked: StringName, path: Array[StringName]) -> void:
	_asked = asked
	_traced = path
	_asked_label.visible = asked != &"" and site.parts.has(asked) and not asked in path
	if _asked_label.visible:
		_asked_label.position = LumberMesh.to_local_point(
			site.plan, site.parts[asked].middle(), 8.0
		)
	_update_glow()


func drop_of(part_id: StringName, x: float) -> float:
	return _lumber[part_id].drop_at(x) if _lumber.has(part_id) else 0.0


## True once the weight has landed, for tests and screenshots.
func is_settled() -> bool:
	return _load_applied or not _is_loaded()


func _window_place() -> WindowUnit.Place:
	if _laid:
		return WindowUnit.Place.WAITING
	match site.outcome:
		WallSite.Outcome.NOT_TESTED:
			return WindowUnit.Place.WAITING
		WallSite.Outcome.WINDOW_BLOCKED:
			return WindowUnit.Place.BLOCKED
		WallSite.Outcome.WINDOW_FELL:
			return WindowUnit.Place.FALLEN
	for part: WallPart in site.parts.values():
		if part.kind == WallPart.Kind.WINDOW_POST:
			return WindowUnit.Place.BLOCKED
	if site.plan.has_sill and not site.parts.has(WallPlan.SILL):
		return WindowUnit.Place.FALLEN
	return WindowUnit.Place.IN_WALL


func _update_glow() -> void:
	for id: StringName in _lumber:
		_lumber[id].set_mark(TRACED, 0.75 if id in _traced else 0.0)
		if _see_through:
			_lumber[id].set_glow(clampf(site.report.carried_by(id) / 600.0, 0.0, 0.7))
		else:
			_lumber[id].set_glow(0.0)


func _process(delta: float) -> void:
	_time += delta
	_place_frame()
	for material in _spot_materials:
		material.set_shader_parameter(&"beckon", 0.50 + 0.28 * sin(_time * 4.0))
	if _asked_label.visible and _lumber.has(_asked):
		_lumber[_asked].set_mark(ASKED, 0.6 + 0.25 * sin(_time * 5.0))
	if roof:
		roof.follow(_plate_drop, delta)
	if not _is_loaded():
		_apply_load(false)
	elif not _load_applied and (not roof or roof.has_landed()):
		_apply_load(true)
		weight_applied.emit()
	var middle := site.plan.width / 2.0
	var sag := maxf(drop_of(WallPlan.TOP_PLATE, middle), drop_of(WallPlan.BEAM, middle))
	var beam_fell := WallPlan.BEAM in site.report.falling and _load_applied
	window.cracked = (
		window.place == WindowUnit.Place.IN_WALL
		and (_lean > 0.12 or (site.is_broken() and (sag > CRACK_AT or beam_fell)))
	)


func _plate_drop(x: float) -> float:
	return drop_of(WallPlan.TOP_PLATE, x) + site.plan.plate_top() * (1.0 - cos(_lean))


## Bend and drop pieces only once the roof has actually landed.
func _apply_load(landed: bool) -> void:
	_load_applied = landed
	for id: StringName in _lumber:
		var node := _lumber[id]
		var curve := PackedFloat32Array()
		if landed:
			curve = site.report.deflection.get(id, curve)
		node.bend_toward(curve)
		node.is_falling = landed and id in site.report.falling
		if node.is_falling:
			node.falls_to = _room_under(node.part)
			node.fall_tilt = _tilt_of(node.part)


## How far a loose piece falls before it lands on something, in meters.
func _room_under(part: WallPart) -> float:
	var floor_y := 0.0
	for other: WallPart in site.parts.values():
		if other == part or other.top() > part.bottom() + 0.1 or other.id in site.report.falling:
			continue
		if other.left() < part.right() and other.right() > part.left():
			floor_y = maxf(floor_y, other.top())
	return maxf(0.0, part.bottom() - floor_y) * LumberMesh.INCH


## A beam with one post tips toward the end that has none.
func _tilt_of(part: WallPart) -> float:
	if part.kind != WallPart.Kind.BEAM:
		return 0.0
	var left := site.parts.has(&"jack_left")
	var right := site.parts.has(&"jack_right")
	return 0.06 if left == right else (-0.5 if left else 0.5)
