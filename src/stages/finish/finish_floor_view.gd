class_name FinishFloorView
extends Node3D
## The floor going down row by row from the back wall, following the first row.

const INCH := Blueprint.INCH
const THICK := 0.6
## Where the planks' ends meet, as a share of the row, so that joints never line up.
const JOINTS: Array[float] = [0.34, 0.62, 0.48, 0.25, 0.7]
const ROWS_A_SECOND := 9.0
const BUCKLE := 3.2

var _level: FinishLevel
var _rows: Array[Node3D] = []
var _chalk := Node3D.new()
var _drips := Node3D.new()
## Chalk lines across a crooked floor, to show how far it drifts.
var _true_lines := Node3D.new()
var _wall_foot: MeshInstance3D
var _shown := 1.0
var _heave := 0.0


func _init(level: FinishLevel) -> void:
	_level = level
	for index in FloorJob.rows():
		var row := Node3D.new()
		var joint := JOINTS[index % JOINTS.size()] * RoomPlan.WIDTH
		for plank: Array in [[0.0, joint], [joint, RoomPlan.WIDTH]]:
			var size := Vector3(plank[1] - plank[0] - 0.08, THICK, FloorJob.PLANK - 0.08)
			var at := Vector3((plank[0] + plank[1]) / 2.0 - RoomView.HALF, THICK / 2.0, 0)
			var board := Blueprint.piece(size, at)
			var material := board.material_override as ShaderMaterial
			material.set_shader_parameter(&"seed", float(index * 2) + plank[0] * 0.01)
			material.set_shader_parameter(&"light_wood", Color("b98a5c"))
			material.set_shader_parameter(&"dark_wood", Color("7a5233"))
			row.add_child(board)
		add_child(row)
		_rows.append(row)
	_draw_chalk_line()
	for node: Node3D in [_chalk, _drips, _true_lines]:
		add_child(node)
	sync()


func sync() -> void:
	RoomView.clear(_drips)
	for drip in _level.drips:
		var spot := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 1.1 * INCH
		mesh.bottom_radius = mesh.top_radius
		mesh.height = 0.1 * INCH
		mesh.radial_segments = 12
		spot.mesh = mesh
		spot.material_override = Blueprint.painted(Vector3.ONE, FinishLevel.COLORS[_level.color])
		spot.position = Vector3(drip.x - RoomView.HALF, THICK + 0.06, _wall_z() + drip.y) * INCH
		_drips.add_child(spot)
	var result := _level.floor_job.result()
	_chalk.visible = result == FloorJob.Result.NOT_LAID
	_true_lines.visible = result == FloorJob.Result.CROOKED
	if result != FloorJob.Result.TIGHT:
		_heave = 0.0
	var wall_color := PanelView.BOARD
	if _level.painted:
		wall_color = RoomFinishView.shade_of(_level.color)
	_wall_foot.material_override.set_shader_parameter(&"paint", wall_color)
	_place_rows()


## The world height of the floor's top, for things that stand on it.
static func top() -> float:
	return THICK * INCH


## Where an end of the first row is on the site, for the finger to grab.
func end_of_row(right_end: bool) -> Vector3:
	var out := _level.floor_job.right if right_end else _level.floor_job.left
	var x := RoomView.HALF if right_end else -RoomView.HALF
	return Vector3(x, THICK, _wall_z() + out + FloorJob.PLANK / 2.0) * INCH


func _process(delta: float) -> void:
	var all := float(_rows.size())
	var target := all if _level.floor_job.laid else 1.0
	if _shown < target:
		_shown = minf(_shown + delta * ROWS_A_SECOND, target)
		_place_rows()
	elif _shown > target:
		_shown = target
		_heave = 0.0
		_place_rows()
	var swells := _level.floor_job.result() == FloorJob.Result.TIGHT and _shown >= all
	if swells and _heave < 1.0:
		_heave = minf(_heave + delta * 0.8, 1.0)
		_place_rows()


func is_settled() -> bool:
	return _shown >= _rows.size()


## Inches. The true line of the back wall's panel.
func _wall_z() -> float:
	return RoomView.BACK_FACE + RoomPlan.PANEL_THICK


func _place_rows() -> void:
	var job := _level.floor_job
	var turn := -atan2(job.tilt(), RoomPlan.WIDTH)
	var middle := (job.left + job.right) / 2.0
	for index in _rows.size():
		var row := _rows[index]
		row.visible = index < ceili(_shown)
		var out := _wall_z() + middle + (index + 0.5) * FloorJob.PLANK
		var lift := 0.0
		var along := float(index) / _rows.size()
		lift = sin(clampf((along - 0.3) / 0.4, 0.0, 1.0) * PI) * BUCKLE * _heave
		row.position = Vector3(0, lift, out) * INCH
		row.rotation.y = turn


## The true line, snapped in chalk. The wall itself leans away from it.
func _draw_chalk_line() -> void:
	var z := _wall_z() + FloorJob.CHALK_LINE + FloorJob.PLANK
	var from := Vector3(-RoomView.HALF, 0.9, z) * INCH
	var to := Vector3(RoomView.HALF, 0.9, z) * INCH
	_chalk.add_child(Blueprint.lines([from, to], 0.008))
	for row: int in [3, 7, 11]:
		var further := Vector3(0, 0, row * FloorJob.PLANK) * INCH
		_true_lines.add_child(Blueprint.lines([from + further, to + further], 0.008))
	# The foot of the wall leans into the room toward the right, so it is no guide.
	_wall_foot = Blueprint.piece(Vector3(RoomPlan.WIDTH, 3.0, 1.0), Vector3.ZERO)
	_wall_foot.material_override = Blueprint.painted(
		Vector3(RoomPlan.WIDTH, 3.0, 1.0) * INCH, PanelView.BOARD
	)
	_wall_foot.position = Vector3(0, 2.0, _wall_z() + FloorJob.WALL_LEANS / 2.0 - 0.5) * INCH
	_wall_foot.rotation.y = -atan2(FloorJob.WALL_LEANS, RoomPlan.WIDTH)
	add_child(_wall_foot)
