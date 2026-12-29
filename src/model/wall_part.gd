class_name WallPart
extends RefCounted
## One piece of lumber in a flat wall. All sizes are real, in inches.
## X runs along the wall and Y runs up from the floor.

enum Kind { BOTTOM_PLATE, TOP_PLATE, STUD, KING_STUD, JACK_STUD, WINDOW_POST, BEAM, SILL, CRIPPLE }

## Bending stress framing lumber is allowed to reach in the game, in psi.
## Rounded from common softwood values. This is a teaching number, not a design value.
const BENDING_STRESS := 1000.0

var id: StringName
var kind: Kind
## Position is the lower left corner, because Y points up.
var rect: Rect2
## Size front to back, including every layer.
var depth: float
## Size of one layer: how wide it is front to back, how tall it is, and how many there are.
var layer_width: float
var layer_height: float
var layers: int


static func make(
	part_id: StringName, part_kind: Kind, part_rect: Rect2,
	width := 3.5, height := 1.5, count := 1
) -> WallPart:
	var part := WallPart.new()
	part.id = part_id
	part.kind = part_kind
	part.rect = part_rect
	part.layer_width = width
	part.layer_height = height
	part.layers = count
	part.depth = width * count if part_kind == Kind.BEAM else 3.5
	return part


func copy() -> WallPart:
	return make(id, kind, rect, layer_width, layer_height, layers)


func is_horizontal() -> bool:
	return kind in [Kind.BOTTOM_PLATE, Kind.TOP_PLATE, Kind.BEAM, Kind.SILL]


func left() -> float:
	return rect.position.x


func right() -> float:
	return rect.end.x


func bottom() -> float:
	return rect.position.y


func top() -> float:
	return rect.end.y


func middle() -> Vector2:
	return rect.get_center()


## The bending moment this piece can take, in pound-inches.
## Height counts twice, which is why a beam stands on edge.
func bending_strength() -> float:
	return BENDING_STRESS * layers * layer_width * layer_height * layer_height / 6.0
