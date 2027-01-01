class_name MainMenu
extends Node3D
## The first screen. The office behind the buttons is as real as the player has built it.

signal stage_chosen(id: StringName)
signal practice_chosen
signal sound_toggled(on: bool)
signal start_over_chosen

enum Page { HOME, STAGES, SETTINGS }

## The layout is drawn for this size, and scales with bigger and smaller windows.
const PANEL_WIDTH := 470.0
## Below this width everything stacks, with the office on top.
const NARROW := 930.0
const SWAY := 0.05
const LOOK_AT := Vector3(0.0, 1.05, -1.07)
const TITLE := "I Can\nBuild That"
const PITCH := "Build a backyard office from bare ground to the finished room, and find out what every piece is for."
const TEACHING_NOTE := (
	"Simplified US wood framing with teaching numbers. For a real project, "
	+ "check your local code and permits."
)

var page := Page.HOME
var office := OfficeModel.new()
var camera := OrbitCamera.new()
var start_button: Button
var stages_button: Button
var settings_button: Button
var sound_button: Button
var practice_button: Button
var start_over_button: Button
var build_button: Button
var back_button: Button
var stage_buttons: Dictionary[StringName, Button] = {}

var _state: BuildState
var _sound: bool
var _chosen: StageInfo
var _edges := MarginContainer.new()
var _panel := PanelContainer.new()
var _header := HBoxContainer.new()
var _page_title: Label
var _home := VBoxContainer.new()
var _stages := VBoxContainer.new()
var _settings := VBoxContainer.new()
var _title := Label.new()
var _pitch: Label
var _progress := Label.new()
var _sheet := PanelContainer.new()
var _stage_title: Label
var _stage_line: Label
var _list_scroll := ScrollContainer.new()
var _list := VBoxContainer.new()
var _really_start_over := false
var _time := 0.0
var _last_yaw := 0.0


func _init(state: BuildState, sound_on := true) -> void:
	_state = state
	_sound = sound_on


func _ready() -> void:
	var ground := SiteView.new()
	ground.office.visible = false
	add_child(ground)
	add_child(office)
	add_child(camera)
	camera.yaw = deg_to_rad(-34.0)
	camera.pitch = deg_to_rad(13.0)
	_build_screen()
	get_window().size_changed.connect(_fit_screen)
	show_page(Page.HOME)
	office.snap()
	_fit_screen()


## Sway slowly, so the office never looks like a still picture. A drag takes over.
func _process(delta: float) -> void:
	_time += delta
	var yaw := sin(_time * 0.25) * SWAY * 4.0
	camera.orbit(Vector2((_last_yaw - yaw) / 0.006, 0.0))
	_last_yaw = yaw


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and page != Page.HOME:
		show_page(Page.HOME)


func show_page(new_page: Page) -> void:
	page = new_page
	_home.visible = page == Page.HOME
	_stages.visible = page == Page.STAGES
	_settings.visible = page == Page.SETTINGS
	_header.visible = page != Page.HOME
	_page_title.text = "Choose a stage" if page == Page.STAGES else "Settings"
	_ask_start_over(false)
	if page == Page.STAGES:
		choose(_chosen if _chosen else suggested())
	else:
		office.show_stages(_done_numbers())
	_fit_screen()
	if page == Page.STAGES and _chosen:
		# The list has no size until it has been laid out once.
		await get_tree().process_frame
		_list_scroll.ensure_control_visible(stage_buttons[_chosen.id])


## The first stage that is not built yet and can be played, or the last one that can.
func suggested() -> StageInfo:
	var found: StageInfo
	for stage in StageList.all():
		if stage.is_ready():
			found = stage
			if not _state.is_done(stage.id):
				return stage
	return found


## Show the office the way this stage finds it, with the stage's own work lit up.
func choose(stage: StageInfo) -> void:
	_chosen = stage
	for id in stage_buttons:
		stage_buttons[id].set_pressed_no_signal(stage != null and id == stage.id)
	if not stage:
		return
	var before: Array[int] = []
	for number in range(1, stage.number):
		before.append(number)
	office.show_stages(before, stage.number)
	_stage_title.text = "%d. %s" % [stage.number, stage.title]
	_stage_line.text = stage.line
	build_button.disabled = not stage.is_ready()
	if not stage.is_ready():
		build_button.text = "Coming soon"
	else:
		build_button.text = "Build it again" if _state.is_done(stage.id) else "Build this stage"


func _done_numbers() -> Array[int]:
	var found: Array[int] = []
	for stage in StageList.all():
		if _state.is_done(stage.id):
			found.append(stage.number)
	return found


func _is_finished() -> bool:
	return suggested() == null or _state.is_done(suggested().id)


func _start() -> void:
	if _is_finished():
		show_page(Page.STAGES)
	else:
		stage_chosen.emit(suggested().id)


func _build_screen() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_edges.set_anchors_preset(Control.PRESET_FULL_RECT)
	_edges.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_edges)
	_letter(_title, 66, UiKit.CHALK)
	_title.text = TITLE
	_title.add_theme_constant_override("line_spacing", -14)
	_edges.add_child(_title)
	_edges.add_child(_panel)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 10)
	_panel.add_child(column)
	_header.add_theme_constant_override("separation", 10)
	column.add_child(_header)
	_page_title = _heading(_header, "")
	_page_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back_button = _button(_header, "Back", UiKit.DEEP, show_page.bind(Page.HOME))
	back_button.custom_minimum_size = Vector2(110, 54)
	for box: VBoxContainer in [_home, _stages, _settings]:
		box.add_theme_constant_override("separation", 10)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(box)
	_build_home()
	_build_stages()
	_build_settings()
	_build_sheet()


func _build_home() -> void:
	_pitch = _words(_home, PITCH, 19)
	_letter(_progress, 22, UiKit.CHALK)
	_home.add_child(_progress)
	var built := _done_numbers().size()
	_progress.text = "%d of %d stages built" % [built, StageList.all().size()]
	_progress.visible = built > 0
	_pitch.visible = built == 0
	var label := "Start building"
	if _is_finished():
		label = "Look back at a stage"
	elif built > 0:
		label = "Continue: %s" % suggested().title
	start_button = _button(_home, label, UiKit.ORANGE, _start)
	stages_button = _button(_home, "Choose a stage", UiKit.DEEP, show_page.bind(Page.STAGES))
	stages_button.visible = not _is_finished()
	settings_button = _button(_home, "Settings", UiKit.DEEP, show_page.bind(Page.SETTINGS))


func _build_stages() -> void:
	_list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list_scroll.add_child(_list)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	_stages.add_child(_list_scroll)
	for stage in StageList.all():
		var button := _button(_list, "%d.  %s" % [stage.number, stage.title], UiKit.DEEP, Callable(), true)
		button.pressed.connect(choose.bind(stage))
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size.y = 54
		# Lets a finger that lands on a button still scroll the list.
		button.mouse_filter = Control.MOUSE_FILTER_PASS
		button.text += _status(stage)
		stage_buttons[stage.id] = button
	_stage_title = _heading(_stages, "")
	_stage_line = _words(_stages, "", 18)
	build_button = _button(
		_stages, "", UiKit.ORANGE, func() -> void: stage_chosen.emit(_chosen.id)
	)


func _status(stage: StageInfo) -> String:
	if _state.is_done(stage.id):
		return "  (built)"
	return "" if stage.is_ready() else "  (coming soon)"


func _build_settings() -> void:
	sound_button = _button(_settings, "", UiKit.DEEP, _toggle_sound)
	_name_sound()
	practice_button = _button(
		_settings, "Play the practice bench", UiKit.DEEP, practice_chosen.emit
	)
	start_over_button = _button(_settings, "", UiKit.DEEP, _start_over)
	_words(_settings, TEACHING_NOTE, 15)


func _toggle_sound() -> void:
	_sound = not _sound
	_name_sound()
	sound_toggled.emit(_sound)


func _name_sound() -> void:
	sound_button.text = "Sound is on" if _sound else "Sound is off"


## Erasing takes a second tap, because it cannot be taken back.
func _start_over() -> void:
	if _really_start_over:
		start_over_chosen.emit()
	else:
		_ask_start_over(true)


func _ask_start_over(asking: bool) -> void:
	_really_start_over = asking
	start_over_button.text = "Erase my office? Tap again" if asking else "Start over"
	start_over_button.visible = not _state.to_dict().is_empty() and not _done_numbers().is_empty()


## The title block in the corner, the way every sheet of a real plan has one.
func _build_sheet() -> void:
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.add_theme_stylebox_override("panel", UiKit.box(Color(UiKit.DEEP, 0.6), Color(UiKit.CHALK, 0.7)))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	_sheet.add_child(grid)
	var next := "All built" if _is_finished() else suggested().title
	for row: Array in [["Project", "Backyard office"], ["Size", "8 ft x 7 ft"], ["Next", next]]:
		for index in 2:
			var label := Label.new()
			_letter(label, 19, Color(UiKit.CHALK, 1.0 if index == 1 else 0.7))
			label.text = row[index]
			grid.add_child(label)
	_sheet.size_flags_horizontal = Control.SIZE_SHRINK_END
	_sheet.size_flags_vertical = Control.SIZE_SHRINK_END
	_edges.add_child(_sheet)


func _letter(label: Label, size: int, color: Color) -> void:
	label.add_theme_font_override("font", Blueprint.LETTERING)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _heading(column: Node, text: String) -> Label:
	var label := Label.new()
	label.text = text
	_letter(label, 28, UiKit.CHALK)
	column.add_child(label)
	return label


func _words(column: Node, text: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", UiKit.CHALK)
	column.add_child(label)
	return label


func _button(
	column: Node, text: String, color: Color, pressed: Callable, toggle := false
) -> Button:
	var button := UiKit.button(text, color, toggle)
	if pressed.is_valid():
		button.pressed.connect(pressed)
	column.add_child(button)
	return button


## Wide screens put the words on the left and the office on the right. Upright ones put the
## office on top.
func _fit_screen() -> void:
	var window := get_window()
	var density := maxf(1.0, DisplayServer.screen_get_scale())
	window.content_scale_factor = Hud.scale_for(Vector2(window.size), density)
	window.scaling_3d_scale = minf(1.0, 2.0 / density)
	var screen := get_viewport().get_visible_rect().size
	var narrow := screen.x < NARROW and screen.y > screen.x
	var open := page != Page.HOME
	for side: String in ["left", "right", "top", "bottom"]:
		_edges.add_theme_constant_override("margin_" + side, 16 if narrow or open else 36)
	_panel.add_theme_stylebox_override(
		"panel",
		UiKit.box(Color(UiKit.DEEP, 0.94), Color(UiKit.CHALK, 0.7)) if open else StyleBoxEmpty.new()
	)
	_title.visible = not open
	_title.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_title.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if narrow else Control.SIZE_SHRINK_BEGIN
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if narrow else HORIZONTAL_ALIGNMENT_LEFT
	_progress.horizontal_alignment = _title.horizontal_alignment
	_pitch.horizontal_alignment = _title.horizontal_alignment
	_panel.size_flags_vertical = Control.SIZE_SHRINK_END
	_panel.size_flags_horizontal = Control.SIZE_FILL if narrow else Control.SIZE_SHRINK_BEGIN
	_panel.custom_minimum_size.x = 0.0 if narrow else PANEL_WIDTH if open else 400.0
	_sheet.visible = not narrow
	_list_scroll.custom_minimum_size.y = (
		screen.y * 0.25 if narrow else maxf(120.0, screen.y - 330.0)
	)
	_aim(narrow, screen)


## Put the office in the part of the screen the words leave free.
func _aim(narrow: bool, screen: Vector2) -> void:
	var home := page == Page.HOME
	camera.focus = LOOK_AT
	camera.distance = (6.6 if home else 7.6) if narrow else 7.0
	var tall := 2.0 * camera.distance * tan(deg_to_rad(camera.fov / 2.0))
	if narrow:
		tall *= screen.y / screen.x
	camera.v_offset = -tall * (0.05 if home else 0.15) if narrow else -tall * 0.05
	camera.h_offset = 0.0 if narrow else -tall * screen.x / screen.y * 0.15
	camera.orbit(Vector2.ZERO)
