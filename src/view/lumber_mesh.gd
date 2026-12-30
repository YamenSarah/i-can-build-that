class_name LumberMesh
extends MeshInstance3D
## The 3D version of one WallPart, made to its exact size. It can bend, fall and glow.

const INCH := 0.0254
const OPAQUE := preload("res://shaders/lumber.gdshader")
const SEE_THROUGH := preload("res://shaders/lumber_see_through.gdshader")
const GRAVITY := 9.0

var part: WallPart
var plan: WallPlan
var falls_to := 0.0
var fall_tilt := 0.0
var is_falling := false
## How far this stud has come loose at the top, in radians: sideways, and out of the wall.
var knocked := Vector2.ZERO
## Current shape, in inches. It springs toward the target so failures have some life.
var curve := PackedFloat32Array()

var _target := PackedFloat32Array()
var _speed := PackedFloat32Array()
var _drop := 0.0
var _drop_speed := 0.0
var _enter := 1.0
var _knock := Vector2.ZERO
var _home: Vector3
var _material := ShaderMaterial.new()


## Wall inches to meters. Each wall is centered on its own X = 0.
static func to_local_point(wall: WallPlan, point: Vector2, depth_inches := 0.0) -> Vector3:
	return Vector3(point.x - wall.width / 2.0, point.y, depth_inches) * INCH


static func box_of(wall: WallPlan, wall_part: WallPart) -> AABB:
	var size := Vector3(wall_part.rect.size.x, wall_part.rect.size.y, wall_part.depth) * INCH
	return AABB(to_local_point(wall, wall_part.middle()) - size / 2.0, size)


static func create(wall: WallPlan, wall_part: WallPart, animate: bool) -> LumberMesh:
	var node := LumberMesh.new()
	node.part = wall_part
	node.plan = wall
	node.name = String(wall_part.id)
	var box := BoxMesh.new()
	# A hair smaller than real, so seams between pieces stay visible.
	box.size = box_of(wall, wall_part).size - Vector3.ONE * 0.0015
	box.subdivide_width = 40 if wall_part.is_horizontal() else 0
	node.mesh = box
	node._home = to_local_point(wall, wall_part.middle())
	node.position = node._home
	node._material.shader = OPAQUE
	node._material.set_shader_parameter(&"seed", float(hash(wall_part.id) % 100) / 17.0)
	node._material.set_shader_parameter(&"grain_axis_x", 1.0 if wall_part.is_horizontal() else 0.0)
	node._material.set_shader_parameter(&"wall_half", wall.width / 2.0 * INCH)
	node._material.set_shader_parameter(&"center_x", node._home.x)
	node.material_override = node._material
	node.curve.resize(LoadReport.SAMPLES)
	node._target.resize(LoadReport.SAMPLES)
	node._speed.resize(LoadReport.SAMPLES)
	node._enter = 0.0 if animate else 1.0
	return node


func bend_toward(target: PackedFloat32Array) -> void:
	_target = target.duplicate()
	_target.resize(LoadReport.SAMPLES)


func set_see_through(on: bool) -> void:
	_material.shader = SEE_THROUGH if on else OPAQUE
	cast_shadow = SHADOW_CASTING_SETTING_OFF if on else SHADOW_CASTING_SETTING_ON


## Paint the piece to point it out.
func set_mark(color: Color, amount: float) -> void:
	_material.set_shader_parameter(&"mark", color)
	_material.set_shader_parameter(&"mark_amount", amount)


func set_glow(amount: float) -> void:
	_material.set_shader_parameter(&"glow_amount", amount)


func drop_at(x_inches: float) -> float:
	return LoadSolver.sample(curve, x_inches, plan.width)


## Slide out of the wall toward the player, then disappear.
func pull_out() -> void:
	set_process(false)
	var tween := create_tween().set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(self, "position:z", position.z + 0.7, 0.3).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", Vector3.ONE * 0.01, 0.18).set_ease(Tween.EASE_IN)
	tween.tween_callback(queue_free)


func _process(delta: float) -> void:
	delta = minf(delta, 1.0 / 30.0)
	_enter = move_toward(_enter, 1.0, delta * 4.0)
	_step_bend(delta)
	_step_fall(delta)
	position = _home + Vector3(0, -_drop, ease(1.0 - _enter, 2.0) * 0.5)
	var progress := clampf(_drop / falls_to, 0.0, 1.0) if falls_to > 0.0 else 0.0
	rotation = Vector3(0.0, 0.0, fall_tilt * progress)
	_knock = _knock.move_toward(knocked, delta * 3.0)
	if _knock != Vector2.ZERO:
		# It turns about its foot, not its middle.
		var foot := Vector3(0, part.rect.size.y / 2.0 * INCH, 0)
		rotation = Vector3(_knock.y, 0.0, -_knock.x)
		position += Basis.from_euler(rotation) * foot - foot


func _step_bend(delta: float) -> void:
	if not part.is_horizontal():
		return
	var moving := false
	for index in curve.size():
		if absf(_target[index] - curve[index]) + absf(_speed[index]) < 0.001:
			continue
		moving = true
		var pull := (_target[index] - curve[index]) * 160.0 - _speed[index] * 13.0
		_speed[index] += pull * delta
		curve[index] += _speed[index] * delta
	if not moving:
		return
	_material.set_shader_parameter(&"bend", curve)
	_material.set_shader_parameter(&"bend_scale", INCH)


func _step_fall(delta: float) -> void:
	if not is_falling:
		_drop = lerpf(_drop, 0.0, 1.0 - exp(-9.0 * delta))
		_drop_speed = 0.0
		return
	_drop_speed += GRAVITY * delta
	_drop += _drop_speed * delta
	if _drop > falls_to:
		_drop = falls_to
		_drop_speed *= -0.25
