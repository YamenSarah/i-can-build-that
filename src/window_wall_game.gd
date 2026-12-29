class_name WindowWallGame
extends Node3D
## Connects the level's rules to the 3D wall, the camera and the buttons.

var level: WindowWallLevel
var tool := WindowWallLevel.Tool.STUD
var wall: WallView
var camera := OrbitCamera.new()
var hud := Hud.new()


func _ready() -> void:
	add_child(SiteView.new())
	add_child(camera)
	add_child(hud)
	camera.tapped.connect(tap)
	hud.tool_chosen.connect(choose_tool)
	hud.roof_pressed.connect(func() -> void: level.set_roof())
	hud.rewind_pressed.connect(func() -> void: level.rewind())
	hud.weight_toggled.connect(func(on: bool) -> void: wall.set_weight_view(on))
	hud.restart_pressed.connect(start)
	start()


func start() -> void:
	if wall:
		wall.queue_free()
	level = WindowWallLevel.new()
	tool = WindowWallLevel.Tool.STUD
	wall = WallView.new()
	add_child(wall)
	wall.setup(level)
	wall.set_weight_view(hud.weight_button.button_pressed)
	level.changed.connect(_on_level_changed)
	_refresh()


func choose_tool(new_tool: WindowWallLevel.Tool) -> void:
	tool = new_tool
	_refresh()


## Pull the piece under the tap, or build in the outline under it.
func tap(at: Vector2) -> void:
	if tool == WindowWallLevel.Tool.PULL:
		level.pull(Picker.pick(camera, at, wall.part_boxes()))
	else:
		level.place(tool, Picker.pick(camera, at, wall.spot_boxes))


func _on_level_changed() -> void:
	# Once the wall works, the point is to take it apart.
	if level.outcome == WindowWallLevel.Outcome.HOLDS and level.spots_for(tool).is_empty():
		tool = WindowWallLevel.Tool.PULL
	elif level.phase == WindowWallLevel.Phase.FIX and level.spots_for(tool).is_empty():
		if not level.is_broken() and tool != WindowWallLevel.Tool.PULL:
			tool = WindowWallLevel.Tool.STUD
	wall.sync()
	_refresh()


func _refresh() -> void:
	wall.show_spots(level.spots_for(tool))
	hud.refresh(level, tool)
