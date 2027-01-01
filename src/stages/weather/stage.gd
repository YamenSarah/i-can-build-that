class_name WeatherStage
extends Stage
## Stage 6: flash the front window, lay the first shingles, and wait out the storms.
## The rules are in WeatherJob. This connects them to what is seen and heard.

const PULL := &"pull"
const RAIN_SECONDS := 3.0
const STORM_SECONDS := 6.0

var job := WeatherJob.new()
var cladding: Cladding
var flashing_view: FlashingView
var shingles: ShingleView
var rain: FlowDots
## What the player has in hand in each part of the stage.
var layer_tool := StringName(str(Flashing.Layer.WINDOW))
var cut_tool := StringName(str(ShingleRoof.Cut.WHOLE))

var _units: Node3D
var _stains: Node3D
var _week: Label3D
## Seconds until the weather is over. The words wait for it.
var _waiting := 0.0


func begin() -> void:
	# Made here, so a stage that is never opened leaves no loose nodes behind.
	cladding = Cladding.new()
	rain = FlowDots.new(FlowDots.WATER)
	_units = Node3D.new()
	_stains = Node3D.new()
	_week = Blueprint.words("", 0.2)
	add_child(cladding)
	flashing_view = FlashingView.new(job.flashing)
	add_child(flashing_view)
	shingles = ShingleView.new(job.roof)
	add_child(shingles)
	shingles.add_child(_stains)
	add_child(rain)
	add_child(_units)
	_week.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_week.position = Vector3(0, 2.75, -2.0)
	_week.visible = false
	add_child(_week)
	job.happened.connect(_on_happened)
	job.changed.connect(_refresh)
	_look_at_work()
	_refresh()


func tap(at: Vector2) -> void:
	if is_waiting():
		return
	if job.phase == WeatherJob.Phase.FLASH:
		var pulling := layer_tool == PULL
		var layers: Array = job.flashing.order if pulling else [int(String(layer_tool))]
		var boxes := flashing_view.boxes(layers)
		var spot := Picker.pick(camera, at, flashing_view.global_transform, boxes)
		var layer := FlashingView.layer_of(spot)
		if layer < 0:
			return
		if pulling:
			job.peel_layer(layer)
		else:
			job.add_layer(layer)
	elif job.phase == WeatherJob.Phase.SHINGLE:
		var pulling := cut_tool == PULL
		var boxes := shingles.row_boxes(pulling)
		var spot := Picker.pick(camera, at, shingles.global_transform, boxes)
		if spot == &"":
			return
		if pulling:
			job.lift_row(int(String(spot)))
		else:
			job.lay_row(int(String(spot)), int(String(cut_tool)) as ShingleRoof.Cut)


func choose_tool(id: StringName) -> void:
	if job.phase == WeatherJob.Phase.FLASH:
		layer_tool = id
	else:
		cut_tool = id
	_refresh()


func test() -> void:
	job.act()


func next() -> void:
	if job.move_on() and job.phase == WeatherJob.Phase.DONE:
		finish(job.facts())


func rewind() -> void:
	job.rewind()


func is_waiting() -> bool:
	return _waiting > 0.0


func _process(delta: float) -> void:
	if not is_waiting():
		return
	_waiting = maxf(0.0, _waiting - delta)
	if job.phase == WeatherJob.Phase.STORM:
		var along := 1.0 - _waiting / STORM_SECONDS
		_week.text = "Week %d" % (1 + mini(int(along * WeatherJob.WEEKS), WeatherJob.WEEKS - 1))
		for stain: Node3D in _stains.get_children():
			stain.scale = Vector3.ONE * maxf(0.01, along)
	if not is_waiting():
		_week.visible = false
		var dry := (
			job.flashing.leaks().is_empty()
			if job.phase == WeatherJob.Phase.FLASH
			else not job.leaks_anywhere()
		)
		sounds.play(&"goal" if dry else &"wrong")
		_refresh()


func _on_happened(what: WeatherJob.Happening) -> void:
	match what:
		WeatherJob.Happening.PLACED:
			sounds.play(&"place")
			_take_next_layer()
		WeatherJob.Happening.PULLED:
			sounds.play(&"pull")
		WeatherJob.Happening.REWOUND:
			sounds.play(&"rewind")
			_look_at_work()
		WeatherJob.Happening.RAINED:
			_start_rain()
		WeatherJob.Happening.CREW:
			sounds.play(&"hammer")
			_look_at_work()
		WeatherJob.Happening.MOVED_ON:
			if job.phase == WeatherJob.Phase.SHINGLE:
				sounds.play(&"hammer")
				_set_side_units()
				_look_at_work()


## A layer that is on cannot go on twice, so pick up one that is still loose.
func _take_next_layer() -> void:
	if job.phase != WeatherJob.Phase.FLASH or layer_tool == PULL:
		return
	for layer: Flashing.Layer in WeatherText.LAYER_NAMES:
		if not job.flashing.has(layer):
			layer_tool = StringName(str(layer))
			return


## The crew has flashed the other openings by now, so the door and side window are in.
func _set_side_units() -> void:
	if _units.get_child_count() == 0:
		for unit in Cladding.side_units():
			_units.add_child(unit)


func _look_at_work() -> void:
	match job.phase:
		WeatherJob.Phase.FLASH:
			camera.go_to(Vector3(0.1, 1.6, 0.0), 0.0, deg_to_rad(-20.0), 3.1, deg_to_rad(6.0))
		WeatherJob.Phase.SHINGLE:
			camera.go_to(Vector3(0.0, 2.1, -2.35), PI, deg_to_rad(-16.0), 2.5, deg_to_rad(42.0))
		WeatherJob.Phase.STORM:
			_look_at_storm()


## The words and the way back put a leaking window before the roof, so the storm does too.
func _shows_window() -> bool:
	return job.rained and not job.flashing.leaks().is_empty()


## Look at the roof, unless the trouble is at the windows.
func _look_at_storm() -> void:
	if _shows_window():
		camera.go_to(Vector3(0.1, 1.5, 0.0), 0.0, deg_to_rad(-24.0), 4.2, deg_to_rad(6.0))
	else:
		camera.go_to(Vector3(0.0, 1.6, -1.2), PI, deg_to_rad(-24.0), 5.2, deg_to_rad(30.0))


func _start_rain() -> void:
	sounds.play(&"wind")
	rain.clear()
	var storm := job.phase == WeatherJob.Phase.STORM
	_waiting = STORM_SECONDS if storm else RAIN_SECONDS
	if storm:
		_week.visible = true
		_look_at_storm()
	if storm and not _shows_window():
		for path in shingles.rain_paths():
			rain.add_path(shingles.transform * (path[0] as PackedVector3Array), 9, path[1])
		for spot in shingles.stain_spots():
			_stains.add_child(_stain(spot))
	else:
		for path in flashing_view.rain_paths():
			rain.add_path(path[0], 8, path[1])


static func _stain(spot: Vector3) -> MeshInstance3D:
	var patch := CylinderMesh.new()
	patch.top_radius = 0.055
	patch.bottom_radius = 0.055
	patch.height = 0.004
	patch.radial_segments = 20
	var ink := Blueprint.ink(Color(FlowDots.ASTRAY, 0.55))
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.no_depth_test = true
	patch.material = ink
	var node := MeshInstance3D.new()
	node.mesh = patch
	node.position = spot
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.scale = Vector3.ONE * 0.01
	return node


func _refresh() -> void:
	flashing_view.sync()
	var in_hand := -1
	if job.phase == WeatherJob.Phase.FLASH and layer_tool != PULL:
		in_hand = int(String(layer_tool))
	flashing_view.show_ghost(in_hand)
	shingles.visible = job.phase != WeatherJob.Phase.FLASH
	var choosing := job.phase == WeatherJob.Phase.SHINGLE and cut_tool != PULL
	shingles.show_ghosts(
		choosing, int(String(cut_tool)) as ShingleRoof.Cut if choosing else ShingleRoof.Cut.WHOLE
	)
	if not job.rained:
		rain.clear()
		for stain in _stains.get_children():
			stain.queue_free()
	if is_waiting():
		hud.wait_with("Here comes the rain.")
		return
	_show_words()


func _show_words() -> void:
	hud.set_message(WeatherText.message(job))
	hud.set_goals(WeatherText.goals(job))
	match job.phase:
		WeatherJob.Phase.FLASH:
			hud.set_tools(_layer_tools(), layer_tool)
		WeatherJob.Phase.SHINGLE:
			hud.set_tools(_cut_tools(), cut_tool)
		_:
			hud.set_tools([], &"")
	hud.set_main(WeatherText.main_button(job))
	hud.set_next(WeatherText.next_button(job))
	hud.set_rewind(job.phase <= WeatherJob.Phase.SHINGLE, job.can_rewind())
	hud.set_notes(WeatherText.notes(job), "Parts get written down here once you've made them work.")


func _layer_tools() -> Array[ToolChoice]:
	var tools: Array[ToolChoice] = [
		ToolChoice.make(PULL, "Peel off", not job.flashing.order.is_empty())
	]
	for layer: Flashing.Layer in WeatherText.LAYER_NAMES:
		var key := StringName(str(layer))
		tools.append(
			ToolChoice.make(key, WeatherText.LAYER_NAMES[layer], not job.flashing.has(layer))
		)
	return tools


func _cut_tools() -> Array[ToolChoice]:
	var open := not job.roof.is_ready_for_crew()
	var tools: Array[ToolChoice] = [
		ToolChoice.make(PULL, "Lift a row", not job.roof.laid.is_empty())
	]
	for cut: ShingleRoof.Cut in WeatherText.CUT_NAMES:
		tools.append(ToolChoice.make(StringName(str(cut)), WeatherText.CUT_NAMES[cut], open))
	return tools
