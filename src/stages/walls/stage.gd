class_name WallsStage
extends Stage
## Stage 3, the walls. This runs the window wall: it connects its rules to the 3D walls, the
## camera and the buttons. Then it hands over to RaiseStage for the other walls.

## Where the side wall stands: along the left edge of the front wall, facing left.
const SIDE_AT := Vector3(-46.25 * LumberMesh.INCH, 0.0, -41.75 * LumberMesh.INCH)
const SIDE_FACING := -PI / 2.0

var level := WindowWallLevel.new()
var tool := WallSite.Tool.STUD
## The wall the player is working on.
var wall: WallView
var back_wall: BackWall
## The second half, once the window wall has passed.
var raising: RaiseStage

var _sizes: Dimensions
var _front: WallView
var _side: WallView
var _neighborhood: NeighborhoodView
var _inspector: PersonView
var _nailing: NailingView
## True while a gust plays out, so the words do not give away the result.
var _waiting := false
var _wind: WindView
var _had_gun := false
## Game time, the same clock the ring around a nail follows.
var _clock := 0.0


func _process(delta: float) -> void:
	_clock += delta


func begin() -> void:
	camera.go_to(Vector3(0.0, 1.38, -0.1), 0.0, deg_to_rad(-22.0), 5.0)
	back_wall = BackWall.new(OfficeSizes.WIDTH, OfficeSizes.DEPTH, OfficeSizes.BACK_TOP)
	add_child(back_wall)
	_front = WallView.new(
		level.front, RoofView.new(level.front.plan, OfficeSizes.DEPTH, OfficeSizes.BACK_TOP, false)
	)
	_front.roof.built_changed.connect(back_wall.show_built)
	_add_wall(_front)
	_sizes = Dimensions.new(level.front.plan)
	add_child(_sizes)
	wall = _front
	level.changed.connect(_on_level_changed)
	level.happened.connect(_on_happened)
	_refresh()


func choose_tool(id: StringName) -> void:
	if raising:
		raising.choose_tool(id)
		return
	tool = WindowWallText.TOOL_IDS.find_key(id)
	_refresh()


## Pull the piece under the tap, build in the outline under it, or answer the inspector.
func tap(at: Vector2) -> void:
	if raising:
		raising.tap(at)
		return
	var boxes := wall.spot_boxes
	if level.is_tracing() or tool == WallSite.Tool.PULL:
		boxes = wall.part_boxes()
	var id := Picker.pick(camera, at, wall.global_transform, boxes)
	if level.is_tracing():
		level.trace_through(id)
	elif tool == WallSite.Tool.PULL:
		level.pull(id)
	else:
		level.place(tool, id)


## Hit or fire a nail. This answers the moment the finger lands, so a beat feels right.
func press(at: Vector2) -> void:
	if not raising and level.is_nailing():
		var spot := _nailing.plate_point(camera, at)
		level.tap_nail(spot.x, spot.y, _clock, tool == WallSite.Tool.NAIL_GUN)


func wants_stroke(at: Vector2) -> bool:
	return raising != null and raising.wants_stroke(at)


func stroke_started(at: Vector2) -> void:
	raising.stroke_started(at)


func stroke_moved(at: Vector2) -> void:
	raising.stroke_moved(at)


func stroke_ended(at: Vector2) -> void:
	raising.stroke_ended(at)


func test() -> void:
	if raising:
		raising.test()
	elif level.phase == WindowWallLevel.Phase.NAIL:
		level.nail_or_test()
	else:
		level.set_roof()


func rewind() -> void:
	level.rewind()


func next() -> void:
	if raising:
		raising.next()
	elif level.phase == WindowWallLevel.Phase.DONE:
		_start_raising(_left_out(level.front), _left_out(level.side))
	else:
		level.move_on()


## Clear the window wall away, and bring in all four walls of the office.
func _start_raising(front_out: Array[String], side_out: Array[String]) -> void:
	var facts := {"front_left_out": front_out, "side_left_out": side_out}
	for child in get_children():
		child.process_mode = Node.PROCESS_MODE_DISABLED
		child.queue_free()
		(child as Node3D).visible = false
	_neighborhood = null
	_inspector = null
	_waiting = false
	camera.held_still = false
	raising = RaiseStage.new()
	raising.state = BuildState.new()
	raising.state.record(&"walls", facts)
	raising.camera = camera
	raising.hud = hud
	raising.sounds = sounds
	raising.window_notes = WindowWallText.notes(WindowWallLevel.Phase.DONE)
	raising.finished.connect(func(_facts: Dictionary) -> void: finish(facts))
	add_child(raising)
	raising.begin()


func show_flow(_on: bool) -> void:
	if not raising:
		_show_weight()


## Skip ahead, for trying out the nailing or the other walls.
func shortcut() -> void:
	if level.phase < WindowWallLevel.Phase.NAIL:
		level.skip_to_nailing()
	elif not raising:
		_start_raising([], [String(WallPlan.BEAM)])


## Pieces that belong in a wall but that the player pulled and left out.
func _left_out(site: WallSite) -> Array[String]:
	var found: Array[String] = []
	if not site.beam():
		found.append(String(WallPlan.BEAM))
	for id in site.plan.spots:
		if site.plan.spots[id][0] != WallPart.Kind.WINDOW_POST and not site.parts.has(id):
			found.append(String(id))
	return found


func _add_wall(view: WallView) -> void:
	add_child(view)
	view.roof_landed.connect(func() -> void: sounds.play(&"roof"))
	view.weight_applied.connect(_on_weight_applied.bind(view))
	view.glass_broke.connect(func() -> void: sounds.play(&"glass"))


func _on_weight_applied(view: WallView) -> void:
	if view == wall and view.site.is_broken():
		sounds.play(&"creak")
	if _neighborhood and view == _neighborhood.first():
		_neighborhood.react(view.site.is_broken())


func _on_happened(what: WindowWallLevel.Happening) -> void:
	match what:
		WindowWallLevel.Happening.PLACED:
			sounds.play(&"place")
		WindowWallLevel.Happening.PULLED:
			sounds.play(&"pull")
		WindowWallLevel.Happening.REWOUND:
			sounds.play(&"rewind")
			if level.is_nailing():
				_nailing.put_tools_away()
				_look_at_stud(0.35)
		WindowWallLevel.Happening.TRACED:
			sounds.play(&"right", 1.0 + 0.12 * (level.trace.path.size() - 1))
			if _inspector:
				_inspector.hop(1)
		WindowWallLevel.Happening.TRACED_WRONG:
			sounds.play(&"wrong")
		WindowWallLevel.Happening.GOAL:
			sounds.play(&"goal")
		WindowWallLevel.Happening.MOVED_ON:
			_waiting = false
			_show_phase()
		WindowWallLevel.Happening.NAIL_TAPPED:
			_nailing.show_hit(level.last_hit)
			_play_hit()
			_look_at_stud(0.35)
		WindowWallLevel.Happening.NEXT_STUD:
			_nailing.put_tools_away()
			_look_at_stud(0.5)
		WindowWallLevel.Happening.LAID_DOWN:
			camera.held_still = true
			_front.lay_down(true)
			_look_at_stud(1.6)
		WindowWallLevel.Happening.GUST:
			_waiting = true
			_test_in_the_wind()


func _play_hit() -> void:
	var nail: NailJob.Nail = null if level.nails.nails.is_empty() else level.nails.nails[-1]
	match level.last_hit:
		NailJob.Hit.STARTED, NailJob.Hit.CLEAN, NailJob.Hit.WEAK:
			# The note drops as the nail goes in.
			sounds.play(&"hit", 1.35 - 0.45 * nail.sunk)
		NailJob.Hit.RUSHED:
			sounds.play(&"hit", 1.6)
		NailJob.Hit.BENT:
			sounds.play(&"bend")
		NailJob.Hit.PULLED:
			sounds.play(&"pull")
		NailJob.Hit.SUNK, NailJob.Hit.FIRED:
			sounds.play(&"gun" if level.last_hit == NailJob.Hit.FIRED else &"hit", 0.85)
			if nail.fault == NailJob.Fault.SPLIT:
				sounds.play(&"split")
			elif nail.fault == NailJob.Fault.MISSED_STUD:
				sounds.play(&"wrong")
			else:
				sounds.play(&"right", 1.0 + 0.06 * minf(level.nails.streak - 1, 12))
	if level.last_hit != NailJob.Hit.NOWHERE:
		Input.vibrate_handheld(15)


## Bring the end of the current stud up close.
func _look_at_stud(seconds: float) -> void:
	var stud := Vector2(level.nails.centers[level.nails.current], level.front.plan.plate_top())
	var flat := LumberMesh.to_local_point(level.front.plan, stud)
	var spot := Vector3(flat.x, 0.05, flat.y)
	if spot.is_equal_approx(camera.focus) and camera.distance < 1.0:
		return
	var upright := camera.keep_aspect == Camera3D.KEEP_WIDTH
	camera.go_to(spot, 0.0, 0.12, 0.42 if upright else 0.34, deg_to_rad(24.0), seconds)


func _look_at_front(seconds := OrbitCamera.GLIDE) -> void:
	camera.held_still = false
	camera.go_to(Vector3(0.0, 1.45, 0.0), 0.0, deg_to_rad(-22.0), 5.6, deg_to_rad(9.0), seconds)


## Stand the wall up if it is lying down, let the roof land, then blow.
func _test_in_the_wind() -> void:
	var testing := level
	_nailing.put_tools_away()
	_look_at_front()
	if _front.is_laid_down():
		_front.lay_down(false)
		# A tween stops with the stage while the player is at the tool chest.
		var standing := create_tween()
		standing.tween_interval(2.2)
		await standing.finished
	if raising or testing != level or level.phase != WindowWallLevel.Phase.NAIL:
		return
	sounds.play(&"wind")
	_wind.blow(WallView.GUST_SECONDS)
	_front.blow_gust(level.nails.loose())


func _on_gust_over() -> void:
	if level.phase != WindowWallLevel.Phase.NAIL:
		return
	sounds.play(&"goal" if level.nails.loose().is_empty() else &"creak")
	_waiting = false
	_refresh()


## Bring in what this part of the level needs, and look at it.
func _show_phase() -> void:
	match level.phase:
		WindowWallLevel.Phase.NAIL:
			# The wall is about to lie down where these are drawn.
			_sizes.visible = false
			_nailing = NailingView.new(level.front.plan, level.nails)
			_front.site = level.front
			_front.frame.add_child(_nailing)
			_front.gust_over.connect(_on_gust_over)
			_wind = WindView.new()
			add_child(_wind)
			add_child(NailingView.blocks())
			_look_at_front()
		WindowWallLevel.Phase.SIDE:
			_side = WallView.new(level.side)
			_side.position = SIDE_AT
			_side.rotation.y = SIDE_FACING
			_side.add_child(SideInfill.new(level.side.plan, level.front.plan.plate_top()))
			_add_wall(_side)
			wall = _side
			sounds.play(&"hammer")
			camera.go_to(Vector3(-1.2, 1.5, -1.05), SIDE_FACING, deg_to_rad(24.0), 5.2)
		WindowWallLevel.Phase.CREW:
			_neighborhood = NeighborhoodView.new(level.door)
			add_child(_neighborhood)
			var first := _neighborhood.first()
			first.roof_landed.connect(func() -> void: sounds.play(&"roof"))
			first.weight_applied.connect(_on_weight_applied.bind(first))
			first.glass_broke.connect(func() -> void: sounds.play(&"glass"))
			wall = first
			sounds.play(&"hammer")
			var spot := NeighborhoodView.FIRST_AT + Vector3(0.7, 1.35, -0.2)
			camera.go_to(spot, 0.0, deg_to_rad(-30.0), 6.4)
		WindowWallLevel.Phase.INSPECT:
			if not _inspector:
				_inspector = PersonView.new(Color(0.93, 0.93, 0.90), Color.WHITE, true)
				_inspector.stand_at(Vector3(1.6, -0.26, 0.35), -1.9)
				add_child(_inspector)
			wall = _front
			camera.go_to(Vector3(0.15, 1.6, 0.0), 0.0, deg_to_rad(-14.0), 5.4)
		WindowWallLevel.Phase.DONE:
			sounds.play(&"passed")
			_inspector.hop(3)
	tool = WallSite.Tool.PULL


func _on_level_changed() -> void:
	# Once the wall works, the point is to take it apart.
	var nothing_to_add := level.spots_for(tool).is_empty()
	if level.is_nailing():
		_choose_nailing_tool()
	elif level.site().outcome == WallSite.Outcome.HOLDS and nothing_to_add:
		tool = WallSite.Tool.PULL
	elif level.phase == WindowWallLevel.Phase.FIX and nothing_to_add:
		if not level.site().is_broken() and tool != WallSite.Tool.PULL:
			tool = WallSite.Tool.STUD
	if level.is_nailing():
		_nailing.sync()
	elif _neighborhood and wall == _neighborhood.first():
		_neighborhood.sync()
	else:
		wall.sync()
	_refresh()


## Hand over the nail gun once when it arrives. After that the player chooses.
func _choose_nailing_tool() -> void:
	if tool != WallSite.Tool.HAMMER and tool != WallSite.Tool.NAIL_GUN:
		tool = WallSite.Tool.NAIL_GUN if level.nails.has_gun else WallSite.Tool.HAMMER
	if level.nails.has_gun and not _had_gun:
		_had_gun = true
		tool = WallSite.Tool.NAIL_GUN


func _refresh() -> void:
	for view: WallView in [_front, _side, _neighborhood.first() if _neighborhood else null]:
		if view:
			var spots: Dictionary[StringName, WallPart] = {}
			if view == wall:
				spots = level.spots_for(tool)
			view.show_spots(spots)
	if level.is_tracing():
		_front.show_trace(level.trace.asked, level.trace.path)
	else:
		_front.show_trace(&"", [])
	_write_hud()
	if _waiting:
		hud.wait_with("Here it comes.")
	_show_weight()


func _write_hud() -> void:
	hud.set_message(WindowWallText.message(level))
	hud.set_goals(WindowWallText.goals(level))
	var choices: Array[ToolChoice] = []
	for each in WallSite.Tool.values() as Array[WallSite.Tool]:
		if each in level.tools():
			var needs_spot := not (
				each in [WallSite.Tool.PULL, WallSite.Tool.HAMMER, WallSite.Tool.NAIL_GUN]
			)
			var usable := not needs_spot or not level.spots_for(each).is_empty()
			usable = usable and not level.site().is_broken()
			choices.append(
				ToolChoice.make(
					WindowWallText.TOOL_IDS[each], WindowWallText.TOOL_NAMES[each], usable
				)
			)
	hud.set_tools(choices, WindowWallText.TOOL_IDS[tool])
	hud.set_main(WindowWallText.roof_button(level) if level.can_use_roof_button() else "")
	var is_done := level.phase == WindowWallLevel.Phase.DONE
	hud.set_next(WindowWallText.next_button(level) if level.can_move_on() or is_done else "")
	hud.set_rewind(not choices.is_empty(), level.can_rewind())
	# Seeing the answer would spoil the inspector's question.
	var spoils := level.is_tracing() and not level.trace.is_finished()
	hud.set_flow("Weight view", not spoils and not level.is_nailing())
	hud.set_notes(WindowWallText.notes(level.phase), WindowWallText.NOTHING_YET)
	var skips_to := "nailing" if level.phase < WindowWallLevel.Phase.NAIL else "the door wall"
	hud.set_shortcut("Skip to " + skips_to)


## Weight view shows the wall being worked on. It stays off while the inspector waits.
func _show_weight() -> void:
	var on := hud.is_flow_on()
	_front.set_weight_view(on and wall == _front)
	if _side:
		_side.set_weight_view(on and wall == _side)
	if _neighborhood:
		_neighborhood.set_weight_view(on and wall == _neighborhood.first())
