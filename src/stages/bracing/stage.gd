class_name BracingStage
extends Stage
## Stage 4, bracing: connects its rules to the walls, the panels, the wind and the buttons.

const INCH := Blueprint.INCH
const GUST := 2.2
const PUSHED := Color(1.0, 0.62, 0.15)
const WRONG := Color(0.25, 0.62, 1.0)
const WIDE_VIEW := Vector3(0.0, 1.1, -1.0)

var level := BracingLevel.new()
var frame: OfficeFrame
var panels: PanelsView

var _wind: WindView
var _ruler: Node3D
var _glows: Node3D
var _leans: Dictionary[StringName, float] = {}
var _gust: Tween
var _waiting := false


func begin() -> void:
	_wind = WindView.new()
	_ruler = Node3D.new()
	_glows = Node3D.new()
	frame = get_tree().get_first_node_in_group(OfficeFrame.GROUP)
	if not frame:
		frame = OfficeFrame.new()
		add_child(frame)
	panels = PanelsView.new(level.site, frame)
	for node: Node3D in [panels, _wind, _ruler, _glows]:
		add_child(node)
	panels.only_show([])
	_ruler.visible = false
	_draw_ruler()
	level.changed.connect(_refresh)
	level.happened.connect(_on_happened)
	_look_wide()
	_refresh()


func tap(at: Vector2) -> void:
	if _waiting:
		return
	match level.phase:
		BracingLevel.Phase.NAIL:
			var height := _height_on_panel(at)
			if not is_nan(height):
				level.tap_nail(height)
		BracingLevel.Phase.EXPLORE:
			var boxes := panels.boxes()
			for id: StringName in boxes.keys():
				if not id in level.site.panels:
					boxes.erase(id)
			level.pull(Picker.pick(camera, at, Transform3D.IDENTITY, boxes))
		BracingLevel.Phase.ASK:
			var boxes: Dictionary[StringName, AABB] = {}
			for wall in OfficeFrame.WALLS:
				boxes[wall] = OfficeFrame.place_of(wall) * OfficeFrame.box_of(wall)
			level.answer(Picker.pick(camera, at, Transform3D.IDENTITY, boxes))


func choose_tool(id: StringName) -> void:
	if id == &"tighten" and not _waiting:
		level.tighten()


func test() -> void:
	if not _waiting:
		level.test()


func next() -> void:
	if _waiting:
		return
	if level.phase == BracingLevel.Phase.DONE:
		finish({"spacing": level.site.spacing})
	else:
		level.move_on()


func rewind() -> void:
	if not _waiting:
		level.rewind()


func _on_happened(what: BracingLevel.Happening) -> void:
	match what:
		BracingLevel.Happening.NAILED:
			sounds.play(&"gun")
			panels.show_nails(BracingLevel.FIRST, level.nailing.placed)
		BracingLevel.Happening.SPACED:
			_run_gun()
		BracingLevel.Happening.UNDONE:
			sounds.play(&"rewind")
			_stand_up()
			if level.phase == BracingLevel.Phase.NAIL:
				panels.show_nails(BracingLevel.FIRST, level.nailing.placed)
			else:
				panels.sync()
		BracingLevel.Happening.TIGHTENED:
			sounds.play(&"gun")
			_stand_up()
			panels.sync()
		BracingLevel.Happening.PULLED:
			sounds.play(&"pull")
			panels.sync()
		BracingLevel.Happening.WIND:
			_blow()
		BracingLevel.Happening.GOAL:
			if level.phase == BracingLevel.Phase.DONE:
				sounds.play(&"passed")
				_clear_marks()
				for wall in BracingSite.walls_against(BracingSite.Wind.FROM_FRONT):
					_mark_wall(wall, PUSHED, 0.55)
		BracingLevel.Happening.WRONG:
			sounds.play(&"wrong")
			_clear_marks()
			_mark_wall(level.last_answer, WRONG, 0.5)
		BracingLevel.Happening.MOVED_ON:
			_show_phase()


func _show_phase() -> void:
	_stand_up()
	_ruler.visible = level.phase == BracingLevel.Phase.NAIL
	match level.phase:
		BracingLevel.Phase.NAIL:
			sounds.play(&"place")
			panels.only_show([BracingLevel.FIRST])
			level.site.panels.assign([BracingLevel.FIRST])
			panels.sync()
			var upright := camera.keep_aspect == Camera3D.KEEP_WIDTH
			var at := _on_panel(12.0 if upright else 24.0, 50.0)
			camera.go_to(at, 0.0, 0.0, 2.0, 0.0)
		BracingLevel.Phase.COVERED:
			sounds.play(&"hammer")
			panels.show_all()
			panels.show_fillers = true
			panels.sync()
			_look_wide()
		BracingLevel.Phase.ASK:
			sounds.play(&"goal")
			panels.sync()
			_look_wide()


func _look_wide() -> void:
	camera.go_to(WIDE_VIEW, 0.0, deg_to_rad(32.0), 6.0, deg_to_rad(15.0))


## The gun repeats the gap all the way around, fast enough to follow.
func _run_gun() -> void:
	level.site.spacing = level.nailing.spacing
	panels.sync()
	var burst := create_tween()
	for shot in 7:
		burst.tween_callback(sounds.play.bind(&"gun", 1.0 + 0.03 * shot))
		burst.tween_interval(0.09)


## Blow from one side, then from the front if nothing folded. What folds stays folded.
func _blow() -> void:
	_waiting = true
	_stand_up()
	_gust = create_tween()
	for wind: BracingSite.Wind in BracingSite.Wind.values():
		var folds := level.folded_in == wind
		_gust.tween_callback(_start_gust.bind(wind))
		_gust.tween_method(_sway.bind(wind, folds), 0.0, 1.0, GUST)
		if folds:
			break
		_gust.tween_callback(_clear_marks)
	_gust.tween_callback(_end_wind)


func _start_gust(wind: BracingSite.Wind) -> void:
	sounds.play(&"wind")
	# The streaks run along their own X.
	_wind.rotation.y = 0.0 if wind == BracingSite.Wind.FROM_SIDE else PI / 2.0
	_wind.blow(GUST)


func _sway(along: float, wind: BracingSite.Wind, folds: bool) -> void:
	var results := level.site.blow(wind)
	for wall in results:
		var lean := results[wall].lean()
		if folds and not results[wall].holds():
			# It gives slowly, then all at once.
			_leans[wall] = lean * ease(along, 2.6)
		else:
			_leans[wall] = lean * sin(along * PI) * (1.0 + 0.3 * sin(along * 38.0))
		var strain := clampf(results[wall].push / maxf(results[wall].resists, 1.0), 0.0, 1.0)
		_mark_wall(wall, PUSHED, 0.6 * strain * sin(minf(along, 0.5) * PI))
	_show_leans()


func _end_wind() -> void:
	_waiting = false
	sounds.play(&"goal" if level.folded_in < 0 else &"creak")
	_refresh()


func _stand_up() -> void:
	if _gust:
		_gust.kill()
	_leans.clear()
	_clear_marks()
	_show_leans()


func _show_leans() -> void:
	frame.set_leans(_leans)
	panels.follow()


func _mark_wall(wall: StringName, color: Color, amount: float) -> void:
	for id in level.site.panels:
		if level.site.spots[id].wall == wall:
			panels.set_mark(id, color, amount)


func _clear_marks() -> void:
	for id in level.site.spots:
		panels.set_mark(id, Color.WHITE, 0.0)


func _on_panel(x: float, y: float) -> Vector3:
	return OfficeFrame.place_of(&"front") * PanelsView.on_wall(&"front", Vector2(x, y))


## How high up the first panel a tap landed, or NAN if it missed the panel.
func _height_on_panel(at: Vector2) -> float:
	var size := level.nailing.size
	var face := Plane(Vector3.BACK, _on_panel(0, 0).z)
	var hit: Variant = face.intersects_ray(
		camera.project_ray_origin(at), camera.project_ray_normal(at)
	)
	if hit == null:
		return NAN
	var spot := ((hit as Vector3) - _on_panel(0, 0)) / INCH
	return spot.y if Rect2(Vector2.ZERO, size).grow(6.0).has_point(Vector2(spot.x, spot.y)) else NAN


## Inches up the edge of the panel, so the player can choose a gap.
func _draw_ruler() -> void:
	var tall := int(level.nailing.size.y)
	var points := PackedVector3Array([_on_panel(-2.0, 0.0), _on_panel(-2.0, tall)])
	for inch in range(0, tall, 2):
		var long := 3.0 if inch % 12 == 0 else 1.5
		points.append_array([_on_panel(-2.0, inch), _on_panel(-2.0 - long, inch)])
		if inch % 6 == 0 and inch > 0:
			var number := Blueprint.words(str(inch), 0.07)
			number.position = _on_panel(-7.5, inch)
			_ruler.add_child(number)
	_ruler.add_child(Blueprint.lines(points, 0.004))


func _refresh() -> void:
	if _waiting:
		hud.wait_with("Here it comes.")
		return
	for child in _glows.get_children():
		child.queue_free()
	if level.phase == BracingLevel.Phase.NAIL and level.nailing.spacing <= 0.0:
		var corner := _on_panel(0.0, 0.0) + Vector3(0, 0, 0.004)
		var strip := Vector3(1.5, level.nailing.size.y, 0.3) * INCH
		_glows.add_child(SpotGlow.new(AABB(corner, strip)))
	hud.set_message(BracingText.message(level))
	hud.set_goals(BracingText.goals(level))
	var tools: Array[ToolChoice] = []
	if level.can_tighten():
		tools = [ToolChoice.make(&"tighten", "Nail between\nevery two")]
	hud.set_tools(tools, &"")
	hud.set_main(BracingText.main_button(level))
	hud.set_next(BracingText.next_button(level))
	var rewinds := level.phase in [BracingLevel.Phase.NAIL, BracingLevel.Phase.EXPLORE]
	hud.set_rewind(rewinds, level.can_rewind())
	hud.set_notes(BracingText.notes(level), "What the wind teaches you gets written down here.")
