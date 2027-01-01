class_name Flashing
extends RefCounted
## The layers that keep rain out of one window. Whatever goes on later sits on the outside,
## so the order they go on decides which way water can run.

enum Layer { SILL, WINDOW, SIDES, HEAD, FLAP }
## Places where one layer should shed water onto the outside of the one before it.
enum Joint { UNDER_WINDOW, SIDE_EDGES, TOP_CORNERS, ABOVE_WINDOW }

## Each joint's inner layer, then the one that has to lap over it.
const LAPS: Dictionary[Joint, Array] = {
	Joint.UNDER_WINDOW: [Layer.SILL, Layer.WINDOW],
	Joint.SIDE_EDGES: [Layer.WINDOW, Layer.SIDES],
	Joint.TOP_CORNERS: [Layer.SIDES, Layer.HEAD],
	Joint.ABOVE_WINDOW: [Layer.HEAD, Layer.FLAP],
}

## What is on, from the innermost layer to the outermost.
var order: Array[Layer] = []


func has(layer: Layer) -> bool:
	return layer in order


func add(layer: Layer) -> bool:
	if has(layer):
		return false
	order.append(layer)
	return true


## Peel a layer off, along with everything that went on over it.
func peel(layer: Layer) -> bool:
	if not has(layer):
		return false
	order.resize(order.find(layer))
	return true


func is_complete() -> bool:
	return order.size() == Layer.size()


## Joints where rain gets behind, from the top of the window down.
func leaks() -> Array[Joint]:
	var found: Array[Joint] = []
	for joint: Joint in [
		Joint.ABOVE_WINDOW, Joint.TOP_CORNERS, Joint.SIDE_EDGES, Joint.UNDER_WINDOW
	]:
		var inner := order.find(LAPS[joint][0])
		var outer := order.find(LAPS[joint][1])
		if inner < 0 or outer < inner:
			found.append(joint)
	return found
