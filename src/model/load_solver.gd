class_name LoadSolver
extends RefCounted
## Follows weight down through a wall, piece by piece, until it reaches the ground.
##
## The rules are simple on purpose, so the same wall always gives the same readable result:
##  - Weight only passes down through wood that touches wood. Nails alone hold nothing up.
##  - A horizontal part shares each load between the nearest supports on either side.
##  - It fails if the bending is more than its size can take.
## This teaches why parts exist. It is not an engineering calculation.

const TOUCH := 0.05
## Bearing wider than this counts as resting along a length, not on one point.
const POINT_BEARING := 4.0
## A load this close to a support goes straight into it.
const NEAR := 0.8
const FAILED_SAG := 9.0
const FULL_LOAD_SAG := 0.5


class Support:
	var part: WallPart
	var from_x: float
	var to_x: float


class Arrival:
	var x: float
	var y: float
	var pounds: float


var _parts: Array[WallPart]
var _report := LoadReport.new()
var _standing: Dictionary[StringName, bool] = {}
var _supports: Dictionary[StringName, Array] = {}
var _arrivals: Dictionary[StringName, Array] = {}
var _spans: Dictionary[StringName, Array] = {}
var _wall_width := 0.0


static func solve(parts: Array[WallPart], loads: Array[PointLoad]) -> LoadReport:
	var solver := LoadSolver.new()
	return solver._run(parts, loads)


func _run(parts: Array[WallPart], loads: Array[PointLoad]) -> LoadReport:
	_parts = parts.duplicate()
	_parts.sort_custom(func(a: WallPart, b: WallPart) -> bool: return a.bottom() < b.bottom())
	for part in _parts:
		_wall_width = maxf(_wall_width, part.right())
		_arrivals[part.id] = []
		_spans[part.id] = []
	# Lowest first: a part stands if what is under it stands.
	for part in _parts:
		_supports[part.id] = _find_supports(part)
		_standing[part.id] = _can_stand(part)
		if not _standing[part.id]:
			_report.falling.append(part.id)
	for point in loads:
		if _arrivals.has(point.part_id):
			if not point.part_id in _report.landed_on:
				_report.landed_on.append(point.part_id)
			_arrive(point.part_id, point.x, _part(point.part_id).top() + 4.0, point.pounds)
	# Highest first: hand the weight down.
	for index in range(_parts.size() - 1, -1, -1):
		_pass_down(_parts[index])
	for part in _parts:
		if part.is_horizontal() and _standing[part.id]:
			_report.deflection[part.id] = _deflect(part)
	return _report


func _part(id: StringName) -> WallPart:
	for part in _parts:
		if part.id == id:
			return part
	return null


func _on_ground(part: WallPart) -> bool:
	return part.bottom() <= TOUCH


func _find_supports(part: WallPart) -> Array:
	var found: Array[Support] = []
	for other in _parts:
		if other == part or absf(other.top() - part.bottom()) > TOUCH:
			continue
		var from_x := maxf(part.left(), other.left())
		var to_x := minf(part.right(), other.right())
		if to_x - from_x < 0.2 or not _standing.get(other.id, false):
			continue
		var support := Support.new()
		support.part = other
		support.from_x = from_x
		support.to_x = to_x
		if to_x - from_x <= POINT_BEARING:
			support.from_x = (from_x + to_x) / 2.0
			support.to_x = support.from_x
		found.append(support)
	found.sort_custom(func(a: Support, b: Support) -> bool: return a.from_x < b.from_x)
	return found


func _can_stand(part: WallPart) -> bool:
	if _on_ground(part):
		return true
	var supports := _supports[part.id]
	if supports.is_empty():
		return false
	if not part.is_horizontal():
		return true
	# A horizontal part tips off a single point, so it needs holding on both sides of its middle.
	var middle := part.middle().x
	return supports.front().from_x <= middle and supports.back().to_x >= middle


func _arrive(id: StringName, x: float, y: float, pounds: float) -> void:
	var arrival := Arrival.new()
	arrival.x = x
	arrival.y = y
	arrival.pounds = pounds
	_arrivals[id].append(arrival)
	_report.carried[id] = _report.carried_by(id) + pounds


func _pass_down(part: WallPart) -> void:
	var arrivals := _arrivals[part.id]
	if arrivals.is_empty():
		return
	if not part.is_horizontal():
		_pass_down_post(part, arrivals)
		return
	var y := part.middle().y
	for arrival: Arrival in arrivals:
		if absf(arrival.y - y) > TOUCH:
			_flow(part.id, Vector2(arrival.x, arrival.y), Vector2(arrival.x, y), arrival.pounds)
	if not _standing[part.id]:
		_fail(part, LoadReport.Cause.COLLAPSE, part.left(), part.right(), INF)
		_strand(part, arrivals)
		return
	if _on_ground(part):
		for arrival: Arrival in arrivals:
			_flow(part.id, Vector2(arrival.x, y), Vector2(arrival.x, -4.0), arrival.pounds)
			_report.ground_pounds += arrival.pounds
		return
	_bridge(part, arrivals)


func _pass_down_post(part: WallPart, arrivals: Array) -> void:
	var pounds := 0.0
	for arrival: Arrival in arrivals:
		pounds += arrival.pounds
	var x := part.middle().x
	var start := Vector2(x, arrivals[0].y)
	var supports := _supports[part.id]
	if _on_ground(part):
		_flow(part.id, start, Vector2(x, -4.0), pounds)
		_report.ground_pounds += pounds
		return
	var below: WallPart = supports[0].part
	var end := Vector2(x, below.middle().y if below.is_horizontal() else below.top())
	_flow(part.id, start, end, pounds)
	_hand_to(part, below, x, end.y, pounds)


## Share loads on a horizontal part between the supports on either side of each load.
func _bridge(part: WallPart, arrivals: Array) -> void:
	var supports := _supports[part.id]
	var gaps: Dictionary[int, Array] = {}
	for arrival: Arrival in arrivals:
		var direct := _support_under(supports, arrival.x)
		if direct:
			_hand_over(part, direct, arrival.x, arrival.x, arrival.pounds)
			continue
		var gap := 0
		while gap < supports.size() and supports[gap].from_x < arrival.x:
			gap += 1
		if not gaps.has(gap):
			gaps[gap] = []
		gaps[gap].append(arrival)
	for gap: int in gaps:
		var left: Support = supports[gap - 1] if gap > 0 else null
		var right: Support = supports[gap] if gap < supports.size() else null
		_carry_gap(part, left, right, gaps[gap])


func _support_under(supports: Array, x: float) -> Support:
	for support: Support in supports:
		if x >= support.from_x - NEAR and x <= support.to_x + NEAR:
			return support
	return null


func _carry_gap(part: WallPart, left: Support, right: Support, arrivals: Array) -> void:
	var span := LoadReport.Span.new()
	var moment := 0.0
	if left and right:
		span.from_x = left.to_x
		span.to_x = right.from_x
		moment = _bending_between(span.from_x, span.to_x, arrivals)
	else:
		# The part sticks out past its last support.
		span.held_side = -1 if left else 1
		span.from_x = left.to_x if left else part.left()
		span.to_x = part.right() if left else right.from_x
		var held_x := span.from_x if left else span.to_x
		for arrival: Arrival in arrivals:
			moment += arrival.pounds * absf(arrival.x - held_x)
	span.ratio = moment / part.bending_strength()
	_spans[part.id].append(span)
	if span.ratio > 1.0:
		_fail(part, _bending_cause(part, span), span.from_x, span.to_x, span.ratio)
		_strand(part, arrivals)
		return
	for arrival: Arrival in arrivals:
		if left and right:
			var share := (arrival.x - span.from_x) / (span.to_x - span.from_x)
			_hand_over(part, left, arrival.x, span.from_x, arrival.pounds * (1.0 - share))
			_hand_over(part, right, arrival.x, span.to_x, arrival.pounds * share)
		elif left:
			_hand_over(part, left, arrival.x, span.from_x, arrival.pounds)
		else:
			_hand_over(part, right, arrival.x, span.to_x, arrival.pounds)


## Largest bending moment in a part held at both ends.
func _bending_between(from_x: float, to_x: float, arrivals: Array) -> float:
	var left_push := 0.0
	for arrival: Arrival in arrivals:
		left_push += arrival.pounds * (to_x - arrival.x) / (to_x - from_x)
	var worst := 0.0
	for spot: Arrival in arrivals:
		var moment := left_push * (spot.x - from_x)
		for arrival: Arrival in arrivals:
			if arrival.x < spot.x:
				moment -= arrival.pounds * (spot.x - arrival.x)
		worst = maxf(worst, moment)
	return worst


func _hand_over(
	part: WallPart, support: Support, from_x: float, to_x: float, pounds: float
) -> void:
	var y := part.middle().y
	if absf(from_x - to_x) > TOUCH:
		_flow(part.id, Vector2(from_x, y), Vector2(to_x, y), pounds)
	_hand_to(part, support.part, to_x, y, pounds)


func _hand_to(part: WallPart, below: WallPart, x: float, y: float, pounds: float) -> void:
	if pounds > 0.5:
		var next: Array = _report.handoffs.get_or_add(part.id, [])
		if not below.id in next:
			next.append(below.id)
	_arrive(below.id, x, y, pounds)


func _bending_cause(part: WallPart, span: LoadReport.Span) -> LoadReport.Cause:
	if part.kind == WallPart.Kind.BEAM:
		return LoadReport.Cause.BEAM_TOO_SMALL
	if part.kind == WallPart.Kind.SILL:
		return LoadReport.Cause.SILL_OVERLOADED
	for other in _parts:
		if (
			other.kind == WallPart.Kind.BEAM
			and not _standing[other.id]
			and other.left() < span.to_x
			and other.right() > span.from_x
		):
			return LoadReport.Cause.BEAM_NOT_SUPPORTED
	return LoadReport.Cause.GAP_TOO_WIDE


func _fail(
	part: WallPart, cause: LoadReport.Cause, from_x: float, to_x: float, ratio: float
) -> void:
	var failure := LoadReport.Failure.new()
	failure.part_id = part.id
	failure.cause = cause
	failure.from_x = from_x
	failure.to_x = to_x
	failure.ratio = ratio
	_report.failures.append(failure)


func _strand(part: WallPart, arrivals: Array) -> void:
	for arrival: Arrival in arrivals:
		var item := LoadReport.Stranded.new()
		item.part_id = part.id
		item.at = Vector2(arrival.x, part.middle().y)
		item.pounds = arrival.pounds
		_report.stranded.append(item)


func _flow(id: StringName, from: Vector2, to: Vector2, pounds: float) -> void:
	var flow := LoadReport.Flow.new()
	flow.part_id = id
	flow.from = from
	flow.to = to
	flow.pounds = pounds
	_report.flows.append(flow)


func _deflect(part: WallPart) -> PackedFloat32Array:
	var result := PackedFloat32Array()
	result.resize(LoadReport.SAMPLES)
	if _on_ground(part):
		return result
	for index in LoadReport.SAMPLES:
		var x := _wall_width * index / (LoadReport.SAMPLES - 1)
		result[index] = _support_drop(part, x) + _bend_at(part, x)
	return result


## How far the things underneath have moved down at x.
func _support_drop(part: WallPart, x: float) -> float:
	var left_x := -INF
	var right_x := INF
	var left_drop := 0.0
	var right_drop := 0.0
	for support: Support in _supports[part.id]:
		if x >= support.from_x and x <= support.to_x:
			return _drop_of(support.part, x)
		if support.to_x < x and support.to_x > left_x:
			left_x = support.to_x
			left_drop = _drop_of(support.part, support.to_x)
		if support.from_x > x and support.from_x < right_x:
			right_x = support.from_x
			right_drop = _drop_of(support.part, support.from_x)
	if left_x == -INF:
		return right_drop
	if right_x == INF:
		return left_drop
	return lerpf(left_drop, right_drop, (x - left_x) / (right_x - left_x))


func _drop_of(part: WallPart, x: float) -> float:
	if part.is_horizontal():
		return sample(_report.deflection.get(part.id, PackedFloat32Array()), x, _wall_width)
	if _on_ground(part):
		return 0.0
	return _drop_of(_supports[part.id][0].part, part.middle().x)


func _bend_at(part: WallPart, x: float) -> float:
	for span: LoadReport.Span in _spans[part.id]:
		if x < span.from_x or x > span.to_x:
			continue
		var amount := FAILED_SAG if span.ratio > 1.0 else FULL_LOAD_SAG * span.ratio
		var along := (x - span.from_x) / (span.to_x - span.from_x)
		if span.held_side == 0:
			return amount * sin(PI * along)
		return amount * pow(along if span.held_side < 0 else 1.0 - along, 2.0)
	return 0.0


## Read a deflection curve at any x along the wall.
static func sample(curve: PackedFloat32Array, x: float, wall_width: float) -> float:
	if curve.is_empty():
		return 0.0
	var position := clampf(x / wall_width, 0.0, 1.0) * (curve.size() - 1)
	var index := mini(int(position), curve.size() - 2)
	return lerpf(curve[index], curve[index + 1], position - index)
