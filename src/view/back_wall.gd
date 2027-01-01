class_name BackWall
extends Node3D
## The plain wall that holds up the far end of the rafters.

var pieces: Array[MeshInstance3D] = []


func _init(width: float, depth: float, height: float) -> void:
	name = "BackWall"
	var half := width / 2.0
	_add(Vector3(width, 1.5, 3.5), Vector3(0, 0.75, -depth))
	_add(Vector3(width, 3.0, 3.5), Vector3(0, height - 1.5, -depth))
	var studs := int(width / 16.0)
	for index in studs + 1:
		var x := lerpf(-half + 0.75, half - 0.75, float(index) / studs)
		var tall := height - 4.5
		_add(Vector3(1.5, tall, 3.5), Vector3(x, tall / 2.0 + 1.5, -depth))


## Turn it from a drawing, at 0, into lumber, at 1.
func show_built(amount: float) -> void:
	for node in pieces:
		Blueprint.show_built(node, amount)


func _add(size: Vector3, at: Vector3) -> void:
	var node := Blueprint.piece(size, at, false)
	pieces.append(node)
	add_child(node)
