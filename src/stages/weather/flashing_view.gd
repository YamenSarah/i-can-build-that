class_name FlashingView
extends Node3D
## The front window's layers, each one sitting outside the last. A layer that is not on yet
## is a chalk drawing, shown only while the player has it in hand.

const INCH := LumberMesh.INCH
const COLORS: Dictionary[Flashing.Layer, Color] = {
	Flashing.Layer.SILL: Color("33424f"),
	Flashing.Layer.WINDOW: Color("f4f4ef"),
	Flashing.Layer.SIDES: Color("8b9aa5"),
	Flashing.Layer.HEAD: Color("5d6e7b"),
	Flashing.Layer.FLAP: Color("c9d8e0"),
}
## How much farther out each layer sits than the one under it, in inches.
const STEP := 0.22

var window := WindowUnit.new(WallPlan.front())

var _flashing: Flashing
var _hole := WallPlan.front().opening
var _pieces: Dictionary[Flashing.Layer, Array] = {}
var _built: Dictionary[Flashing.Layer, float] = {}
var _ghost := -1
## The wrap above the window hangs from here, and is folded up until it is taped down.
var _hinge := Node3D.new()


func _init(flashing: Flashing) -> void:
	name = "Flashing"
	_flashing = flashing
	_hole.position.x -= OfficeSizes.WIDTH / 2.0
	add_child(window)
	var wide := _hole.size.x
	var middle := _hole.get_center()
	var low := _hole.position.y
	var high := _hole.end.y
	_add(Flashing.Layer.SILL, Vector3(wide + 12.0, 4.5, 0.15), Vector3(0, low - 2.25, 0))
	_add(Flashing.Layer.SILL, Vector3(wide, 0.3, 4.2), Vector3(0, low + 0.15, -2.1))
	for side: float in [-1.0, 1.0]:
		_add(
			Flashing.Layer.WINDOW,
			Vector3(2.6, _hole.size.y + 4.0, 0.15),
			Vector3(side * (wide / 2.0 + 0.8), middle.y, 0)
		)
		_add(
			Flashing.Layer.SIDES,
			Vector3(4.6, _hole.size.y + 7.0, 0.1),
			Vector3(side * (wide / 2.0 + 2.9), middle.y + 0.5, 0)
		)
	_add(Flashing.Layer.WINDOW, Vector3(wide, 2.6, 0.15), Vector3(0, high + 0.8, 0))
	_add(Flashing.Layer.WINDOW, Vector3(wide, 2.6, 0.15), Vector3(0, low - 0.8, 0))
	_add(Flashing.Layer.HEAD, Vector3(wide + 14.0, 4.0, 0.1), Vector3(0, high + 2.8, 0))
	_hinge.position = Vector3(0, high + 7.4, Cladding.OUT) * INCH
	add_child(_hinge)
	_add(Flashing.Layer.FLAP, Vector3(wide + 16.0, 5.2, 0.1), Vector3(0, -2.6, 0), _hinge)
	sync(true)


func _add(layer: Flashing.Layer, size: Vector3, at: Vector3, parent: Node3D = self) -> void:
	var node := Blueprint.piece(size, at, false)
	node.material_override = Blueprint.painted(size * INCH, COLORS[layer])
	node.set_meta(&"depth", at.z)
	parent.add_child(node)
	if not _pieces.has(layer):
		_pieces[layer] = []
		_built[layer] = 0.0
	_pieces[layer].append(node)


## Show the chalk outline of this layer, or none for -1.
func show_ghost(layer: int) -> void:
	_ghost = layer


## Where taps land, for layers that are on or the one in hand.
func boxes(layers: Array) -> Dictionary[StringName, AABB]:
	var found: Dictionary[StringName, AABB] = {}
	for layer: Flashing.Layer in layers:
		for index in _pieces[layer].size():
			var node: MeshInstance3D = _pieces[layer][index]
			var here := global_transform.affine_inverse() * node.global_transform
			found[StringName("%d_%d" % [layer, index])] = here * node.get_aabb()
		if layer == Flashing.Layer.WINDOW:
			var hole := AABB(
				Vector3(_hole.position.x, _hole.position.y, -1.0) * INCH,
				Vector3(_hole.size.x, _hole.size.y, 1.0) * INCH
			)
			found[StringName("%d_hole" % layer)] = hole
	return found


static func layer_of(box: StringName) -> int:
	return int(String(box).get_slice("_", 0)) if box != &"" else -1


func sync(at_once := false) -> void:
	for layer: Flashing.Layer in _pieces:
		var place := _flashing.order.find(layer)
		if at_once:
			_built[layer] = 1.0 if place >= 0 else 0.0
		if place < 0:
			place = _flashing.order.size()
		for node: MeshInstance3D in _pieces[layer]:
			var base := 0.0 if layer == Flashing.Layer.FLAP else Cladding.OUT
			node.position.z = (base + 0.1 + place * STEP + float(node.get_meta(&"depth"))) * INCH
	var has_window := _flashing.has(Flashing.Layer.WINDOW)
	window.place = WindowUnit.Place.IN_WALL if has_window else WindowUnit.Place.WAITING
	if at_once:
		window.snap()
		_process(0.0)


func _process(delta: float) -> void:
	for layer: Flashing.Layer in _pieces:
		var on := _flashing.has(layer)
		_built[layer] = move_toward(
			_built[layer], 1.0 if on else 0.0, delta * Blueprint.BUILD_SPEED
		)
		var shown := on or layer == _ghost or layer == Flashing.Layer.FLAP
		for node: MeshInstance3D in _pieces[layer]:
			node.visible = shown
			Blueprint.show_built(node, _built[layer])
			(node.material_override as ShaderMaterial).set_shader_parameter(
				&"beckon", 0.3 if layer == _ghost and not on else 0.0
			)
	# The flap is already cut, so it is real wrap from the start, just folded out of the way.
	var flap: MeshInstance3D = _pieces[Flashing.Layer.FLAP][0]
	Blueprint.show_built(flap, 1.0)
	var folded := 0.0 if _flashing.has(Flashing.Layer.FLAP) else -2.5
	_hinge.rotation.x = lerpf(_hinge.rotation.x, folded, 1.0 - exp(-7.0 * delta))
	if delta == 0.0:
		_hinge.rotation.x = folded


## Ways for rain to run down over the window, in meters. Each comes with whether it gets in.
func rain_paths() -> Array[Array]:
	var found: Array[Array] = []
	var leaks := _flashing.leaks()
	var out := Cladding.OUT + 1.6
	var high := _hole.end.y
	var low := _hole.position.y
	var half := _hole.size.x / 2.0
	for index in 15:
		var x := lerpf(-half - 12.0, half + 12.0, index / 14.0)
		found.append([_line([Vector3(x, 97, out), Vector3(x, 0, out)]), false])
	for side: float in [-1.0, 1.0]:
		for shift: float in [0.0, 1.0, 2.0]:
			var x := side * (half + shift)
			if Flashing.Joint.SIDE_EDGES in leaks:
				found.append(
					[
						_line(
							[
								Vector3(x, high - 6, out),
								Vector3(x, 62, 2),
								Vector3(side * (half - 2), 60, -2),
								Vector3(side * (half - 2), low, -2),
								Vector3(side * (half - 2), 2, -2)
							]
						),
						true
					]
				)
			if Flashing.Joint.TOP_CORNERS in leaks:
				found.append(
					[
						_line(
							[
								Vector3(x, 97, out),
								Vector3(x, high + 2, 2),
								Vector3(x, high - 2, -1),
								Vector3(x, 2, -1)
							]
						),
						true
					]
				)
	for index in 7:
		var x := lerpf(-half + 4.0, half - 4.0, index / 6.0)
		if Flashing.Joint.ABOVE_WINDOW in leaks:
			found.append(
				[
					_line(
						[
							Vector3(x, 97, out),
							Vector3(x, high + 5, 2),
							Vector3(x, high, -2),
							Vector3(x, low, -3),
							Vector3(x, 2, -3)
						]
					),
					true
				]
			)
		if Flashing.Joint.UNDER_WINDOW in leaks:
			found.append(
				[_line([Vector3(x, low + 1, out), Vector3(x, low, 0), Vector3(x, 2, 0)]), true]
			)
	return found


static func _line(inches: Array) -> PackedVector3Array:
	var points := PackedVector3Array()
	for point: Vector3 in inches:
		points.append(point * INCH)
	return points
