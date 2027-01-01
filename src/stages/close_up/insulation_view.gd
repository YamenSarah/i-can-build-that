class_name InsulationView
extends Node3D
## The strips of insulation in the back wall, and the cable and boxes they have to fit around.
## Sits in the back wall's space.

const INCH := Blueprint.INCH
const FLUFF := preload("res://shaders/fluff.gdshader")
const PINK := Color(0.93, 0.62, 0.68)
const CABLE := Color("f2d541")
const STEEL := Color("b9c4cc")
const BOX_BLUE := Color("2f6fb5")
const DEEP := RoomPlan.STUD_DEPTH
## How far above and below the cable a strip is squashed when it runs over it.
const DENT := 5.0

var _level: CloseUpLevel
var _bays: Array[Node3D] = []
var _plates := Node3D.new()
## The strip being unrolled, before it is cut.
var _rolling := -1
var _roll_to := 0.0


func _init(level: CloseUpLevel) -> void:
	_level = level
	for index in RoomPlan.BAYS:
		var bay := Node3D.new()
		add_child(bay)
		_bays.append(bay)
	add_child(_plates)
	_lay_cable()
	sync()


## Show a strip hanging down to this height while the finger pulls it.
func unroll(bay: int, height: float) -> void:
	_rolling = bay
	_roll_to = height
	_draw_bay(bay)


func stop_unrolling() -> void:
	var bay := _rolling
	_rolling = -1
	if bay >= 0:
		_draw_bay(bay)


func sync() -> void:
	for index in RoomPlan.BAYS:
		_draw_bay(index)
	_draw_plates()


func _draw_bay(index: int) -> void:
	var node := _bays[index]
	RoomView.clear(node)
	# Behind a closed panel nobody sees it, so leave it out.
	if _level.is_closed() and not index in _level.opened:
		return
	var hole := RoomPlan.bay(index)
	if index == _rolling:
		_strip(node, hole, maxf(_roll_to, 0.5), DEEP - 0.3)
		var roll := _fluff(Rect2(hole.position.x, _roll_to - 2.5, hole.size.x, 5.0), -1.5, 5.0)
		node.add_child(roll)
		return
	var batt := _level.shell.batts[index]
	if not batt.filled:
		if _level.phase == CloseUpLevel.Phase.INSULATE or index in _level.opened:
			node.add_child(_outline(hole.grow(-0.5)))
		return
	match batt.fit():
		Batt.Fit.SQUASHED:
			# Too long, so the bottom buckles out of the bay.
			_strip(node, hole, 16.0, DEEP - 0.3)
			for fold in 3:
				var rect := Rect2(hole.position.x, 1.5 + fold * 4.8, hole.size.x, 4.8)
				node.add_child(_fluff(rect, -DEEP + 1.0 + (fold % 2) * 1.2, 3.6))
		_:
			if batt.crosses_cable_now() and not batt.split:
				_strip(node, hole, RoomPlan.CABLE_HEIGHT + DENT, DEEP - 0.3)
				var dent := Rect2(
					hole.position.x, RoomPlan.CABLE_HEIGHT - DENT, hole.size.x, DENT * 2
				)
				node.add_child(_fluff(dent, -DEEP + 0.1, 1.0))
				var under := Rect2(hole.position, Vector2(hole.size.x, 0.0))
				under.end.y = RoomPlan.CABLE_HEIGHT - DENT
				under.position.y = batt.cut_at
				under.size.y = RoomPlan.CABLE_HEIGHT - DENT - batt.cut_at
				if under.size.y > 0.0:
					node.add_child(_fluff(under, -DEEP + 0.1, DEEP - 0.3))
			else:
				_strip(node, hole, batt.cut_at, DEEP - 0.3)
				if batt.split:
					var slit := Rect2(
						hole.position.x, RoomPlan.CABLE_HEIGHT - 0.25, hole.size.x, 0.5
					)
					node.add_child(RoomView.painted(slit, -0.3, 0.15, PINK.darkened(0.45)))


## The strip on the plan, as chalk lines, so the cable behind it still shows.
func _outline(rect: Rect2) -> MultiMeshInstance3D:
	var points := PackedVector3Array()
	var ends := Vector2(rect.end.x, rect.position.y)
	var starts := Vector2(rect.position.x, rect.end.y)
	for pair: Array in [
		[rect.position, ends],
		[ends, rect.end],
		[rect.end, starts],
		[starts, rect.position],
		[rect.position, rect.end],
		[ends, starts],
	]:
		for at: Vector2 in pair:
			points.append(Vector3(at.x, at.y, -1.2) * INCH)
	return Blueprint.lines(points, 0.005)


## A strip from the top of the bay down to this height.
func _strip(node: Node3D, hole: Rect2, down_to: float, thick: float) -> void:
	var rect := Rect2(hole.position.x, down_to, hole.size.x, hole.end.y - down_to)
	if rect.size.y > 0.5:
		node.add_child(_fluff(rect, -DEEP + 0.1, thick))


func _fluff(rect: Rect2, depth: float, thick: float) -> MeshInstance3D:
	var node := RoomView.box(rect, depth, thick)
	var material := ShaderMaterial.new()
	material.shader = FLUFF
	material.set_shader_parameter(&"color", PINK)
	material.set_shader_parameter(&"size", (node.mesh as BoxMesh).size)
	node.material_override = material
	return node


func _lay_cable() -> void:
	var y := RoomPlan.CABLE_HEIGHT - 0.3
	add_child(RoomView.painted(Rect2(0, y, RoomPlan.OUTLET.x, 0.6), -2.0, 0.6, CABLE))
	var up := Rect2(
		RoomPlan.stud(6) - 1.3, RoomPlan.SWITCH.y, 0.5, RoomPlan.BAY_TOP - RoomPlan.SWITCH.y
	)
	add_child(RoomView.painted(up, -1.5, 0.5, CABLE))
	for at: Vector2 in [RoomPlan.OUTLET, RoomPlan.SWITCH]:
		var rect := Rect2(at - Vector2(1.5, 2.0), Vector2(3.0, 4.0))
		add_child(RoomView.painted(rect, -2.6, 3.0, BOX_BLUE))
		add_child(RoomView.painted(rect.grow(-0.4), 0.38, 0.1, Color("16324f")))


## A steel plate guards the cable at each stud. Without one, the cable shows through a notch.
func _draw_plates() -> void:
	RoomView.clear(_plates)
	for stud in RoomPlan.CABLE_STUDS:
		if _level.is_closed() and not (stud in _level.opened or stud - 1 in _level.opened):
			continue
		var at := Vector2(RoomPlan.stud(stud), RoomPlan.CABLE_HEIGHT)
		if stud in _level.screws.plates:
			var plate := Rect2(at - Vector2(0.75, 2.5), Vector2(1.5, 5.0))
			_plates.add_child(RoomView.painted(plate, 0.0, 0.12, STEEL))
			continue
		var notch := Rect2(at - Vector2(0.75, 0.7), Vector2(1.5, 1.4))
		_plates.add_child(RoomView.painted(notch, 0.0, 0.05, Color("3b2a18")))
		_plates.add_child(
			RoomView.painted(Rect2(at - Vector2(0.75, 0.3), Vector2(1.5, 0.6)), 0.05, 0.1, CABLE)
		)
		if stud in _level.screws.cable_hits:
			_plates.add_child(
				RoomView.blotch(
					Rect2(at - Vector2(3, 3), Vector2(6, 6)), 0.3, Color(0.05, 0.04, 0.04, 0.9)
				)
			)
