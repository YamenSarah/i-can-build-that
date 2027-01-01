class_name WindowWallGame
extends Node3D
## Connects the level's rules to the 3D walls, the camera, the buttons and the sounds.

## Where the side wall stands: along the left edge of the front wall, facing left.
const SIDE_AT := Vector3(-46.25 * LumberMesh.INCH, 0.0, -41.75 * LumberMesh.INCH)
const SIDE_FACING := -PI / 2.0

var level: WindowWallLevel
var tool := WallSite.Tool.STUD
## The wall the player is working on.
var wall: WallView
var camera := OrbitCamera.new()
var hud := Hud.new()
var sounds := SiteSounds.new()

var _ground := SiteView.new()
## Everything that a restart throws away.
var _stage: Node3D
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


func _ready() -> void:
	add_child(_ground)
	add_child(camera)
	add_child(hud)
	add_child(sounds)
	camera.tapped.connect(tap)
	camera.pressed.connect(tap_nail)
	hud.skip_pressed.connect(_skip_to_nailing)
	hud.tool_chosen.connect(choose_tool)
	hud.roof_pressed.connect(_use_roof_button)
	hud.rewind_pressed.connect(func() -> void: level.rewind())
	hud.next_pressed.connect(func() -> void: level.move_on())
	hud.weight_toggled.connect(func(_on: bool) -> void: _show_weight())
	hud.sound_toggled.connect(func(on: bool) -> void: sounds.muted = not on)
	hud.restart_pressed.connect(start)
	start()


func _process(delta: float) -> void:
	_clock += delta


func start() -> void:
	if _stage:
		# It lasts until the end of the frame, and must not redraw the back wall meanwhile.
		_stage.process_mode = Node.PROCESS_MODE_DISABLED
		_stage.queue_free()
		camera.go_to(Vector3(0.0, 1.38, -0.1), 0.0, deg_to_rad(-22.0), 5.0)
	_side = null
	_neighborhood = null
	_inspector = null
	_nailing = null
	_waiting = false
	_wind = null
	_had_gun = false
	camera.held_still = false
	_stage = Node3D.new()
	add_child(_stage)
	level = WindowWallLevel.new()
	tool = WallSite.Tool.STUD
	_front = WallView.new(level.front, RoofView.new(level.front.plan, 84.0, 78.0, false))
	_front.roof.built_changed.connect(_ground.office.show_back_wall)
	_ground.office.show_back_wall(0.0)
	_add_wall(_front)
	_sizes = Dimensions.new(level.front.plan)
	_stage.add_child(_sizes)
	wall = _front
	level.changed.connect(_on_level_changed)
	level.happened.connect(_on_happened)
	_refresh()


func choose_tool(new_tool: WallSite.Tool) -> void:
	tool = new_tool
	_refresh()


## Pull the piece under the tap, build in the outline under it, or answer the inspector.
func tap(at: Vector2) -> void:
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
func tap_nail(at: Vector2) -> void:
	if level.is_nailing():
		var spot := _nailing.plate_point(camera, at)
		level.tap_nail(spot.x, spot.y, _clock, tool == WallSite.Tool.NAIL_GUN)


func _use_roof_button() -> void:
	if level.phase == WindowWallLevel.Phase.NAIL:
		level.nail_or_test()
	else:
		level.set_roof()


func _skip_to_nailing() -> void:
	start()
	level.skip_to_nailing()


func _add_wall(view: WallView) -> void:
	_stage.add_child(view)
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
		await get_tree().create_timer(2.2).timeout
	if testing != level or level.phase != WindowWallLevel.Phase.NAIL:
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
			_stage.add_child(_wind)
			_stage.add_child(NailingView.blocks())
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
			_stage.add_child(_neighborhood)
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
				_stage.add_child(_inspector)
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
	hud.refresh(level, tool)
	if _waiting:
		hud.wait_with("Here it comes.")
	_show_weight()


## Weight view shows the wall being worked on. It stays off while the inspector waits.
func _show_weight() -> void:
	var on := hud.weight_button.button_pressed and not hud.weight_button.disabled
	_front.set_weight_view(on and wall == _front)
	if _side:
		_side.set_weight_view(on and wall == _side)
	if _neighborhood:
		_neighborhood.set_weight_view(on and wall == _neighborhood.first())
