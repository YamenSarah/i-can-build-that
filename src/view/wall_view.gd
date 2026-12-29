class_name WallView
extends Node3D
## Shows a WindowWallLevel in 3D. It only reads the level and never changes it.

const INCH := LumberMesh.INCH
## The window cracks once the wood above it has come down this far, in inches.
const CRACK_AT := 3.0

var level: WindowWallLevel
var roof := RoofView.new()
var window := WindowUnit.new()
var weight := WeightView.new()
var spot_boxes: Dictionary[StringName, AABB] = {}

var _lumber: Dictionary[StringName, LumberMesh] = {}
var _spots := Node3D.new()
var _spot_material := StandardMaterial3D.new()
var _load_applied := false
var _see_through := false
var _time := 0.0


func _init() -> void:
	name = "Wall"
	_spot_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_spot_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_spot_material.albedo_color = Color(0.2, 0.6, 1.0, 0.4)
	for node: Node3D in [roof, window, weight, _spots]:
		add_child(node)
	weight.setup(self)
	weight.visible = false


func setup(new_level: WindowWallLevel) -> void:
	level = new_level
	window.snap()
	sync(false)


## Match the level: add new pieces, remove pulled ones, and set where things are heading.
func sync(animate := true) -> void:
	for id: StringName in _lumber.keys():
		if not level.parts.has(id):
			_lumber[id].pull_out()
			_lumber.erase(id)
		elif _lumber[id].part.rect != level.parts[id].rect:
			_lumber[id].queue_free()
			_lumber.erase(id)
	for id: StringName in level.parts:
		if not _lumber.has(id):
			_lumber[id] = LumberMesh.create(level.parts[id], animate)
			_lumber[id].set_see_through(_see_through)
			add_child(_lumber[id])
	roof.on_wall = level.roof_on
	match level.outcome:
		WindowWallLevel.Outcome.NOT_TESTED:
			window.place = WindowUnit.Place.WAITING
		WindowWallLevel.Outcome.WINDOW_BLOCKED:
			window.place = WindowUnit.Place.BLOCKED
		WindowWallLevel.Outcome.WINDOW_FELL:
			window.place = WindowUnit.Place.FALLEN
		_:
			window.place = (
				WindowUnit.Place.IN_WALL if level.report.carried_by(WindowWallPlan.SILL) > 0.0
				and not level.parts.keys().any(_is_window_post)
				else WindowUnit.Place.BLOCKED
			)
	_load_applied = false
	weight.show_report(level.report)
	_update_glow()


func _is_window_post(id: StringName) -> bool:
	return level.parts[id].kind == WallPart.Kind.WINDOW_POST


func show_spots(spots: Dictionary[StringName, WallPart]) -> void:
	for child in _spots.get_children():
		child.queue_free()
	spot_boxes.clear()
	for id in spots:
		var bounds := LumberMesh.box_of(spots[id])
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
	for id: StringName in level.parts:
		boxes[id] = LumberMesh.box_of(level.parts[id])
	return boxes


func set_weight_view(on: bool) -> void:
	_see_through = on
	weight.visible = on
	for node: LumberMesh in _lumber.values():
		node.set_see_through(on)
	_update_glow()


func drop_of(part_id: StringName, x: float) -> float:
	return _lumber[part_id].drop_at(x) if _lumber.has(part_id) else 0.0


## True once nothing is still moving much, for tests and screenshots.
func is_settled() -> bool:
	return _load_applied or not level.roof_on


func _update_glow() -> void:
	for id: StringName in _lumber:
		var pounds := level.report.carried_by(id)
		_lumber[id].set_glow(clampf(pounds / 600.0, 0.0, 0.7) if _see_through else 0.0)


func _process(delta: float) -> void:
	if not level:
		return
	_time += delta
	_spot_material.albedo_color.a = 0.38 + 0.14 * sin(_time * 4.0)
	roof.follow(_plate_drop, delta)
	if not level.roof_on:
		_apply_load(false)
	elif roof.has_landed() and not _load_applied:
		_apply_load(true)
	var sag := maxf(drop_of(WindowWallPlan.TOP_PLATE, 48.0), drop_of(WindowWallPlan.BEAM, 48.0))
	var beam_fell := WindowWallPlan.BEAM in level.report.falling and _load_applied
	window.cracked = (
		window.place == WindowUnit.Place.IN_WALL and level.is_broken()
		and (sag > CRACK_AT or beam_fell)
	)


func _plate_drop(x: float) -> float:
	return drop_of(WindowWallPlan.TOP_PLATE, x)


## Bend and drop pieces only once the roof has actually landed.
func _apply_load(landed: bool) -> void:
	_load_applied = landed
	for id: StringName in _lumber:
		var node := _lumber[id]
		node.bend_toward(level.report.deflection.get(id, PackedFloat32Array()) if landed else PackedFloat32Array())
		node.is_falling = landed and id in level.report.falling
		if node.is_falling:
			node.falls_to = _room_under(node.part)
			node.fall_tilt = _tilt_of(node.part)


## How far a loose piece falls before it lands on something, in meters.
func _room_under(part: WallPart) -> float:
	var floor_y := 0.0
	for other: WallPart in level.parts.values():
		if other == part or other.top() > part.bottom() + 0.1 or other.id in level.report.falling:
			continue
		if other.left() < part.right() and other.right() > part.left():
			floor_y = maxf(floor_y, other.top())
	return maxf(0.0, part.bottom() - floor_y) * INCH


## A beam with one post tips toward the end that has none.
func _tilt_of(part: WallPart) -> float:
	if part.kind != WallPart.Kind.BEAM:
		return 0.0
	var left := level.parts.has(&"jack_left")
	var right := level.parts.has(&"jack_right")
	return 0.06 if left == right else (-0.5 if left else 0.5)
