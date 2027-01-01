class_name PanelView
extends Node3D
## The wall panels, their screws and what shows on them: pencil marks at the studs, the depth
## gauge while driving, frost, stains and patches. Sits in the room.

const INCH := Blueprint.INCH
const BOARD := Color("a3aaab")
const MUD := Color("b9bdb9")
const PENCIL := Color("5d6a78")
const THICK := RoomPlan.PANEL_THICK
const FROST := Color(0.90, 0.97, 1.0, 0.96)
const STAIN := Color(0.47, 0.30, 0.12, 0.85)

var _level: CloseUpLevel
var _back := Node3D.new()
var _side := Node3D.new()
var _floor := Node3D.new()
var _boards := Node3D.new()
var _marks := Node3D.new()
var _screws := Node3D.new()
var _gauge := Node3D.new()
var _gauge_fill: MeshInstance3D


func _init(level: CloseUpLevel) -> void:
	_level = level
	_back.transform = RoomView.place_of(RoomView.Surface.BACK)
	_side.transform = RoomView.place_of(RoomView.Surface.SIDE)
	_floor.transform = RoomView.place_of(RoomView.Surface.FLOOR)
	for node: Node3D in [_back, _side, _floor]:
		add_child(node)
	for node: Node3D in [_boards, _marks, _screws, _gauge]:
		_back.add_child(node)
	_build_gauge()
	sync()


func sync() -> void:
	for node: Node in [_boards, _marks, _screws, _side, _floor]:
		RoomView.clear(node)
	_gauge.visible = false
	_draw_faults()
	if not _level.is_closed():
		return
	_hang_back()
	for rect in RoomView.around_hole():
		_side.add_child(RoomView.painted(rect, 0.0, THICK, BOARD))
	if _level.phase == CloseUpLevel.Phase.PANEL:
		_draw_pencil_marks()
	_draw_screws()
	_cover_boxes()
	if _level.phase == CloseUpLevel.Phase.WINTER:
		_draw_frost()


## Move the gauge beside the screw being driven, and show how deep it is.
func show_drive(at: Vector2, sunk: float) -> void:
	_gauge.visible = true
	_gauge.position = Vector3(at.x + 3.0, at.y - 4.0, THICK + 0.4) * INCH
	var tall := clampf(sunk / PanelScrews.DEEPEST, 0.01, 1.0)
	_gauge_fill.scale.y = tall
	_gauge_fill.position.y = 8.0 * tall / 2.0 * INCH
	var good := sunk >= PanelScrews.GOOD_FROM and sunk <= PanelScrews.GOOD_TO
	var color := Blueprint.CHALK if good else Color("6fa0d8")
	if sunk > PanelScrews.GOOD_TO:
		color = Color("e2586b")
	(_gauge_fill.material_override as StandardMaterial3D).albedo_color = color
	_draw_screws()


func hide_drive() -> void:
	_gauge.visible = false


func _build_gauge() -> void:
	_gauge_fill = _flat(Rect2(0, 0, 1.4, 8.0), 0.1, Blueprint.CHALK)
	_gauge.add_child(_flat(Rect2(-0.3, -0.3, 2.0, 8.6), 0.0, Color("0c2a50")))
	_gauge.add_child(_gauge_fill)
	var from := PanelScrews.GOOD_FROM / PanelScrews.DEEPEST * 8.0
	var to := PanelScrews.GOOD_TO / PanelScrews.DEEPEST * 8.0
	for edge: float in [from, to]:
		_gauge.add_child(_flat(Rect2(-0.9, edge - 0.12, 3.2, 0.24), 0.2, Color.WHITE))


func _flat(rect: Rect2, depth: float, color: Color) -> MeshInstance3D:
	var node := RoomView.box(rect, depth, 0.05)
	node.material_override = Blueprint.ink(color)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


## Two sheets side by side, without the parts that have been cut out.
func _hang_back() -> void:
	var tall := RoomPlan.BACK_HEIGHT
	# The crew hangs the second sheet, so at first it is only on the plan.
	var second := _level.phase != CloseUpLevel.Phase.PANEL
	for sheet in 2:
		var start := sheet * 3
		var run := start
		for bay in range(start, start + 4):
			if bay < start + 3 and not bay in _level.opened:
				continue
			if bay > run:
				_hang(run, bay, tall, sheet == 0 or second)
			run = bay + 1
	for bay in _level.patches:
		if not bay in _level.opened:
			var hole := RoomPlan.bay(bay).grow(1.0)
			_boards.add_child(RoomView.painted(hole, THICK, 0.06, MUD))


func _hang(from_bay: int, to_bay: int, tall: float, built: bool) -> void:
	var left := 0.0 if from_bay == 0 else RoomPlan.stud(from_bay)
	var right := RoomPlan.WIDTH if to_bay == RoomPlan.BAYS else RoomPlan.stud(to_bay)
	var rect := Rect2(left, 0.5, right - left, tall - 0.5)
	if built:
		_boards.add_child(RoomView.painted(rect, 0.0, THICK, BOARD))
	else:
		_boards.add_child(RoomView.box(rect, 0.0, THICK, false))


## The studs are hidden now, so builders mark where they are at the top and the bottom.
func _draw_pencil_marks() -> void:
	for stud in 4:
		var x := clampf(RoomPlan.stud(stud), 0.6, RoomPlan.PANEL_WIDTH - 0.6)
		for y: float in [2.0, RoomPlan.BACK_HEIGHT - 6.0]:
			_marks.add_child(_flat(Rect2(x - 0.2, y, 0.4, 4.0), THICK, PENCIL))


func _draw_screws() -> void:
	RoomView.clear(_screws)
	for screw in _level.screws.screws:
		if RoomPlan.bay_at(screw.at.x) in _level.opened:
			continue
		var depth := screw.depth()
		if depth == PanelScrews.Depth.PROUD:
			var out := lerpf(1.6, 0.25, screw.sunk / PanelScrews.GOOD_FROM)
			var head := Rect2(screw.at - Vector2.ONE * 0.5, Vector2.ONE)
			_screws.add_child(RoomView.painted(head, THICK, out, Color("2a2e33")))
		elif depth == PanelScrews.Depth.GOOD:
			var dimple := Rect2(screw.at - Vector2.ONE * 0.9, Vector2.ONE * 1.8)
			_screws.add_child(RoomView.blotch(dimple, THICK + 0.08, Color(0.35, 0.38, 0.42, 0.9)))
		else:
			var torn := Rect2(screw.at - Vector2.ONE * 2.0, Vector2.ONE * 4.0)
			_screws.add_child(RoomView.blotch(torn, THICK + 0.08, Color(0.45, 0.33, 0.22, 1.0)))
			var hole := Rect2(screw.at - Vector2.ONE * 0.5, Vector2.ONE)
			_screws.add_child(_flat(hole, THICK + 0.1, Color("1a1410")))


## The outlet's cover has a small light that shows whether it has power.
func _cover_boxes() -> void:
	if _level.phase == CloseUpLevel.Phase.PANEL:
		return
	for at: Vector2 in [RoomPlan.OUTLET, RoomPlan.SWITCH]:
		var cover := Rect2(at - Vector2(1.8, 2.6), Vector2(3.6, 5.2))
		_boards.add_child(RoomView.painted(cover, THICK, 0.3, Color.WHITE))
	for up: float in [-1.1, 1.1]:
		var slot := Rect2(RoomPlan.OUTLET + Vector2(-0.6, up - 0.5), Vector2(1.2, 1.0))
		_boards.add_child(_flat(slot, THICK + 0.3, Color("3a4250")))
	var light := Rect2(RoomPlan.OUTLET + Vector2(0.9, -0.4), Vector2(0.8, 0.8))
	var color := Color("48d17a") if _level.has_power() else Color("20242b")
	_boards.add_child(_flat(light, THICK + 0.32, color))


func _draw_frost() -> void:
	for bay in _level.shell.cold_bays():
		if bay in _level.opened:
			continue
		_marks.add_child(RoomView.blotch(_frost_on(bay), THICK + 0.15, FROST))
	for gap in _level.shell.open_gaps():
		var on_back := gap.wall == AirGap.Wall.BACK
		for index in range(0, gap.points.size(), 2):
			if gap.sealed[index]:
				continue
			var spot := Rect2(gap.points[index] - Vector2(3.5, 3.5), Vector2(7, 7))
			var frost := RoomView.blotch(spot, THICK + 0.5, FROST)
			(_marks if on_back else _side).add_child(frost)


## Frost forms where the heat gets out, so its place is the clue.
func _frost_on(bay: int) -> Rect2:
	var hole := RoomPlan.bay(bay)
	var batt := _level.shell.batts[bay]
	match batt.fit():
		Batt.Fit.SHORT:
			return Rect2(hole.position, Vector2(hole.size.x, batt.cut_at + 3.0)).grow(1.0)
		Batt.Fit.SQUASHED:
			return Rect2(hole.position, Vector2(hole.size.x, 18.0)).grow(1.0)
		Batt.Fit.OVER_CABLE:
			var low := RoomPlan.CABLE_HEIGHT - 6.0
			return Rect2(hole.position.x, low, hole.size.x, 12.0).grow(1.0)
	return hole


## Damp wood while the walls are open, and a stain once they are closed.
func _draw_faults() -> void:
	# It takes a few weeks for water to come through a new panel.
	if _level.phase == CloseUpLevel.Phase.PANEL:
		return
	for fault in _level.office.faults_left():
		var rect := Rect2(fault.at - Vector2(7, 6), Vector2(14, 12))
		var depth := 0.15 if not _level.is_closed() or fault.opened else THICK + 0.15
		var place: Node3D = _marks
		if fault.place == OfficeFault.Place.SIDE:
			place = _side
		elif fault.place == OfficeFault.Place.FLOOR:
			place = _floor
			depth = 0.15
		if fault.place == OfficeFault.Place.BACK and _level.can_reach(fault.bay()):
			depth = 0.15
		place.add_child(RoomView.blotch(rect, depth, STAIN, 1.0))
		if fault.opened:
			place.add_child(RoomView.box(rect.grow(2.0), depth, 0.1, false))
