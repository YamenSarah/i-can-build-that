class_name NailingView
extends Node3D
## Nails, pencil marks, the hammer and the nail gun, on the top plate of a wall that is
## lying down. It sits inside the wall's frame, so it stands up with the wall.

const INCH := LumberMesh.INCH
const STEEL := Color(0.45, 0.47, 0.51)
const PENCIL := Color(0.16, 0.17, 0.22)
const GOOD := Color(0.35, 0.9, 0.45)
const WAITING := Color(1.0, 1.0, 1.0)
const NAIL_LENGTH := 3.0

var _plan: WallPlan
var _job: NailJob
var _nails := Node3D.new()
var _hammer := Node3D.new()
var _gun := Node3D.new()
var _ring := MeshInstance3D.new()
var _ring_material := _paint(WAITING, true)
var _since_blow := 0.0
var _swing: Tween


## Blocks on the grass for the wall to lie on.
static func blocks() -> Node3D:
	var pair := Node3D.new()
	for x: float in [-30.0, 30.0]:
		var block := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(5.5, 8.6, 20.0) * INCH
		block.mesh = box
		block.position = Vector3(x, -4.4, 80.0) * INCH
		block.material_override = _paint(Color(0.55, 0.43, 0.30))
		pair.add_child(block)
	return pair


func _init(plan: WallPlan, job: NailJob) -> void:
	name = "Nailing"
	_plan = plan
	_job = job
	add_child(_nails)
	for x in job.centers:
		_pencil_marks(x)
	_build_hammer()
	_build_gun()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.42 * INCH
	torus.outer_radius = 0.5 * INCH
	torus.rings = 32
	torus.ring_segments = 6
	_ring.mesh = torus
	_ring.material_override = _ring_material
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	for tool: Node3D in [_hammer, _gun, _ring]:
		tool.visible = false


## A point on top of the plate, in the wall's space. X is from the wall's left end.
func on_plate(x: float, z: float, above := 0.0) -> Vector3:
	return LumberMesh.to_local_point(_plan, Vector2(x, _plan.plate_top() + above), z)


## Where a tap lands on the plate, as x along the wall and z across it, in inches.
## Returns INF when it misses the plate's surface altogether.
func plate_point(camera: Camera3D, at: Vector2) -> Vector2:
	var into := global_transform.affine_inverse()
	var from := into * camera.project_ray_origin(at)
	var along := into.basis * camera.project_ray_normal(at)
	var surface := Plane(Vector3.UP, _plan.plate_top() * INCH)
	var hit: Variant = surface.intersects_ray(from, along)
	if hit == null:
		return Vector2.INF
	return Vector2((hit as Vector3).x / INCH + _plan.width / 2.0, (hit as Vector3).z / INCH)


## Draw the nails as they are now, and swing the tool that just hit.
func show_hit(hit: NailJob.Hit) -> void:
	sync()
	if hit == NailJob.Hit.NOWHERE:
		return
	if hit == NailJob.Hit.FIRED:
		_kick(_job.nails[-1])
	elif hit == NailJob.Hit.PULLED:
		_hammer.visible = false
	else:
		_strike(_job.nails[-1])


func sync() -> void:
	for child in _nails.get_children():
		_nails.remove_child(child)
		child.queue_free()
	for nail in _job.nails:
		_draw_nail(nail)


func put_tools_away() -> void:
	for tool: Node3D in [_hammer, _gun, _ring]:
		tool.visible = false


func _process(delta: float) -> void:
	_since_blow += delta
	var nail := _job.open_nail()
	_ring.visible = _hammer.visible and nail != null and not nail.bent
	if not _ring.visible:
		return
	# The ring closes on the nail once a beat, and turns green when a hit would land well.
	var ready_now := _since_blow >= NailJob.STEADY_FROM and _since_blow <= NailJob.STEADY_TO
	var size := maxf(1.0, 3.2 - 2.2 * _since_blow / NailJob.BEAT)
	_ring.scale = Vector3(size, 1.0, size)
	_ring.position = on_plate(_x_of(nail), nail.at.y, 0.12)
	_ring_material.albedo_color = GOOD if ready_now else WAITING


func _x_of(nail: NailJob.Nail) -> float:
	return _job.centers[nail.joint] + nail.at.x


func _strike(nail: NailJob.Nail) -> void:
	_since_blow = 0.0
	_gun.visible = false
	_hammer.visible = true
	var top := _head_height(nail)
	_hammer.position = on_plate(_x_of(nail), nail.at.y, top)
	_hammer.rotation = Vector3.ZERO
	if _swing:
		_swing.kill()
	_swing = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if nail.is_in():
		_swing.tween_property(_hammer, "rotation:z", -1.1, 0.3)
		_swing.parallel().tween_property(_hammer, "position", _lifted(_hammer.position), 0.3)
		_swing.tween_callback(_hammer.hide)
	else:
		# Swing clear, so the nail and its ring are in plain view for the next blow.
		var up := NailJob.BEAT * 0.5
		_swing.tween_property(_hammer, "rotation:z", -0.9, up)
		_swing.parallel().tween_property(_hammer, "position", _lifted(_hammer.position), up)


func _lifted(from: Vector3) -> Vector3:
	return from + Vector3(2.6, 1.6, 0.5) * INCH


func _kick(nail: NailJob.Nail) -> void:
	_hammer.visible = false
	_gun.visible = true
	_gun.position = on_plate(_x_of(nail), nail.at.y, 0.0)
	if _swing:
		_swing.kill()
	_swing = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_swing.tween_property(_gun, "position:y", _gun.position.y + 1.2 * INCH, 0.06)
	_swing.tween_property(_gun, "position:y", _gun.position.y + 3.0 * INCH, 0.3)
	_swing.tween_callback(_gun.hide)


func _head_height(nail: NailJob.Nail) -> float:
	return NAIL_LENGTH * (1.0 - nail.sunk) + 0.06


func _draw_nail(nail: NailJob.Nail) -> void:
	var node := Node3D.new()
	node.position = on_plate(_x_of(nail), nail.at.y)
	var above := _head_height(nail)
	var body := Node3D.new()
	node.add_child(body)
	if nail.bent:
		body.rotation = Vector3(0.25, 0.0, -0.75)
	_add(body, _tube(0.09, above + 0.5), Vector3(0, (above - 0.5) / 2.0, 0), STEEL)
	_add(body, _tube(0.2, 0.08), Vector3(0, above, 0), STEEL.lightened(0.2))
	if nail.is_in() and nail.fault == NailJob.Fault.SPLIT:
		for side: float in [-1.0, 1.0]:
			var crack := _add(node, _slab(Vector3(2.4, 0.03, 0.12)), Vector3(side * 1.2, 0.03, 0))
			crack.rotation.y = side * 0.07
	elif nail.is_in() and nail.fault == NailJob.Fault.MISSED_STUD:
		# The point comes out in the air beside the stud.
		_add(node, _tube(0.09, 1.0), Vector3(0, -3.4, 0), STEEL)
	_nails.add_child(node)


func _pencil_marks(x: float) -> void:
	for side: float in [-0.75, 0.75]:
		_add(self, _slab(Vector3(0.07, 0.02, 3.4)), Vector3(0, 0.02, 0), PENCIL).position = (on_plate(
			x + side, 0.0, 0.02
		))


## The hammer's face is at its own zero, and the handle reaches away to the right.
func _build_hammer() -> void:
	add_child(_hammer)
	_add(_hammer, _tube(0.55, 1.0), Vector3(0, 0.5, 0), STEEL)
	_add(_hammer, _tube(0.36, 1.6), Vector3(0, 1.7, 0), STEEL.darkened(0.25))
	var handle := _slab(Vector3(11.0, 0.75, 1.0))
	_add(_hammer, handle, Vector3(5.6, 1.8, 0), Color(0.80, 0.52, 0.22))
	_add(_hammer, _slab(Vector3(4.5, 0.95, 1.2)), Vector3(9.5, 1.8, 0), Color(0.75, 0.18, 0.12))


func _build_gun() -> void:
	add_child(_gun)
	_gun.scale = Vector3.ONE * 0.5
	var orange := Color(0.93, 0.42, 0.10)
	_add(_gun, _tube(0.35, 2.0), Vector3(0, 1.0, 0), STEEL.darkened(0.3))
	_add(_gun, _tube(1.3, 5.0), Vector3(0, 4.5, 0), orange)
	_add(_gun, _slab(Vector3(6.0, 1.4, 1.3)), Vector3(3.6, 5.6, 0), Color(0.18, 0.19, 0.22))
	var magazine := _add(_gun, _slab(Vector3(7.0, 1.6, 0.8)), Vector3(3.4, 2.4, 0), STEEL)
	magazine.rotation.z = 0.35


func _add(to: Node3D, mesh: PrimitiveMesh, at: Vector3, color := PENCIL) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at * INCH
	node.material_override = _paint(color)
	to.add_child(node)
	return node


static func _paint(color: Color, bright := false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.5
	if bright:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.no_depth_test = true
	return material


func _tube(radius: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius * INCH
	mesh.bottom_radius = radius * INCH
	mesh.height = height * INCH
	mesh.radial_segments = 12
	mesh.rings = 0
	return mesh


func _slab(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size * INCH
	return mesh
