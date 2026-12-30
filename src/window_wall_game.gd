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

## Everything that a restart throws away.
var _stage: Node3D
var _front: WallView
var _side: WallView
var _neighborhood: NeighborhoodView
var _inspector: PersonView


func _ready() -> void:
	add_child(SiteView.new())
	add_child(camera)
	add_child(hud)
	add_child(sounds)
	camera.tapped.connect(tap)
	hud.tool_chosen.connect(choose_tool)
	hud.roof_pressed.connect(func() -> void: level.set_roof())
	hud.rewind_pressed.connect(func() -> void: level.rewind())
	hud.next_pressed.connect(func() -> void: level.move_on())
	hud.weight_toggled.connect(func(_on: bool) -> void: _show_weight())
	hud.sound_toggled.connect(func(on: bool) -> void: sounds.muted = not on)
	hud.restart_pressed.connect(start)
	start()


func start() -> void:
	if _stage:
		_stage.queue_free()
		camera.go_to(Vector3(0.0, 1.38, -0.1), 0.0, deg_to_rad(-22.0), 5.0)
	_side = null
	_neighborhood = null
	_inspector = null
	_stage = Node3D.new()
	add_child(_stage)
	level = WindowWallLevel.new()
	tool = WallSite.Tool.STUD
	_front = WallView.new(level.front, RoofView.new(level.front.plan, 84.0, 78.0, false))
	_add_wall(_front)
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
		WindowWallLevel.Happening.TRACED:
			sounds.play(&"right", 1.0 + 0.12 * (level.trace.path.size() - 1))
			if _inspector:
				_inspector.hop(1)
		WindowWallLevel.Happening.TRACED_WRONG:
			sounds.play(&"wrong")
		WindowWallLevel.Happening.GOAL:
			sounds.play(&"goal")
		WindowWallLevel.Happening.MOVED_ON:
			_show_phase()


## Bring in what this part of the level needs, and look at it.
func _show_phase() -> void:
	match level.phase:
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
	if level.site().outcome == WallSite.Outcome.HOLDS and nothing_to_add:
		tool = WallSite.Tool.PULL
	elif level.phase == WindowWallLevel.Phase.FIX and nothing_to_add:
		if not level.site().is_broken() and tool != WallSite.Tool.PULL:
			tool = WallSite.Tool.STUD
	if _neighborhood and wall == _neighborhood.first():
		_neighborhood.sync()
	else:
		wall.sync()
	_refresh()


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
	_show_weight()


## Weight view shows the wall being worked on. It stays off while the inspector waits.
func _show_weight() -> void:
	var on := hud.weight_button.button_pressed and not hud.weight_button.disabled
	_front.set_weight_view(on and wall == _front)
	if _side:
		_side.set_weight_view(on and wall == _side)
	if _neighborhood:
		_neighborhood.set_weight_view(on and wall == _neighborhood.first())
