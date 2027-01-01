class_name Yard
extends Node3D
## The corner of the site with the tool chest and this stage's materials. Opening it swings the
## view over here while the stage waits, and closing it goes back to the same view.

signal opened
signal closed
## The player picked up a tool to use on the building.
signal tool_taken(id: StringName)

const AT := Vector3(-3.4, Dimensions.GROUND * LumberMesh.INCH, -3.2)
## Around the office, in meters, so taps on it are not taken for taps on what is behind it.
const OFFICE := AABB(
	Vector3(-62, -12, -98) * LumberMesh.INCH, Vector3(124, 130, 112) * LumberMesh.INCH
)
const MATERIALS_AT := Vector3(-3.4, 0.0, 0.0)
const STACK_GAP := 1.15
const SWING := 0.9
const FOV := 40.0
## How long each line of a sum stays alone, in seconds.
const LINE_SECONDS := 1.1

var chest := ToolChest.new()
var panel := YardPanel.new()
var camera := Camera3D.new()
var sounds: SiteSounds
var stacks: Array[MaterialStack] = []
var is_open := false
## The tool in the player's hand, or empty.
var held: StringName
var looking_at_tools := true
## Tools the stage would accept right now.
var usable: Array[StringName] = []
## The stack whose sum is open, or null.
var counting: MaterialCount
## The lines of the sum shown so far.
var lines_shown := 0

var _stage: StageInfo
var _unseen := false
var _from: Camera3D
var _swing: Tween
var _sum: Tween
var _lift: Tween
var _hand: ToolModel


func _init() -> void:
	name = "Yard"
	position = AT
	camera.fov = FOV
	for node: Node in [chest, camera, panel]:
		add_child(node)
	panel.view_chosen.connect(look_at_tools)
	panel.close_pressed.connect(close)
	panel.tapped.connect(tap)
	panel.put_back_pressed.connect(put_back)
	panel.use_pressed.connect(_use)
	panel.guessed.connect(guess)
	panel.list_pressed.connect(show_list)


func _ready() -> void:
	get_viewport().size_changed.connect(_refit)


func _process(delta: float) -> void:
	if _hand:
		_hand.rotate_object_local(Vector3.UP, delta * 0.9)


## Get the chest and the materials ready for a stage.
func set_up(stage: StageInfo) -> void:
	_stage = stage
	_unseen = true
	chest.stock(ToolList.used_in(stage.id))
	for stack in stacks:
		stack.queue_free()
	stacks.clear()
	for count in MaterialList.for_stage(stage.id):
		stacks.append(MaterialStack.new(count))
	for index in stacks.size():
		var across := (index - (stacks.size() - 1) / 2.0) * STACK_GAP
		stacks[index].position = MATERIALS_AT + Vector3(across, 0, 0)
		add_child(stacks[index])


## Whether a tap on the building's view landed on the chest or a stack.
func is_tapped(view: Camera3D, at: Vector2) -> bool:
	if not visible or not _stage:
		return false
	var from := global_transform.affine_inverse() * view.project_ray_origin(at)
	var along := global_basis.inverse() * view.project_ray_normal(at)
	var office := global_transform.affine_inverse() * OFFICE
	var wall: Variant = office.intersects_ray(from, along)
	var spaces: Array[AABB] = [chest.outline()]
	for stack in stacks:
		spaces.append(stack.transform * stack.outline())
	for space in spaces:
		var hit: Variant = space.intersects_ray(from, along)
		# The office comes first when it stands in front.
		if hit != null and (wall == null or from.distance_to(hit) < from.distance_to(wall)):
			return true
	return false


## The up and down angle a camera sees, whichever way it fits the screen.
func _tall_fov(view: Camera3D) -> float:
	if view.keep_aspect == Camera3D.KEEP_HEIGHT:
		return view.fov
	var screen := get_viewport().get_visible_rect().size
	return rad_to_deg(2.0 * atan(tan(deg_to_rad(view.fov) / 2.0) * screen.y / screen.x))


func open(from: Camera3D, can_use: Array[StringName] = []) -> void:
	if is_open or not _stage:
		return
	is_open = true
	usable = can_use
	_from = from
	camera.global_transform = from.global_transform
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.fov = _tall_fov(from)
	camera.current = true
	panel.visible = true
	if _unseen:
		_unseen = false
		var fresh: Array[StringName] = []
		for id in chest.stocked:
			if ToolList.find(id).first_stage == _stage.id:
				fresh.append(id)
		chest.stock(chest.stocked, fresh)
	look_at_tools(true)
	opened.emit()


func close() -> void:
	if not is_open:
		return
	is_open = false
	put_back()
	_stop_sum()
	panel.visible = false
	_swing_to(_from.global_transform, _tall_fov(_from), _from.make_current)
	closed.emit()


func look_at_tools(tools: bool) -> void:
	put_back()
	_stop_sum()
	looking_at_tools = tools
	panel.set_view(tools)
	_swing_to(_view(), FOV)
	_say_hint()


## Tapping a tool picks it up, and tapping a stack opens its sum.
func tap(at: Vector2) -> void:
	if looking_at_tools:
		if held:
			put_back()
			return
		var id := Picker.pick(camera, at, chest.global_transform, chest.boxes())
		if id:
			pick_up(id)
		return
	var boxes: Dictionary[StringName, AABB] = {}
	for stack in stacks:
		boxes[stack.count.id] = stack.transform * stack.outline()
	var tapped := Picker.pick(camera, at, global_transform, boxes)
	for stack in stacks:
		if stack.count.id == tapped:
			ask(stack.count)


func pick_up(id: StringName) -> void:
	put_back()
	held = id
	var here := id in chest.stocked
	_hand = ToolModel.new(id)
	_hand.show_built(1.0 if here else 0.0)
	camera.add_child(_hand)
	_hand.global_transform = chest.global_transform * chest.places[id]
	chest.tools[id].visible = false
	var reach := 0.9
	# Judge by the view it is swinging to, in case it is still on its way.
	var half := tan(deg_to_rad(FOV) / 2.0) * reach
	var screen := get_viewport().get_visible_rect().size
	var aside := (panel.free_space().get_center().x / screen.y * 2.0 - screen.x / screen.y) * half
	var big := half * 0.85 / maxf(_hand.extent.x, _hand.extent.y) / LumberMesh.INCH
	var to := Transform3D(Basis().scaled(Vector3.ONE * big), Vector3(aside, half * 0.28, -reach))
	var start := _hand.transform
	_lift = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var hand := _hand
	_lift.tween_method(
		func(along: float) -> void: hand.transform = start.interpolate_with(to, along),
		0.0,
		1.0,
		0.45
	)
	sounds.play(&"place")
	var info := ToolList.find(id)
	var text := info.job
	if here:
		text += "\nIn this stage: " + ToolList.use(id, _stage.id)
	else:
		var later := StageList.find(_next_use(info))
		text += "\nYou use it in stage %d, %s." % [later.number, later.title.to_lower()]
	var buttons := [panel.back_button]
	if here and id in usable:
		buttons.append(panel.use_button)
	panel.show_card(info.name, text, buttons)


func put_back() -> void:
	if not held:
		return
	_lift.kill()
	chest.tools[held].visible = true
	_hand.queue_free()
	_hand = null
	held = &""
	_say_hint()


## Ask for a guess before showing the sum.
func ask(count: MaterialCount) -> void:
	_stop_sum()
	counting = count
	panel.offer_guesses(count.guesses())
	var question := "%s.\nHow many %s would you order?" % [count.steps[0], count.units]
	panel.show_card(count.name, question, panel.guess_buttons)


func guess(number: float) -> void:
	if not counting:
		return
	var right := is_equal_approx(number, counting.total)
	sounds.play(&"goal" if right else &"place")
	var verdict := "You got it." if right else "It comes to %s. Here's why." % counting.amount()
	lines_shown = 0
	panel.show_card(counting.name, verdict, [panel.list_button])
	panel.show_sketch(counting)
	_sum = create_tween()
	for line in counting.steps:
		_sum.tween_callback(_add_line.bind(line))
		_sum.tween_interval(LINE_SECONDS)


## Everything the whole build needs, so nobody has to order twice.
func show_list() -> void:
	_stop_sum()
	var text := ""
	for stage in StageList.all():
		var items := PackedStringArray()
		for count in MaterialList.for_stage(stage.id):
			items.append("%s: %s" % [count.name, count.amount()])
		text += "%d. %s\n%s\n" % [stage.number, stage.title, "\n".join(items)]
	panel.show_card("For the whole office", text.strip_edges())


func _add_line(line: String) -> void:
	lines_shown += 1
	panel.words.text += "\n" + line
	panel.sketch.lit = float(counting.marks) * lines_shown / counting.steps.size()
	sounds.play(&"right", 0.9 + 0.1 * lines_shown)


func _stop_sum() -> void:
	if _sum:
		_sum.kill()
		_sum = null
	counting = null


func _say_hint() -> void:
	if not is_open:
		return
	if looking_at_tools:
		panel.show_card(
			"Stage %d: %s" % [_stage.number, _stage.title],
			"Tap a tool to pick it up. The outlines are tools for other stages."
		)
	else:
		panel.show_card(
			"Materials", "Tap a stack to work out how many you need.", [panel.list_button]
		)


func _use() -> void:
	var id := held
	close()
	tool_taken.emit(id)


## The next stage that uses a tool, or the first one if they have all been played.
func _next_use(info: ToolInfo) -> StringName:
	for id in info.stages:
		if StageList.find(id).number > _stage.number:
			return id
	return info.first_stage


func _refit() -> void:
	if is_open:
		_swing_to(_view(), FOV)


## Stand back far enough to see the whole chest, or every stack, clear of the words.
func _view() -> Transform3D:
	var wide := ToolChest.WIDE * LumberMesh.INCH + 0.1
	var tall := 2.45
	var middle := Vector3(0, 1.18, 0)
	if not looking_at_tools:
		wide = STACK_GAP * maxf(stacks.size(), 2)
		tall = 1.3
		middle = MATERIALS_AT + Vector3(0, 0.45, 0)
	var free := panel.free_space()
	var screen := get_viewport().get_visible_rect().size
	var half := tan(deg_to_rad(FOV) / 2.0)
	# How big the part that the words leave free is, for each meter of distance.
	var room := free.size / screen.y * half * 2.0
	var away := maxf(tall / room.y, wide / room.x)
	var turn := Basis(Vector3.RIGHT, -0.30)
	var off := (screen / 2.0 - free.get_center()) / screen.y * half * 2.0 * away
	var from := middle + turn * Vector3(off.x, -off.y, away)
	return global_transform * Transform3D(turn, from)


func _swing_to(where: Transform3D, fov: float, then := Callable()) -> void:
	if _swing:
		_swing.kill()
	_swing = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	var start := camera.global_transform
	_swing.tween_method(
		func(along: float) -> void: camera.global_transform = start.interpolate_with(where, along),
		0.0,
		1.0,
		SWING
	)
	_swing.parallel().tween_property(camera, "fov", fov, SWING)
	if then.is_valid():
		_swing.tween_callback(then)
