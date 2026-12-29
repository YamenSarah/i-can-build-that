class_name RoofView
extends Node3D
## Rafters and boards. The front edge rides on the top plate, so it sags when the plate does.

const INCH := LumberMesh.INCH
const DEPTH := 84.0
const OVERHANG := 12.0
const BACK_HEIGHT := 78.0
const RAFTER_HEIGHT := 5.5
const LIFTED := 0.95

var on_wall := false

var _height := LIFTED
var _speed := 0.0
var _rafters: Array[Node3D] = []


func _init() -> void:
	name = "Roof"
	for x in WindowWallPlan.RAFTER_SPOTS:
		var pivot := Node3D.new()
		var rafter := _board(Vector3(1.5, RAFTER_HEIGHT, _length()), Color(0.77, 0.59, 0.38))
		rafter.position = Vector3(0, RAFTER_HEIGHT / 2.0, _length() / 2.0 - OVERHANG) * INCH
		pivot.add_child(rafter)
		add_child(pivot)
		_rafters.append(pivot)
		# Boards run from this rafter to the next, so the roof follows a sagging plate.
		if x == WindowWallPlan.RAFTER_SPOTS[-1]:
			continue
		for index in 7:
			var board := _board(Vector3(1, 0.75, 5.5), Color(0.72, 0.56, 0.38))
			board.set_meta(&"along", OVERHANG + 2.0 + index * 14.0)
			board.set_meta(&"bay", _rafters.size() - 1)
			board.add_to_group(&"roof_board")
			add_child(board)


func _length() -> float:
	return Vector2(DEPTH, WindowWallPlan.PLATE_TOP - BACK_HEIGHT).length() + OVERHANG * 2.0


func _board(size: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size * INCH
	node.mesh = box
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	node.material_override = material
	return node


func has_landed() -> bool:
	return on_wall and _height < 0.01


func snap() -> void:
	_height = 0.0 if on_wall else LIFTED


func follow(plate_drop: Callable, delta: float) -> void:
	if on_wall:
		_speed += 5.0 * delta
		_height = maxf(0.0, _height - _speed * delta)
	else:
		_speed = 0.0
		_height = lerpf(_height, LIFTED, 1.0 - exp(-5.0 * delta))
	for index in _rafters.size():
		var x := WindowWallPlan.RAFTER_SPOTS[index]
		var drop: float = plate_drop.call(x) if _height < 0.01 else 0.0
		var front := LumberMesh.to_world(Vector2(x, WindowWallPlan.PLATE_TOP - drop))
		var back := LumberMesh.to_world(Vector2(x, BACK_HEIGHT), -DEPTH)
		var lift := Vector3(0, _height, 0)
		_rafters[index].transform = Transform3D(
			Basis.looking_at(front - back, Vector3.UP), front + lift
		)
	for child in get_children():
		if child.is_in_group(&"roof_board"):
			_place_board(child)


func _place_board(board: MeshInstance3D) -> void:
	var bay: int = board.get_meta(&"bay")
	var local := Vector3(
		0, RAFTER_HEIGHT + 0.4, float(board.get_meta(&"along")) - OVERHANG * 2.0
	) * INCH
	var left := _rafters[bay].transform * local
	var right := _rafters[bay + 1].transform * local
	var across := right - left
	var up := _rafters[bay].basis.y
	var forward := across.cross(up).normalized()
	board.transform = Transform3D(
		Basis(across / INCH, forward.cross(across).normalized(), forward), (left + right) / 2.0
	)
