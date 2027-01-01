class_name ShingleView
extends Node3D
## Shingles on the office roof. This node lies on the roof deck: X runs along the low edge
## from the left end, as seen from behind the office, Y is up off the roof and Z runs down it.

const INCH := LumberMesh.INCH
const TALL := 12.0
const THICK := 0.25
const COLORS: Array[Color] = [Color("4d5763"), Color("58636f"), Color("434c57")]
const UNDERLAY := Color("28333f")
## Rafters and deck under the shingles, in inches.
const DECK := 6.3
const OVERHANG := 12.0

var _roof: ShingleRoof
var _cut := ShingleRoof.Cut.WHOLE
var _rows: Dictionary[int, Node3D] = {}
var _ghosts: Dictionary[int, Node3D] = {}
var _crew: Node3D
var _has_ghosts := false


func _init(roof: ShingleRoof) -> void:
	name = "Shingles"
	_roof = roof
	var slope := OfficeSizes.slope()
	# The low edge is at the back, so turn around and tilt down toward it.
	var turn := Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, slope)
	var eave := Vector3(OfficeSizes.WIDTH / 2.0, OfficeSizes.BACK_TOP, -OfficeSizes.DEPTH)
	transform = Transform3D(turn, eave * INCH)
	translate_object_local(Vector3(0, DECK, OVERHANG) * INCH)
	var size := Vector3(OfficeSizes.WIDTH + 1.0, 0.1, length())
	var sheet := Blueprint.piece(size, Vector3(OfficeSizes.WIDTH / 2.0, 0.05, -length() / 2.0))
	sheet.material_override = Blueprint.painted(size * INCH, UNDERLAY)
	add_child(sheet)
	var lip := Vector3(OfficeSizes.WIDTH + 1.0, 1.2, 0.3)
	var edge := Blueprint.piece(lip, Vector3(OfficeSizes.WIDTH / 2.0, -0.5, 0.15))
	edge.material_override = Blueprint.painted(lip * INCH, Color("d5dade"))
	add_child(edge)


## Up the slope from the low edge to the high one, in inches.
static func length() -> float:
	var rise := OfficeSizes.FRONT_TOP - OfficeSizes.BACK_TOP
	return Vector2(OfficeSizes.DEPTH, rise).length() + OVERHANG * 2.0


## Draw outlines for the rows still to lay, with their joints where this cut puts them.
func show_ghosts(on: bool, cut := ShingleRoof.Cut.WHOLE) -> void:
	_has_ghosts = on
	_cut = cut
	sync()


func row_boxes(laid: bool) -> Dictionary[StringName, AABB]:
	var found: Dictionary[StringName, AABB] = {}
	for row in ShingleRoof.BY_HAND:
		if (row in _roof.laid) != laid or (laid and row == 0 and 1 in _roof.laid):
			continue
		var spot := _ghost_spot(row) if not laid else _ghost_spot(maxi(row, 1))
		var size := Vector3(ShingleRoof.WIDTH, 1.0, ShingleRoof.SHOWING) * INCH
		var middle := Vector3(ShingleRoof.WIDTH / 2.0 * INCH, spot.y, spot.z)
		found[StringName(str(row))] = AABB(middle - size / 2.0, size)
	return found


## Outlines show only the strip that stays in the open. The starter row ends up under the
## first one, so until it is down its outline waits just below the edge.
static func _ghost_spot(row: int) -> Vector3:
	var middle := 4.0 if row == 0 else 0.6 - (row - 0.5) * ShingleRoof.SHOWING
	return Vector3(0, 0.7, middle) * INCH


func sync() -> void:
	for row: int in _rows.keys():
		if not row in _roof.laid:
			_rows[row].queue_free()
			_rows.erase(row)
	for row in _roof.laid:
		if not _rows.has(row):
			_rows[row] = _row(row, _roof.joints(row), true)
			add_child(_rows[row])
	for ghost: Node3D in _ghosts.values():
		ghost.queue_free()
	_ghosts.clear()
	if _has_ghosts:
		for row in ShingleRoof.BY_HAND:
			if not row in _roof.laid:
				_ghosts[row] = _row(row, _joints_if(_cut), false)
				add_child(_ghosts[row])
	if _roof.crew_done and not _crew:
		_crew = _crew_rows()
		add_child(_crew)
	elif not _roof.crew_done and _crew:
		_crew.queue_free()
		_crew = null


static func _joints_if(cut: ShingleRoof.Cut) -> Array[float]:
	var found: Array[float] = []
	var x: float = ShingleRoof.FIRST_PIECE[cut]
	while x < ShingleRoof.WIDTH:
		found.append(x)
		x += ShingleRoof.SHINGLE
	return found


func _row(row: int, joints: Array[float], built: bool) -> Node3D:
	var node := Node3D.new()
	var ends: Array[float] = [0.0]
	ends.append_array(joints)
	ends.append(ShingleRoof.WIDTH)
	for index in ends.size() - 1:
		var size := _size(row, ends[index + 1] - ends[index])
		var piece := Blueprint.piece(size, Vector3.ZERO, built)
		piece.material_override = Blueprint.painted(size * INCH, COLORS[(row + index) % 3])
		piece.transform = _spot(row, (ends[index] + ends[index + 1]) / 2.0)
		if not built:
			size.z = ShingleRoof.SHOWING - 0.4
			piece.mesh.size = size * INCH
			piece.material_override = Blueprint.painted(size * INCH, COLORS[0])
			(piece.material_override as ShaderMaterial).set_shader_parameter(&"beckon", 0.3)
			var middle := (ends[index] + ends[index + 1]) / 2.0 * INCH
			piece.transform = Transform3D(Basis.IDENTITY, _ghost_spot(row) + Vector3(middle, 0, 0))
		Blueprint.show_built(piece, 1.0 if built else 0.0)
		node.add_child(piece)
	return node


static func _size(row: int, wide: float) -> Vector3:
	# The starter is a narrow strip with nothing showing.
	return Vector3(wide - 0.25, THICK, TALL if row > 0 else 7.0)


## Every shingle leans on the row below, so its low edge is the high one.
func _spot(row: int, x: float) -> Transform3D:
	var deep := _size(row, 1.0).z
	var low := 0.6 - maxf(row - 1, 0) * ShingleRoof.SHOWING
	var height := 0.2 if row == 0 else 0.62
	if row > 0 and row < ShingleRoof.BY_HAND - 1 and _is_over_next(row):
		height += 0.5
	var lean := Basis(Vector3.RIGHT, -0.035 if row > 0 else 0.0)
	return Transform3D(lean, Vector3(x, height, low - deep / 2.0) * INCH)


func _is_over_next(row: int) -> bool:
	return row in _roof.laid and row + 1 in _roof.laid and not _roof.laps_over(row + 1)


## The rest of the roof, in a few batches because a phone slows down with many pieces.
func _crew_rows() -> Node3D:
	var node := Node3D.new()
	var spots: Array[Array] = [[], [], []]
	for row in range(ShingleRoof.BY_HAND, _roof.rows()):
		var ends: Array[float] = [0.0]
		ends.append_array(_roof.joints(row))
		ends.append(ShingleRoof.WIDTH)
		for index in ends.size() - 1:
			var spot := _spot(row, (ends[index] + ends[index + 1]) / 2.0)
			var wide := ends[index + 1] - ends[index] - 0.25
			spots[(row + index) % 3].append(spot.scaled_local(Vector3(wide, 1, 1)))
	for index in 3:
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		var box := BoxMesh.new()
		box.size = Vector3(1.0, THICK, TALL) * INCH
		batch.mesh = box
		batch.instance_count = spots[index].size()
		for number in spots[index].size():
			batch.set_instance_transform(number, spots[index][number])
		var drawn := MultiMeshInstance3D.new()
		drawn.multimesh = batch
		var material := Blueprint.lumber(box.size, float(index), Blueprint.BATCHED)
		material.set_shader_parameter(&"paint", COLORS[index])
		drawn.material_override = material
		node.add_child(drawn)
	return node


## Where this row's low edge shows, at this X, in meters.
func _edge(row: int, x: float) -> Vector3:
	return Vector3(x, 1.4, 0.6 - maxf(row - 1, 0) * ShingleRoof.SHOWING) * INCH


## Ways for rain to run down the roof, in this node's space, and whether each gets in.
func rain_paths() -> Array[Array]:
	var found: Array[Array] = []
	var high := Vector3(0, 1.5, -length()) * INCH
	for index in 14:
		var side := Vector3(lerpf(3.0, 93.0, index / 13.0) * INCH, 0, 0)
		var eave := side + Vector3(0, 1.4, 1.5) * INCH
		found.append([PackedVector3Array([side + high, eave, eave + _down(60.0)]), false])
	for leak in _roof.leaks():
		var at := _edge(leak.row, leak.x)
		var start := at - Vector3(0, 0, 10) * INCH
		found.append([PackedVector3Array([start, at, at + _down(DECK + 50.0)]), true])
	return found


## Wet patches on the deck under each leak, in meters.
func stain_spots() -> Array[Vector3]:
	var found: Array[Vector3] = []
	for leak in _roof.leaks():
		found.append(_edge(leak.row, leak.x))
	return found


## Straight down in the world, as seen from the sloping roof.
func _down(inches: float) -> Vector3:
	return transform.basis.inverse() * Vector3.DOWN * inches * INCH
