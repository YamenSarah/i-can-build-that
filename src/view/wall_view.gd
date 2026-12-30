class_name WallView
extends Node3D
## Shows a WallSite in 3D. It only reads the site and never changes it.

signal roof_landed
## The weight has just arrived on the wall as it is now.
signal weight_applied
signal glass_broke

## The window cracks once the wood above it has come down this far, in inches.
const CRACK_AT := 3.0
const TRACED := Color(0.95, 0.40, 0.05)
const ASKED := Color(0.16, 0.45, 0.95)

var site: WallSite
## Null for the side wall, which sits under the front wall's roof.
var roof: RoofView
var window: WindowUnit
var weight := WeightView.new()
var spot_boxes: Dictionary[StringName, AABB] = {}

var _lumber: Dictionary[StringName, LumberMesh] = {}
var _spots := Node3D.new()
var _spot_material := StandardMaterial3D.new()
var _asked_label := Label3D.new()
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
	_spot_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_spot_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_spot_material.albedo_color = Color(0.2, 0.6, 1.0, 0.4)
	for node: Node3D in [window, weight, _spots, _asked_label]:
		add_child(node)
	if roof:
		add_child(roof)
		roof.landed.connect(roof_landed.emit)
	window.broke.connect(glass_broke.emit)
	weight.setup(self)
	weight.visible = false
	_asked_label.text = "?"
	_asked_label.font_size = 160
	_asked_label.pixel_size = 0.0022
	_asked_label.outline_size = 40
	_asked_label.modulate = Color.WHITE
	_asked_label.outline_modulate = Color(0.10, 0.35, 0.75)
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
			add_child(_lumber[id])
	if roof:
		roof.on_wall = site.roof_on
	window.place = _window_place()
	_load_applied = false
	weight.show_report(site.report)
	_update_glow()


func show_spots(spots: Dictionary[StringName, WallPart]) -> void:
	for child in _spots.get_children():
		child.queue_free()
	spot_boxes.clear()
	for id in spots:
		var bounds := LumberMesh.box_of(site.plan, spots[id])
		spot_boxes[id] = bounds
		var ghost := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = bounds.size + Vector3.ONE * 0.004
		ghost.mesh = box
		ghost.position = bounds.get_center()
		ghost.material_override = _spot_material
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
	return _load_applied or not site.roof_on


func _window_place() -> WindowUnit.Place:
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
	_spot_material.albedo_color.a = 0.38 + 0.14 * sin(_time * 4.0)
	if _asked_label.visible and _lumber.has(_asked):
		_lumber[_asked].set_mark(ASKED, 0.6 + 0.25 * sin(_time * 5.0))
	if roof:
		roof.follow(_plate_drop, delta)
	if not site.roof_on:
		_apply_load(false)
	elif not _load_applied and (not roof or roof.has_landed()):
		_apply_load(true)
		weight_applied.emit()
	var middle := site.plan.width / 2.0
	var sag := maxf(drop_of(WallPlan.TOP_PLATE, middle), drop_of(WallPlan.BEAM, middle))
	var beam_fell := WallPlan.BEAM in site.report.falling and _load_applied
	window.cracked = (
		window.place == WindowUnit.Place.IN_WALL
		and site.is_broken()
		and (sag > CRACK_AT or beam_fell)
	)


func _plate_drop(x: float) -> float:
	return drop_of(WallPlan.TOP_PLATE, x)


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
