class_name CloseUpStage
extends Stage
## Stage 8: connects the rules for closing up to the cutaway room, the finger and the buttons.

const Tool := CloseUpLevel.Tool
const Phase := CloseUpLevel.Phase
const Surface := RoomView.Surface
const INCH := Blueprint.INCH
## A slice this long along the cable splits a strip.
const SLICE := 7.0
## How far from a mark a tap still means it, in inches.
const TAP_REACH := 9.0
## A full bay only gets a new strip from a pull that starts up here.
const TOP_OF_BAY := 48.0
## Inches a pull has to cover. A tap, or a second finger landing, cuts nothing.
const SHORTEST_PULL := 4.0

var level: CloseUpLevel
var tool := Tool.BATT
var room: RoomView

var _insulation: InsulationView
var _cracks: CrackView
var _panels: PanelView
var _snow: SnowView
## The bay a strip is being pulled down in.
var _bay := -1
var _pulled_from := 0.0
var _last := Vector2.INF
var _last_surface := Surface.BACK
## Where the knife went into each bay it is crossing.
var _sliced_bay := -1
var _sliced_from := 0.0
var _drive_at := Vector2.ZERO
var _driven_for := 0.0


func begin() -> void:
	level = CloseUpLevel.new(_office_so_far())
	earlier.visible = false
	room = RoomView.new()
	add_child(room)
	_insulation = InsulationView.new(level)
	room.back.add_child(_insulation)
	_cracks = CrackView.new(level.shell.gaps)
	room.add_child(_cracks)
	_panels = PanelView.new(level)
	room.add_child(_panels)
	_snow = SnowView.new()
	_snow.visible = false
	add_child(_snow)
	level.changed.connect(_refresh)
	level.happened.connect(_on_happened)
	_look_at_wall()
	_refresh()


func _process(delta: float) -> void:
	if level.screws.is_driving():
		_driven_for += delta
		_panels.show_drive(_drive_at, level.screws.hold(_driven_for))


func choose_tool(id: StringName) -> void:
	for each in CloseUpText.TOOLS:
		if CloseUpText.TOOLS[each][0] == id:
			tool = each
	_refresh()


func tap(at: Vector2) -> void:
	match tool:
		Tool.REPAIR:
			_repair(at)
		Tool.SAW:
			_cut(at)


func wants_stroke(at: Vector2) -> bool:
	if not tool in level.tools():
		return false
	var spot := room.touch(camera, at, Surface.BACK)
	match tool:
		Tool.BATT:
			var bay := RoomPlan.bay_at(spot.x)
			if not _is_on_back(spot) or not level.can_reach(bay):
				return false
			return spot.y > TOP_OF_BAY or not level.shell.batts[bay].filled
		Tool.KNIFE:
			return _is_on_back(spot) and absf(spot.y - RoomPlan.CABLE_HEIGHT) < TAP_REACH
		Tool.CAULK:
			return _crack_under(at)
		Tool.DRILL:
			return Rect2(0, 0, RoomPlan.PANEL_WIDTH, RoomPlan.BACK_HEIGHT).has_point(spot)
	return false


func stroke_started(at: Vector2) -> void:
	var spot := room.touch(camera, at, Surface.BACK)
	match tool:
		Tool.BATT:
			_bay = RoomPlan.bay_at(spot.x)
			_pulled_from = spot.y
			_insulation.unroll(_bay, minf(spot.y, RoomPlan.BAY_TOP))
		Tool.KNIFE:
			_sliced_bay = -1
			_slice(spot)
		Tool.CAULK:
			_last = room.touch(camera, at, _last_surface)
			_seal_to(at)
		Tool.DRILL:
			if level.start_screw(spot):
				_drive_at = spot
				_driven_for = 0.0
				sounds.play(&"place", 1.4)


func stroke_moved(at: Vector2) -> void:
	match tool:
		Tool.BATT:
			var spot := room.touch(camera, at, Surface.BACK)
			if _bay >= 0 and spot != Vector2.INF:
				_insulation.unroll(_bay, _cut_height(spot.y))
		Tool.KNIFE:
			_slice(room.touch(camera, at, Surface.BACK))
		Tool.CAULK:
			_seal_to(at)


func stroke_ended(at: Vector2) -> void:
	if _bay >= 0:
		var spot := room.touch(camera, at, Surface.BACK)
		var bay := _bay
		_bay = -1
		_insulation.stop_unrolling()
		if spot != Vector2.INF and absf(spot.y - _pulled_from) >= SHORTEST_PULL:
			level.unroll(bay, _cut_height(spot.y))
	_last = Vector2.INF
	if level.screws.is_driving():
		_panels.hide_drive()
		level.finish_screw(_driven_for)


func test() -> void:
	level.move_on()


func next() -> void:
	if level.phase == Phase.DONE:
		finish(_facts())
	else:
		level.move_on()


func show_flow(_on: bool) -> void:
	_refresh()


func _office_so_far() -> OpenOffice:
	if not state.is_done(&"power") and not state.is_done(&"weather"):
		return OpenOffice.stand_in()
	return OpenOffice.from_facts(
		state.fact(&"power", "bare_studs", []),
		state.fact(&"power", "circuit_works", true),
		state.fact(&"weather", "leaks", [])
	)


func _facts() -> Dictionary:
	var bumps := []
	for bump in level.screws.flaws():
		bumps.append([bump.x, bump.y])
	return {
		"outlet_works": level.has_power(),
		"patches": level.patches.duplicate(),
		"screw_bumps": bumps,
		"warmth": level.temperature,
		"troubles": level.troubles(),
	}


func _is_on_back(spot: Vector2) -> bool:
	return Rect2(0, -2, RoomPlan.WIDTH, RoomPlan.BACK_HEIGHT + 2).has_point(spot)


## A strip can't be cut above where it starts, and it catches on the bottom plate.
func _cut_height(height: float) -> float:
	var cut := clampf(height, RoomPlan.BAY_BOTTOM - Batt.MOST_EXTRA, RoomPlan.BAY_TOP)
	return RoomPlan.BAY_BOTTOM if absf(cut - RoomPlan.BAY_BOTTOM) <= Batt.CLOSE_ENOUGH else cut


func _slice(spot: Vector2) -> void:
	if spot == Vector2.INF or absf(spot.y - RoomPlan.CABLE_HEIGHT) > TAP_REACH:
		_sliced_bay = -1
		return
	var bay := RoomPlan.bay_at(spot.x)
	if bay != _sliced_bay:
		_sliced_bay = bay
		_sliced_from = spot.x
	elif absf(spot.x - _sliced_from) >= SLICE:
		level.split(bay)


func _crack_under(at: Vector2) -> bool:
	for surface: Surface in [Surface.BACK, Surface.SIDE]:
		var spot := room.touch(camera, at, surface)
		if spot != Vector2.INF and level.shell.gap_at(_wall_of(surface), spot):
			_last_surface = surface
			return true
	return false


func _seal_to(at: Vector2) -> void:
	var spot := room.touch(camera, at, _last_surface)
	if spot == Vector2.INF or _last == Vector2.INF:
		return
	level.seal(_wall_of(_last_surface), _last, spot)
	_last = spot


func _wall_of(surface: Surface) -> AirGap.Wall:
	return AirGap.Wall.SIDE if surface == Surface.SIDE else AirGap.Wall.BACK


func _repair(at: Vector2) -> void:
	var spot := room.touch(camera, at, Surface.BACK)
	for stud in level.studs_to_repair():
		if Vector2(RoomPlan.stud(stud), RoomPlan.CABLE_HEIGHT).distance_to(spot) < TAP_REACH:
			level.plate(stud)
			return
	var fault := _fault_under(at, level.faults_to_repair())
	if fault:
		level.repair_fault(fault)


func _cut(at: Vector2) -> void:
	var stain := _fault_under(at, level.stains())
	if stain:
		level.cut_at_stain(stain)
		return
	var spot := room.touch(camera, at, Surface.BACK)
	if _is_on_back(spot):
		level.cut_open(RoomPlan.bay_at(spot.x))


func _fault_under(at: Vector2, faults: Array[OfficeFault]) -> OfficeFault:
	for fault in faults:
		var spot := room.touch(camera, at, fault.place as int as Surface)
		if spot != Vector2.INF and spot.distance_to(fault.at) < TAP_REACH:
			return fault
	return null


func _on_happened(what: CloseUpLevel.Happening) -> void:
	match what:
		CloseUpLevel.Happening.UNROLLED:
			var snug := level.shell.batts[level.last_bay].leak() == 0.0
			sounds.play(&"place", 1.0 if snug else 0.8)
		CloseUpLevel.Happening.SPLIT, CloseUpLevel.Happening.CUT_OPEN:
			sounds.play(&"pull")
			if what == CloseUpLevel.Happening.CUT_OPEN:
				_hand_over_a_tool()
		CloseUpLevel.Happening.REPAIRED:
			sounds.play(&"right")
		CloseUpLevel.Happening.CREW:
			sounds.play(&"hammer")
		CloseUpLevel.Happening.CLOSED:
			sounds.play(&"roof")
			_look_at_panel()
		CloseUpLevel.Happening.SCREWED:
			_sound_of_screw()
		CloseUpLevel.Happening.WINTER:
			sounds.play(&"wind")
			_snow.visible = true
			_look_around()
		CloseUpLevel.Happening.MOVED_ON:
			if level.phase == Phase.SEAL:
				tool = Tool.CAULK
				_look_around()
		CloseUpLevel.Happening.PASSED:
			sounds.play(&"passed" if level.troubles() == 0 else &"goal")


func _sound_of_screw() -> void:
	match level.last_screw:
		PanelScrews.Result.GOOD:
			sounds.play(&"right")
		PanelScrews.Result.TORN:
			sounds.play(&"split")
		PanelScrews.Result.HIT_CABLE:
			sounds.play(&"creak")
		PanelScrews.Result.PROUD:
			sounds.play(&"hit")
		_:
			sounds.play(&"wrong")


## Put the tool that what was just uncovered needs into the player's hand.
func _hand_over_a_tool() -> void:
	if not level.faults_to_repair().is_empty() or not level.studs_to_repair().is_empty():
		tool = Tool.REPAIR
		return
	if not level.last_bay in level.opened:
		return
	match level.shell.batts[level.last_bay].fit():
		Batt.Fit.OVER_CABLE:
			tool = Tool.KNIFE
		Batt.Fit.SHORT, Batt.Fit.SQUASHED, Batt.Fit.EMPTY:
			tool = Tool.BATT


func _look_at_wall() -> void:
	camera.go_to(Vector3(0, 41, -82.0) * INCH, 0.0, deg_to_rad(6.0), 3.3)


func _look_around() -> void:
	var spot := Vector3(-10.0, 41.0, -62.0) * INCH
	camera.go_to(spot, 0.0, deg_to_rad(33.0), RoomView.fit(camera, 3.5), deg_to_rad(13.0))


func _look_at_panel() -> void:
	camera.go_to(Vector3(-22.0, 42.0, -82.0) * INCH, 0.0, deg_to_rad(8.0), 2.8, deg_to_rad(4.0))


func _refresh() -> void:
	var tools := level.tools()
	if not tools.is_empty() and not tool in tools:
		tool = tools[0]
	_insulation.sync()
	_panels.sync()
	_cracks.show_sealant = not level.is_closed()
	_cracks.sync()
	hud.set_message(CloseUpText.message(level, tool))
	hud.set_goals(CloseUpText.goals(level))
	var choices: Array[ToolChoice] = []
	for each in tools:
		choices.append(ToolChoice.make(CloseUpText.TOOLS[each][0], CloseUpText.TOOLS[each][1]))
	hud.set_tools(choices, CloseUpText.TOOLS[tool][0])
	hud.set_main(CloseUpText.main_button(level))
	hud.set_next(CloseUpText.next_button(level))
	hud.set_notes(CloseUpText.notes(level), CloseUpText.NOTHING_YET)
	hud.set_flow("Air view" if Tool.CAULK in tools else "")
	_cracks.show_air = hud.is_flow_on() or (tool == Tool.CAULK and Tool.CAULK in tools)
