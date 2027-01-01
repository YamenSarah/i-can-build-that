class_name PowerStage
extends Stage
## Stage 7: drill, pull cable, wire an outlet, follow the loop to a light, and try wall screws.
## The rules are in PowerJob. This connects them to what is seen and heard.

const INCH := LumberMesh.INCH
const DRILL := &"drill"
const PLATE := &"plate"
const TESTER := &"tester"
const PULL := &"pull"
const SCREW_SECONDS := 1.6
## Taps this many pixels from a wire still mean that wire.
const FINGER := 30.0
## How close to the camera things are cut off, in every other stage.
const NEAR := 0.05

var job := PowerJob.new()
var wiring: WallWiring
var outlet: OutletView
var power: FlowDots
var tool := DRILL

var _screws: Array[MeshInstance3D] = []
var _labels: Node3D
## Seconds until the screws are in. The words wait for them.
var _waiting := 0.0


func begin() -> void:
	wiring = WallWiring.new(job.run)
	add_child(wiring)
	outlet = OutletView.new(job.outlet)
	add_child(outlet)
	power = FlowDots.new(FlowDots.POWER, 0.009, true)
	add_child(power)
	_labels = Node3D.new()
	add_child(_labels)
	_label_sides()
	_light_the_wall()
	for index in StudRun.STUDS:
		_screws.append(_screw())
	job.happened.connect(_on_happened)
	job.changed.connect(_refresh)
	_look_at_work()
	_refresh()


func _exit_tree() -> void:
	if camera:
		camera.near = NEAR


func tap(at: Vector2) -> void:
	if is_waiting():
		return
	match job.phase:
		PowerJob.Phase.DRILL, PowerJob.Phase.CHECK:
			if tool == PLATE:
				var spot := Picker.pick(camera, at, wiring.global_transform, wiring.plate_boxes())
				if spot != &"":
					job.add_plate(int(String(spot)))
			elif tool == DRILL and next_stud() >= 0:
				job.drill(next_stud(), WallWiring.depth_at(camera, at, next_stud()))
		PowerJob.Phase.WIRE:
			var spot := Picker.pick(camera, at, outlet.global_transform, outlet.screw_boxes())
			if spot != &"" and tool != TESTER:
				job.join(_wire_in_hand(), int(String(spot)) as OutletWiring.Screw)
		PowerJob.Phase.LIGHT:
			var part := _light_wire_at(at)
			if part >= 0:
				job.pull_part(part as LightLoop.Part)


## Hold anywhere on the site to pull the cable.
func wants_stroke(_at: Vector2) -> bool:
	return job.phase == PowerJob.Phase.CABLE


func stroke_started(_at: Vector2) -> void:
	job.hold_cable(true)


func stroke_ended(_at: Vector2) -> void:
	job.hold_cable(false)


func choose_tool(id: StringName) -> void:
	tool = id
	if id == TESTER:
		job.use_tester()
	_refresh()


func test() -> void:
	match job.phase:
		PowerJob.Phase.WIRE:
			job.flip_breaker()
		PowerJob.Phase.LIGHT:
			job.flip_switch()
		PowerJob.Phase.CHECK:
			job.try_screws()


func next() -> void:
	if job.move_on() and job.phase == PowerJob.Phase.DONE:
		finish(job.facts())


func rewind() -> void:
	job.rewind()


func is_waiting() -> bool:
	return _waiting > 0.0


## The stud to drill now, from the left, or -1 when they are all done.
func next_stud() -> int:
	return job.run.holes.find(-1.0)


func _process(delta: float) -> void:
	# The player looks at the back wall from the room, so cut away whatever is in front of it.
	var from_wall := camera.global_position.z - WallWiring.BACK * INCH
	camera.near = maxf(NEAR, from_wall - 1.9)
	if job.pulling:
		job.pull_cable(delta)
		wiring.show_cable()
		_show_words()
	if is_waiting():
		_waiting = maxf(0.0, _waiting - delta)
		_move_screws(1.0 - _waiting / SCREW_SECONDS)
		if not is_waiting():
			sounds.play(&"goal" if job.run.bare_studs().is_empty() else &"wrong")
			_refresh()


func _wire_in_hand() -> OutletWiring.Wire:
	return int(String(tool)) as OutletWiring.Wire


func _light_wire_at(at: Vector2) -> int:
	var best := -1
	var nearest := FINGER
	for part in wiring.light_wires:
		var miss := wiring.light_wires[part].miss(camera, at)
		if miss < nearest and not part in job.light.missing:
			best = part
			nearest = miss
	return best


func _on_happened(what: PowerJob.Happening) -> void:
	match what:
		PowerJob.Happening.DRILLED:
			var good := job.last_drilled == StudRun.Drilled.CENTERED
			sounds.play(&"right" if good else &"split")
			if job.run.all_drilled():
				tool = PLATE
			_look_at_work(0.9)
		PowerJob.Happening.PLATED, PowerJob.Happening.JOINED:
			sounds.play(&"place")
			_take_next_wire()
		PowerJob.Happening.CABLE_IN, PowerJob.Happening.BREAKER, PowerJob.Happening.SWITCHED:
			sounds.play(&"hit")
		PowerJob.Happening.TESTED:
			sounds.play(&"right" if not job.breaker_on or job.can_move_on() else &"wrong")
		PowerJob.Happening.REFUSED:
			sounds.play(&"wrong")
		PowerJob.Happening.PULLED:
			sounds.play(&"pull")
		PowerJob.Happening.GOAL:
			sounds.play(&"goal")
		PowerJob.Happening.SCREWED:
			sounds.play(&"gun")
			_waiting = SCREW_SECONDS
		PowerJob.Happening.REWOUND:
			sounds.play(&"rewind")
			if job.phase == PowerJob.Phase.DRILL:
				tool = DRILL if next_stud() >= 0 else PLATE
				_look_at_work(0.9)
		PowerJob.Happening.MOVED_ON:
			sounds.play(&"goal")
			_take_first_tool()
			_look_at_work()


func _take_first_tool() -> void:
	match job.phase:
		PowerJob.Phase.WIRE:
			tool = StringName(str(OutletWiring.Wire.HOT))
		PowerJob.Phase.LIGHT:
			tool = PULL
		PowerJob.Phase.CHECK:
			tool = PLATE


func _take_next_wire() -> void:
	if job.phase != PowerJob.Phase.WIRE:
		return
	for wire: OutletWiring.Wire in PowerText.WIRE_NAMES:
		if not job.outlet.joined.has(wire):
			tool = StringName(str(wire))
			return


func _look_at_work(seconds := OrbitCamera.GLIDE) -> void:
	# An upright phone sees less to the sides, so stand farther back there.
	var back := 1.5 if camera.keep_aspect == Camera3D.KEEP_WIDTH else 1.0
	match job.phase:
		PowerJob.Phase.DRILL:
			if next_stud() < 0:
				_look(Vector3(-16, 24, WallWiring.BACK), 20.0, 1.5 * back, 10.0, seconds)
				return
			var side := Vector3(WallWiring.stud_x(next_stud()) + 0.75, 18.0, WallWiring.BACK)
			# From inside the bay, because the corner hides part of the first stud.
			_look(side, 79.0, 0.34, 8.0, seconds)
		PowerJob.Phase.CABLE:
			_look(Vector3(-8, 22, WallWiring.BACK), 24.0, 1.45 * back, 12.0, seconds)
		PowerJob.Phase.WIRE:
			var at := WallWiring.outlet_at() + Vector3(0, 0, 5)
			_look(at, 0.0, 0.36, 4.0, seconds)
		PowerJob.Phase.LIGHT:
			_look(Vector3(0, 56, WallWiring.BACK), 0.0, 1.95 * back, 2.0, seconds)
		PowerJob.Phase.CHECK:
			_look(Vector3(-16, 24, WallWiring.BACK), 30.0, 1.5 * back, 12.0, seconds)


func _look(at: Vector3, turn: float, away: float, above: float, seconds: float) -> void:
	camera.go_to(at * INCH, 0.0, deg_to_rad(turn), away, deg_to_rad(above), seconds)


## Say which way is the room, on the stud being drilled.
func _label_sides() -> void:
	for side: float in [-1.0, 1.0]:
		var label := Blueprint.words("room" if side > 0.0 else "outside", 0.012)
		label.position = Vector3(0, 2.3, side * 2.65) * INCH
		label.rotation.y = PI / 2.0
		label.no_depth_test = true
		label.outline_size = 24
		label.outline_modulate = Blueprint.PAPER
		_labels.add_child(label)
	var edges := PackedVector3Array()
	for side: float in [-1.75, 1.75]:
		edges.append(Vector3(0, -9, side) * INCH)
		edges.append(Vector3(0, 9, side) * INCH)
	var outline := Blueprint.lines(edges, 0.002)
	((outline.multimesh.mesh as BoxMesh).material as StandardMaterial3D).no_depth_test = true
	_labels.add_child(outline)


## The studs and the panels behind them are the same wood. Shade the panels and bring a work
## light, so the studs stand out.
func _light_the_wall() -> void:
	var sheet := QuadMesh.new()
	sheet.size = Vector2(OfficeSizes.WIDTH - 1.0, OfficeSizes.BACK_TOP - 4.0) * INCH
	var shade := Blueprint.ink(Color(Blueprint.PAPER, 0.72))
	shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sheet.material = shade
	var node := MeshInstance3D.new()
	node.name = "Shade"
	node.mesh = sheet
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = Vector3(0, OfficeSizes.BACK_TOP / 2.0, WallWiring.BACK - 1.6) * INCH
	add_child(node)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(10, 50, WallWiring.BACK + 50.0) * INCH
	lamp.light_color = Color("fff1d6")
	lamp.light_energy = 1.1
	lamp.omni_range = 4.0
	add_child(lamp)


func _screw() -> MeshInstance3D:
	var size := Vector3(0.4, 0.4, 3.0)
	var node := Blueprint.piece(size, Vector3.ZERO)
	node.material_override = Blueprint.painted(size * INCH, WallWiring.STEEL)
	node.visible = false
	var spark := SphereMesh.new()
	spark.radius = 0.03
	spark.height = 0.06
	var ink := Blueprint.ink(Color(FlowDots.ASTRAY, 0.6))
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.no_depth_test = true
	spark.material = ink
	var hit := MeshInstance3D.new()
	hit.mesh = spark
	hit.position.z = -1.5 * INCH
	node.add_child(hit)
	add_child(node)
	return node


## Screws go in until they hit a plate, or stop where a wall panel would hold them.
func _move_screws(along: float) -> void:
	for stud in StudRun.STUDS:
		var node := _screws[stud]
		node.visible = true
		# Half a screw's length, so these are where its middle stops.
		var stop := 1.6 if job.run.plates[stud] else 0.3
		var z := lerpf(6.0, stop, ease(along, 0.6))
		node.position = Vector3(WallWiring.stud_x(stud), 18.0, WallWiring.FACE + z) * INCH
		(node.get_child(0) as Node3D).visible = along >= 1.0 and stud in job.run.bare_studs()


func _refresh() -> void:
	wiring.sync()
	var phase := job.phase
	wiring.show_cable(phase >= PowerJob.Phase.WIRE)
	outlet.visible = phase == PowerJob.Phase.WIRE
	outlet.sync(
		job.tester_out,
		int(String(tool)) if phase == PowerJob.Phase.WIRE and tool != TESTER else -1,
		job.breaker_on,
		job.breaker_on and job.outlet.lights_a_lamp()
	)
	_labels.visible = phase == PowerJob.Phase.DRILL and next_stud() >= 0
	if _labels.visible:
		_labels.position = (
			Vector3(WallWiring.stud_x(next_stud()) + 0.8, 18.0, WallWiring.BACK) * INCH
		)
	wiring.show_light(phase >= PowerJob.Phase.LIGHT)
	wiring.set_light(job.light)
	_show_power()
	if not job.screws_in:
		for screw in _screws:
			screw.visible = false
	if is_waiting():
		hud.wait_with("In go the screws.")
		return
	_show_words()


## Dots run all the way around while the loop is whole. With a gap anywhere, nothing moves.
func _show_power() -> void:
	power.clear()
	if job.phase < PowerJob.Phase.LIGHT or not job.light.is_lit():
		return
	for part in LightLoop.LOOP:
		power.add_path(wiring.light_wires[part].points, 12)


func _show_words() -> void:
	hud.set_message(PowerText.message(job))
	hud.set_goals(PowerText.goals(job))
	hud.set_tools(_tools(), tool)
	hud.set_main(PowerText.main_button(job))
	hud.set_next(PowerText.next_button(job))
	hud.set_rewind(job.phase != PowerJob.Phase.CABLE, job.can_rewind())
	hud.set_notes(PowerText.notes(job))


func _tools() -> Array[ToolChoice]:
	var tools: Array[ToolChoice] = []
	match job.phase:
		PowerJob.Phase.DRILL:
			tools.append(ToolChoice.make(DRILL, "Drill", next_stud() >= 0))
			tools.append(ToolChoice.make(PLATE, "Steel plate", _can_plate()))
		PowerJob.Phase.WIRE:
			for wire: OutletWiring.Wire in PowerText.WIRE_NAMES:
				tools.append(ToolChoice.make(StringName(str(wire)), PowerText.WIRE_NAMES[wire]))
			tools.append(ToolChoice.make(TESTER, "Tester"))
		PowerJob.Phase.LIGHT:
			tools.append(ToolChoice.make(PULL, "Pull a wire"))
		PowerJob.Phase.CHECK:
			tools.append(ToolChoice.make(PLATE, "Steel plate", _can_plate()))
	return tools


func _can_plate() -> bool:
	return not wiring.plate_boxes().is_empty()
