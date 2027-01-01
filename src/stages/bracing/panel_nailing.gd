class_name PanelNailing
extends RefCounted
## Nailing one wall panel. The first two nails set the spacing, and the gun repeats it.

const MIN_SPACING := 2.0
const MAX_SPACING := 24.0
const MIDDLE_SPACING := 12.0
const STUD_STEP := 16.0
## Nails go on the chalk lines, this far in from the panel's edge.
const INSET := 0.75

var size: Vector2
## Heights of the nails the player has placed along the panel's edge.
var placed: Array[float] = []
var spacing := 0.0


func _init(panel_size: Vector2) -> void:
	size = panel_size


## Put a nail on the edge at this height. Returns false if it changes nothing.
func tap(height: float) -> bool:
	if spacing > 0.0:
		return false
	height = clampf(snappedf(height, 1.0), 1.0, size.y - 1.0)
	if placed.is_empty():
		placed.append(height)
		return true
	var gap := absf(height - placed[0])
	if gap < MIN_SPACING:
		return false
	placed.append(height)
	spacing = minf(gap, MAX_SPACING)
	return true


func undo() -> bool:
	if placed.is_empty():
		return false
	placed.pop_back()
	spacing = 0.0
	return true


## Put one more nail between every two.
static func closer(from: float) -> float:
	return maxf(MIN_SPACING, from / 2.0)


## Every nail in a panel this size, measured from its lower left corner.
static func nails_for(panel: Vector2, gap: float) -> PackedVector2Array:
	var found := PackedVector2Array()
	if gap <= 0.0:
		return found
	var right := panel.x - INSET
	var top := panel.y - INSET
	for y in _evenly(INSET, top, gap):
		found.append(Vector2(INSET, y))
		found.append(Vector2(right, y))
	for x in _evenly(INSET, right, gap):
		# The corners already have theirs.
		if x > INSET + 0.1 and x < right - 0.1:
			found.append(Vector2(x, INSET))
			found.append(Vector2(x, top))
	var x := STUD_STEP
	while x < right - 4.0:
		for y in _evenly(INSET, top, maxf(gap, MIDDLE_SPACING)):
			if y > INSET + 0.1 and y < top - 0.1:
				found.append(Vector2(x, y))
		x += STUD_STEP
	return found


static func _evenly(from: float, to: float, gap: float) -> PackedFloat32Array:
	var count := maxi(1, ceili((to - from) / gap - 0.01))
	var found := PackedFloat32Array()
	for index in count + 1:
		found.append(lerpf(from, to, float(index) / count))
	return found
