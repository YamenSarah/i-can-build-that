class_name CuttingView
extends Node3D
## A board on two sawhorses with a tape measure along it, and the mark to cut at.

const INCH := Blueprint.INCH
const AT := Vector3(0.0, 0.62, 2.4)
const TAPE := Color(0.96, 0.80, 0.22)
const PENCIL := Color(0.10, 0.14, 0.24)
## How far from the board, in inches, a finger can still move the mark.
const REACH := 14.0

var _job: CutJob
var _wide: float
var _board: Node3D
var _tape: Node3D
var _mark := Node3D.new()
var _reading := Blueprint.words("", 0.12)


func _init() -> void:
	name = "Cutting"
	position = AT
	var line := _slab(Vector3(0.22, 0.05, 7.0), Vector3(0, 0.9, 1.0), PENCIL)
	_mark.add_child(line)
	_reading.position = Vector3(0, 2.0, -6.5) * INCH
	_reading.rotation.x = -PI / 4.0
	_mark.add_child(_reading)
	add_child(_mark)
	for side: float in [-1.0, 1.0]:
		_add_horse(side * 20.0)


## Put a board on the sawhorses.
func show_job(job: CutJob, wide: float) -> void:
	_job = job
	_wide = wide
	if _tape:
		_tape.queue_free()
	_tape = _new_tape(job.board)
	add_child(_tape)
	sync()


func sync() -> void:
	if _board:
		_board.queue_free()
	_board = Blueprint.piece(Vector3(_job.board, 1.5, _wide), Vector3(_x(_job.board / 2.0), 0, 0))
	add_child(_board)
	_mark.position.x = _x(_job.mark) * INCH
	_reading.text = '%s"' % RaiseText.inches(_job.mark)


## Show the part that was cut off dropping to the ground.
func drop_offcut(before: float) -> void:
	var long := before - _job.board
	var scrap := Blueprint.piece(
		Vector3(long, 1.5, _wide), Vector3(_x(_job.board + long / 2.0), 0, 0)
	)
	add_child(scrap)
	var fall := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(scrap, "position:y", -0.8, 0.4)
	fall.parallel().tween_property(scrap, "rotation:z", -0.5, 0.4)
	fall.tween_interval(0.8)
	fall.tween_callback(scrap.queue_free)


## Where a finger is along the tape in inches, or NAN if it is nowhere near the board.
func along_tape(camera: Camera3D, at: Vector2) -> float:
	var from := to_local(camera.project_ray_origin(at))
	var way := global_basis.inverse() * camera.project_ray_normal(at)
	var hit: Variant = Plane(Vector3.UP, 0.75 * INCH).intersects_ray(from, way)
	if hit == null or absf((hit as Vector3).z) > REACH * INCH:
		return NAN
	return (hit as Vector3).x / INCH + _full() / 2.0


func _full() -> float:
	return 96.0


func _x(length: float) -> float:
	return length - _full() / 2.0


func _new_tape(long: float) -> Node3D:
	var tape := Node3D.new()
	var z := _wide / 2.0 + 1.0
	tape.add_child(_slab(Vector3(long, 0.05, 1.6), Vector3(_x(long / 2.0), 0.8, z), TAPE))
	for inch in range(1, int(long) + 1):
		var tall := 1.5 if inch % 12 == 0 else (1.0 if inch % 6 == 0 else 0.5)
		var at := Vector3(_x(inch), 0.84, z - 0.8 + tall / 2.0)
		tape.add_child(_slab(Vector3(0.09, 0.03, tall), at, PENCIL))
		if inch % 6 == 0:
			var number := Blueprint.words(str(inch), 0.085)
			number.position = Vector3(_x(inch), 0.9, z + 2.9) * INCH
			number.rotation.x = -PI / 2.0
			tape.add_child(number)
	return tape


func _add_horse(x: float) -> void:
	add_child(Blueprint.piece(Vector3(3.5, 1.5, 16.0), Vector3(x, -1.6, 0)))
	for z: float in [-6.0, 6.0]:
		for lean: float in [-1.0, 1.0]:
			var leg := Blueprint.piece(Vector3(1.5, 32.0, 3.5), Vector3(x + lean * 4.5, -18.0, z))
			leg.rotation.z = lean * 0.24
			add_child(leg)


static func _slab(size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size * INCH
	node.mesh = box
	node.position = at * INCH
	node.material_override = Blueprint.ink(color)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node
