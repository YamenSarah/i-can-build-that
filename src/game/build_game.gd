class_name BuildGame
extends Node3D
## Runs the stages one after another on the same site, with one camera and one set of buttons.

signal stage_finished(id: StringName, state: BuildState)
signal menu_pressed

var state := BuildState.new()
## The stage being played, or null.
var stage: Stage
var camera := OrbitCamera.new()
var hud := Hud.new()
var sounds := SiteSounds.new()
var yard := Yard.new()

var _info: StageInfo
var _site := SiteView.new()
## The finished work of earlier stages.
var _built := Node3D.new()
## The state before this stage, so playing it again starts from the same place.
var _before := {}


func _ready() -> void:
	for node: Node in [_site, _built, camera, hud, sounds, yard]:
		add_child(node)
	camera.tapped.connect(_on_tapped)
	yard.sounds = sounds
	hud.yard_pressed.connect(open_yard)
	yard.opened.connect(_wait_for_yard.bind(true))
	yard.closed.connect(_wait_for_yard.bind(false))
	yard.tool_taken.connect(func(id: StringName) -> void: hud.choose(id))
	camera.pressed.connect(func(at: Vector2) -> void: _tell(&"press", [at]))
	camera.wants_stroke = _wants_stroke
	camera.stroke_started.connect(func(at: Vector2) -> void: _tell(&"stroke_started", [at]))
	camera.stroke_moved.connect(func(at: Vector2) -> void: _tell(&"stroke_moved", [at]))
	camera.stroke_ended.connect(func(at: Vector2) -> void: _tell(&"stroke_ended", [at]))
	hud.tool_chosen.connect(func(id: StringName) -> void: _tell(&"choose_tool", [id]))
	hud.main_pressed.connect(func() -> void: _tell(&"test"))
	hud.next_pressed.connect(func() -> void: _tell(&"next"))
	hud.rewind_pressed.connect(func() -> void: _tell(&"rewind"))
	hud.flow_toggled.connect(func(on: bool) -> void: _tell(&"show_flow", [on]))
	hud.shortcut_pressed.connect(func() -> void: _tell(&"shortcut"))
	hud.sound_toggled.connect(func(on: bool) -> void: sounds.muted = not on)
	hud.menu_pressed.connect(menu_pressed.emit)
	hud.card.again_pressed.connect(play_again)
	hud.card.next_pressed.connect(_play_next)
	hud.card.menu_pressed.connect(menu_pressed.emit)
	if get_tree().current_scene == self:
		var first := StageList.next_ready()
		if first:
			play(first.id)


## Play a stage from the list, on top of what the earlier ones built.
func play(id: StringName, from: BuildState = null) -> void:
	_info = StageList.find(id)
	assert(_info and _info.is_ready(), "There is no stage called %s yet" % id)
	_open(_info.new_stage(), from)


## Play a stage that is not on the list, such as a first lesson.
func play_stage(new_stage: Stage, from: BuildState = null) -> void:
	_info = null
	_open(new_stage, from)


static func header_for(info: StageInfo) -> String:
	return "%d/%d  %s" % [info.number, StageList.STAGES.size(), info.title]


func play_again() -> void:
	if _info:
		play(_info.id, BuildState.from_dict(_before))


## Swing over to the tools and materials while the stage waits.
func open_yard() -> void:
	if stage and _info and not hud.card.visible:
		yard.open(camera, hud.usable_tools())


func _wait_for_yard(waiting: bool) -> void:
	hud.visible = not waiting
	camera.set_process_unhandled_input(not waiting)
	if stage:
		stage.process_mode = Node.PROCESS_MODE_DISABLED if waiting else Node.PROCESS_MODE_INHERIT


func _on_tapped(at: Vector2) -> void:
	if yard.is_tapped(camera, at):
		open_yard()
	else:
		_tell(&"tap", [at])


func _open(new_stage: Stage, from: BuildState) -> void:
	if from:
		state = from
	_before = state.to_dict()
	yard.close()
	_close()
	_show_built()
	hud.clear()
	hud.earlier_notes = state.notes
	# Without a menu to go to, there is no button for it.
	hud.set_has_menu(menu_pressed.has_connections())
	if _info:
		hud.set_header(header_for(_info))
	yard.visible = _info != null
	hud.yard_button.visible = _info != null
	if _info:
		yard.set_up(_info)
	camera.held_still = false
	stage = new_stage
	stage.state = state
	stage.camera = camera
	stage.hud = hud
	stage.sounds = sounds
	stage.earlier = _built
	stage.finished.connect(_on_finished.bind(stage))
	add_child(stage)
	stage.begin()


func _close() -> void:
	if stage:
		# It lasts until the end of the frame, and must not do anything more meanwhile.
		stage.process_mode = Node.PROCESS_MODE_DISABLED
		stage.queue_free()
		stage = null


func _show_built() -> void:
	_built.visible = true
	for child in _built.get_children():
		_built.remove_child(child)
		child.queue_free()
	if not _info:
		return
	for earlier in StageList.all().slice(0, _info.number - 1):
		var work: StageBuilt = earlier.new_built()
		if work:
			work.name = String(earlier.id)
			_built.add_child(work)
			work.show_state(state)


func _tell(what: StringName, words := []) -> void:
	if stage and not hud.card.visible:
		stage.callv(what, words)


func _wants_stroke(at: Vector2) -> bool:
	return stage != null and not hud.card.visible and stage.wants_stroke(at)


func _on_finished(facts: Dictionary, from: Stage) -> void:
	if from != stage:
		return
	if not _info:
		stage_finished.emit(&"", state)
		return
	state.record(_info.id, facts, hud.notes_now())
	hud.wait_with("")
	hud.set_flow("")
	hud.card.show_stage(_info, StageList.next_ready(_info.id))
	stage_finished.emit(_info.id, state)


func _play_next() -> void:
	var following := StageList.next_ready(_info.id)
	if following:
		play(following.id)
	else:
		menu_pressed.emit()
