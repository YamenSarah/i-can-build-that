class_name RafterShape
extends RefCounted
## The size and outline of a rafter with its two notches, and where it sits. Along a rafter,
## S runs from the front tip to the back tip on its bottom edge, and N straight up into it.

const INCH := Blueprint.INCH
const OVERHANG := 12.0
const THICK := 1.5


static func long() -> float:
	var run := Vector2(OfficeSizes.DEPTH, OfficeSizes.FRONT_TOP - OfficeSizes.BACK_TOP)
	return run.length() + OVERHANG * 2.0


## Where the front notch's inner corner belongs along the rafter.
static func true_spot() -> float:
	return OVERHANG + OfficeSizes.WALL_THICK / 2.0 / cos(OfficeSizes.slope())


static func between_walls() -> float:
	return OfficeSizes.DEPTH / cos(OfficeSizes.slope())


static func outline(offset: float, depth: float) -> PackedVector2Array:
	var points := PackedVector2Array([Vector2.ZERO])
	if depth > 0.0:
		for spot: float in [true_spot() + offset, true_spot() + offset + between_walls()]:
			points.append_array(notch(spot, depth))
	points.append_array(
		[Vector2(long(), 0), Vector2(long(), RafterJob.TALL), Vector2(0, RafterJob.TALL)]
	)
	return points


## A notch's three corners. One cut is level and the other is upright once the rafter slopes.
static func notch(spot: float, depth: float) -> PackedVector2Array:
	var slope := OfficeSizes.slope()
	return PackedVector2Array(
		[
			Vector2(maxf(0.1, spot - depth / tan(slope)), 0),
			Vector2(spot, depth),
			Vector2(spot + depth * tan(slope), 0),
		]
	)


static func mesh(offset: float, depth: float) -> ArrayMesh:
	return piece(outline(offset, depth))


static func piece(points: PackedVector2Array) -> ArrayMesh:
	# S runs toward the back, which is the rafter's own -Z.
	var turn := Basis(Vector3.FORWARD, Vector3.UP, Vector3.RIGHT)
	return Prism.make(points, THICK, Vector2(long(), RafterJob.TALL), turn)


static func wood(seed: float) -> ShaderMaterial:
	return Blueprint.lumber(Vector3(THICK, RafterJob.TALL, long()) * INCH, seed)


## A point on the rafter in its own space, in meters.
static func local(s: float, n: float) -> Vector3:
	return Vector3(0, n - RafterJob.TALL / 2.0, long() / 2.0 - s) * INCH


static func tilt() -> Basis:
	return Basis(Vector3.RIGHT, -OfficeSizes.slope())


## Where a rafter rests when its notch is this deep, in the office's space.
static func resting(x: float, depth: float, above := 0.0) -> Transform3D:
	var corner := Vector3(x, OfficeSizes.FRONT_TOP + above, -OfficeSizes.WALL_THICK / 2.0) * INCH
	return Transform3D(tilt(), corner - tilt() * local(true_spot(), depth))
