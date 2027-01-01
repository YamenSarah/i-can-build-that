class_name BaseView
extends Node3D
## Shows a BaseLevel in 3D. It only reads the level and never changes it.

## The door has come to rest after the rainy year.
signal test_over
signal door_moved

const INCH := Blueprint.INCH
## The gravel is four inches deep, so this stage sits a little above the sheet it is drawn on.
const LIFT := 3.25
const RAIN_SECONDS := 2.4

var boxes: Dictionary[StringName, AABB] = {}
var gravel: GravelView

var _level: BaseLevel
var _skids: Array[MeshInstance3D] = []
## Everything that leans with the gravel after the rain.
var _standing := Node3D.new()
var _door := SwingDoor.new()
var _level_tool := LevelView.new()
var _rake := BaseTools.rake()
var _tamper := BaseTools.tamper()
var _weather := FallingWeather.new()
var _test: Tween
var _thump: Tween
## How built each skid looks, easing toward whether it is set.
var _shown: Array[float] = [0.0, 0.0, 0.0]
var _offering := false
var _measuring := false
var _time := 0.0


func _init(level: BaseLevel) -> void:
	name = "Base"
	_level = level
	position.y = LIFT * INCH
	gravel = GravelView.new(level.pad)
	add_child(gravel)
	_standing.position = Vector3(0, FloorPlan.GRAVEL_TOP, level.plan.middle()) * INCH
	add_child(_standing)
	for index in BaseLevel.SKIDS:
		var at := level.plan.skid_at(index)
		var size := level.plan.skid_size()
		boxes[StringName("skid_%d" % index)] = AABB((at - size / 2.0) * INCH, size * INCH)
		var skid := Blueprint.piece(size, at - _standing.position / INCH, false)
		skid.visible = false
		_skids.append(skid)
		_standing.add_child(skid)
	_door.position = (
		Vector3(0, FloorPlan.SKID, level.plan.skid_zs()[0] - level.plan.middle()) * INCH
	)
	_door.visible = false
	_standing.add_child(_door)
	for node: Node3D in [_level_tool, _rake, _tamper, _weather]:
		node.visible = false
		add_child(node)


## Only leave the level out while it is the tool in hand.
func show_level(on: bool) -> void:
	_measuring = on


## Show outlines for the skids that can still be set.
func offer_skids(on: bool) -> void:
	_offering = on


func sync() -> void:
	gravel.redraw()
	if _level.step == BaseLevel.Step.BUILD:
		_stop_test()
	_show_level()


## Where a tap meets the gravel, in inches seen from above, or INF.
func gravel_point(camera: Camera3D, at: Vector2) -> Vector2:
	var into := global_transform.affine_inverse()
	var from := into * camera.project_ray_origin(at)
	var along := into.basis * camera.project_ray_normal(at)
	var hit: Variant = Plane(Vector3.UP, FloorPlan.GRAVEL_TOP * INCH).intersects_ray(from, along)
	if hit == null:
		return Vector2.INF
	return Vector2((hit as Vector3).x, (hit as Vector3).z) / INCH


func move_rake(at: Vector2, direction: Vector2) -> void:
	_rake.visible = true
	_rake.position = _on_gravel(at)
	if direction.length() > 0.5:
		# The handle leans the way the gravel is being pulled.
		var turn := atan2(direction.x, direction.y)
		_rake.rotation.y = lerp_angle(_rake.rotation.y, turn, 0.35)


func put_rake_away() -> void:
	_rake.visible = false


func thump(at: Vector2) -> void:
	_tamper.visible = true
	var down := _on_gravel(at)
	_tamper.position = down + Vector3(0, 7.0 * INCH, 0)
	if _thump:
		_thump.kill()
	_thump = create_tween()
	_thump.tween_property(_tamper, "position", down, 0.07).set_ease(Tween.EASE_IN)
	_thump.tween_property(_tamper, "position", _tamper.position, 0.25)
	_thump.tween_interval(0.5)
	_thump.tween_callback(_tamper.hide)


## Rain for a while as the gravel goes from these heights to where it ended up. Then let the
## door go.
func play_test(before: PackedFloat32Array) -> void:
	_stop_test()
	_level_tool.visible = false
	_door.visible = true
	_door.close()
	_weather.rain(RAIN_SECONDS)
	_test = create_tween()
	_test.tween_method(_settle.bind(before), 0.0, 1.0, RAIN_SECONDS)
	_test.tween_callback(_let_door_go)
	_test.tween_interval(1.5)
	_test.tween_callback(test_over.emit)


func _settle(along: float, before: PackedFloat32Array) -> void:
	gravel.redraw_settling(before, along)
	# Positive tilt is high on the right, and high at the front.
	var lean := _level.tilt * along / 96.0
	_standing.rotation = Vector3(-lean.y, 0.0, lean.x)


func _let_door_go() -> void:
	_door.let_go(_level.tilt, _level.fault == BaseLevel.Fault.NONE)
	door_moved.emit()


func _stop_test() -> void:
	if _test:
		_test.kill()
		_test = null
	_weather.stop()
	_door.visible = false
	_standing.rotation = Vector3.ZERO


func _show_level() -> void:
	var reading := _level.reading
	if not reading or not _measuring or _level.step != BaseLevel.Step.BUILD:
		_level_tool.visible = false
		return
	var middle := _level.pad.area.get_center()
	var height := -99.0
	# A board rests on the highest gravel under it.
	for step in 13:
		var off := lerpf(-46.0, 46.0, step / 12.0)
		var point := (
			Vector2(off, reading.at.y) if reading.along_x else Vector2(reading.at.x, middle.y + off)
		)
		height = maxf(height, _level.pad.height_at(point) - reading.rise * off / 96.0)
	_level_tool.show_reading(reading, middle, height)


func _process(delta: float) -> void:
	_time += delta
	for index in BaseLevel.SKIDS:
		var goal := 1.0 if _level.skids[index] else 0.0
		if _shown[index] != goal:
			_shown[index] = move_toward(_shown[index], goal, delta * Blueprint.BUILD_SPEED)
			Blueprint.show_built(_skids[index], _shown[index])
		var open := _offering and not _level.skids[index]
		_skids[index].visible = _shown[index] > 0.0 or open
		var material := _skids[index].material_override as ShaderMaterial
		material.set_shader_parameter(&"beckon", 0.16 + 0.10 * sin(_time * 4.0) if open else 0.0)


func _on_gravel(at: Vector2) -> Vector3:
	return Vector3(at.x, FloorPlan.GRAVEL_TOP + _level.pad.height_at(at), at.y) * INCH
