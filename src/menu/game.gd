class_name Game
extends Node
## Where the game opens. It moves between the menu, the first job and the stages, and saves.

const BUILD := preload("res://scenes/build.tscn")

var save: SaveFile
var menu: MainMenu
var build: BuildGame
## Seconds for the page to turn blue and back. 0 changes at once.
var fade := 0.2

var _cover := ColorRect.new()
var _is_changing := false


func _ready() -> void:
	if not save:
		save = SaveFile.read()
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	_cover.color = Color(Blueprint.PAPER, 0.0)
	_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_cover)
	_open_menu()


func show_menu() -> void:
	_change_to(_open_menu)


## Play a stage. Starting the office for the first time begins with the practice bench.
func play(id: StringName) -> void:
	_change_to(_open_stage.bind(id))


func practice(before_stage: StringName = &"") -> void:
	_change_to(_open_practice.bind(before_stage))


func _change_to(open: Callable) -> void:
	if _is_changing:
		return
	if fade <= 0.0:
		open.call()
		return
	_is_changing = true
	# Swallow taps until the new page shows.
	_cover.mouse_filter = Control.MOUSE_FILTER_STOP
	var tween := create_tween()
	tween.tween_property(_cover, "color:a", 1.0, fade)
	tween.tween_callback(open)
	tween.tween_property(_cover, "color:a", 0.0, fade)
	await tween.finished
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_is_changing = false


func _open_menu() -> void:
	_clear()
	menu = MainMenu.new(BuildState.from_dict(save.build), save.sound)
	menu.start_chosen.connect(_on_start)
	menu.stage_chosen.connect(play)
	menu.practice_chosen.connect(practice)
	menu.sound_toggled.connect(_keep_sound)
	menu.start_over_chosen.connect(
		func() -> void:
			save.start_over()
			show_menu()
	)
	add_child(menu)


func _on_start(id: StringName) -> void:
	if save.practiced:
		play(id)
	else:
		practice(id)


func _open_stage(id: StringName) -> void:
	_open_build()
	build.play(id, BuildState.from_dict(save.build))


func _open_practice(before_stage: StringName) -> void:
	_open_build()
	var job := FirstJob.new()
	if before_stage == &"":
		job.ending = "Back to the menu"
	build.stage_finished.connect(_on_practiced.bind(before_stage), CONNECT_ONE_SHOT)
	build.play_stage(job, BuildState.from_dict(save.build))


func _open_build() -> void:
	_clear()
	build = BUILD.instantiate()
	add_child(build)
	# Connect these before playing, because the Menu buttons only show if they lead somewhere.
	build.menu_pressed.connect(show_menu)
	build.hud.sound_button.button_pressed = save.sound
	build.hud.sound_toggled.connect(_keep_sound)
	build.stage_finished.connect(_keep_build)


func _keep_build(id: StringName, state: BuildState) -> void:
	# The practice bench has no id, and leaves nothing behind.
	if id != &"":
		save.build = state.to_dict()
		save.write()


func _keep_sound(on: bool) -> void:
	save.sound = on
	save.write()


func _on_practiced(_id: StringName, _state: BuildState, before_stage: StringName) -> void:
	save.practiced = true
	save.write()
	if before_stage == &"":
		show_menu()
	else:
		play(before_stage)


func _clear() -> void:
	for page: Node in [menu, build]:
		if page:
			remove_child(page)
			page.queue_free()
	menu = null
	build = null
