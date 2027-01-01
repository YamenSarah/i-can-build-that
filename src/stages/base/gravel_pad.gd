class_name GravelPad
extends RefCounted
## A bed of loose gravel, as a grid of heights. Raking carries gravel from high spots to low
## ones and never makes or loses any. All sizes are in inches, and 0 is the height on the plan.

const ACROSS := 24
const DEEP := 20
## The pad is packed in patches, each about as wide as a few hits with a hand tamper.
const PATCHES := Vector2i(4, 3)
const RAKE_HALF := 15.0
## The most gravel one stroke can push along, in inches of height summed over cells.
const RAKE_HOLDS := 90.0
const BITE := 0.75
## Loose gravel goes down this much over a rainy year, and unevenly.
const SETTLES_LEAST := 0.3
const SETTLES_MOST := 1.9

var area: Rect2
var heights := PackedFloat32Array()
var packed: Array[bool] = []
## Gravel in front of the rake right now.
var load := 0.0


func _init(pad_area: Rect2, chance: RandomNumberGenerator) -> void:
	area = pad_area
	heights.resize(ACROSS * DEEP)
	packed.resize(PATCHES.x * PATCHES.y)
	packed.fill(false)
	_dump(chance)


func cell_size() -> Vector2:
	return area.size / Vector2(ACROSS, DEEP)


func cell_middle(index: int) -> Vector2:
	return (
		area.position + (Vector2(index % ACROSS, index / ACROSS) + Vector2(0.5, 0.5)) * cell_size()
	)


## The height at a point, blended between the cells around it.
func height_at(point: Vector2) -> float:
	var spot := (point - area.position) / cell_size() - Vector2(0.5, 0.5)
	spot = spot.clamp(Vector2.ZERO, Vector2(ACROSS - 1.001, DEEP - 1.001))
	var column := int(spot.x)
	var row := int(spot.y)
	var near := lerpf(_cell(column, row), _cell(column + 1, row), spot.x - column)
	var far := lerpf(_cell(column, row + 1), _cell(column + 1, row + 1), spot.x - column)
	return lerpf(near, far, spot.y - row)


func patch_at(point: Vector2) -> int:
	if not area.has_point(point):
		return -1
	var spot := (point - area.position) / area.size * Vector2(PATCHES)
	return int(spot.y) * PATCHES.x + int(spot.x)


func patches_packed() -> int:
	return packed.count(true)


## Drag the rake from one point to the next. High gravel comes along and low spots fill up.
func rake(from: Vector2, to: Vector2) -> void:
	var along := to - from
	var steps := maxi(1, ceili(along.length() / 3.0))
	for step in steps:
		_rake_at(from + along * (step + 1.0) / steps, along.normalized())


## Lift the rake. What it was pushing stays where it stopped.
func drop_load(at: Vector2) -> void:
	if load == 0.0:
		return
	var cells: Array[int] = []
	for index in heights.size():
		if cell_middle(index).distance_to(at) < RAKE_HALF * 1.5:
			cells.append(index)
	if cells.is_empty():
		cells = [_nearest_cell(at)]
	for index in cells:
		heights[index] += load / cells.size()
		_loosen(index, load / cells.size())
	load = 0.0


## Pack one patch. Returns false when it was packed already.
func tamp(patch: int) -> bool:
	if patch < 0 or packed[patch]:
		return false
	packed[patch] = true
	return true


## A year of rain and weight. Packed gravel stays put.
func settle(chance: RandomNumberGenerator) -> void:
	var drop: Array[float] = []
	# One end of a yard is always wetter than the other.
	for patch in packed.size():
		var wet := float(patch % PATCHES.x) / (PATCHES.x - 1)
		drop.append(lerpf(SETTLES_LEAST, SETTLES_MOST, wet) + chance.randf_range(-0.1, 0.1))
	for index in heights.size():
		var patch := patch_at(cell_middle(index))
		if not packed[patch]:
			heights[index] -= drop[patch]


## How much higher the far end of a straight board is than the near one, over eight feet.
## The board lies across the whole pad through this point, along X or along Z.
func rise(through: Vector2, along_x: bool) -> float:
	var start := Vector2(area.position.x + 14.0, through.y)
	var end := Vector2(area.end.x - 14.0, through.y)
	if not along_x:
		start = Vector2(through.x, area.position.y + 14.0)
		end = Vector2(through.x, area.end.y - 14.0)
	return (_around(end) - _around(start)) / start.distance_to(end) * 96.0


## How far the gravel is from flat, as the average miss in inches.
func roughness() -> float:
	var total := 0.0
	for height in heights:
		total += absf(height)
	return total / heights.size()


func _rake_at(at: Vector2, direction: Vector2) -> void:
	var low: Array[int] = []
	var needed := 0.0
	for index in heights.size():
		var off := cell_middle(index) - at
		if absf(off.dot(direction)) > 3.6 or absf(off.cross(direction)) > RAKE_HALF:
			continue
		if heights[index] > 0.0:
			var bite := minf(heights[index] * BITE, RAKE_HOLDS - load)
			heights[index] -= bite
			load += bite
			_loosen(index, bite)
		else:
			low.append(index)
			needed -= heights[index]
	if needed <= 0.0 or load <= 0.0:
		return
	var share := minf(1.0, load / needed)
	for index in low:
		var fill := -heights[index] * share
		heights[index] += fill
		load -= fill
		_loosen(index, fill)
	load = maxf(load, 0.0)


func _loosen(index: int, moved: float) -> void:
	if moved > 0.08:
		packed[patch_at(cell_middle(index))] = false


func _around(point: Vector2) -> float:
	var total := 0.0
	for offset: Vector2 in [
		Vector2.ZERO, Vector2(8, 0), Vector2(-8, 0), Vector2(0, 8), Vector2(0, -8)
	]:
		total += height_at(point + offset)
	return total / 5.0


func _cell(column: int, row: int) -> float:
	return heights[row * ACROSS + column]


func _nearest_cell(at: Vector2) -> int:
	var spot := ((at - area.position) / cell_size()).clamp(
		Vector2.ZERO, Vector2(ACROSS - 1, DEEP - 1)
	)
	return int(spot.y) * ACROSS + int(spot.x)


## The truck leaves a slope and a few heaps.
func _dump(chance: RandomNumberGenerator) -> void:
	var heaps: Array[Vector3] = []
	for heap in 4:
		heaps.append(
			Vector3(
				lerpf(area.position.x, area.end.x, chance.randf_range(0.08, 0.5)),
				lerpf(area.position.y, area.end.y, (heap + chance.randf_range(0.2, 0.8)) / 4.0),
				chance.randf_range(2.6, 4.2)
			)
		)
	var total := 0.0
	for index in heights.size():
		var at := cell_middle(index)
		# Higher on the left and toward the back.
		var height := -0.016 * at.x - 0.010 * (at.y - area.get_center().y)
		for heap in heaps:
			height += heap.z * exp(-at.distance_squared_to(Vector2(heap.x, heap.y)) / 420.0)
		heights[index] = height
		total += height
	for index in heights.size():
		heights[index] -= total / heights.size()
