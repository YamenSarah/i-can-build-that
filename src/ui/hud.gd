class_name Hud
extends CanvasLayer
## The buttons and words every stage shares. A stage says what to show with the set_ functions,
## and an empty label hides a button. Nothing here blocks taps on the site.

signal tool_chosen(id: StringName)
signal main_pressed
signal rewind_pressed
signal flow_toggled(on: bool)
signal next_pressed
signal sound_toggled(on: bool)
signal menu_pressed
signal shortcut_pressed

const DISCLAIMER := (
	"Simplified US wood framing with teaching numbers. For a real project, "
	+ "check your local code and permits."
)
## The layout is drawn for this size, and scales with bigger and smaller windows.
const DESIGN_SIZE := Vector2(1280, 720)
## Buttons never shrink below this, so they stay finger sized on a phone.
const SMALLEST_SCALE := 0.68
## Below this width the tools and actions no longer fit side by side.
const NARROW := 930.0
## Room kept free on each side of the message for the goals and the side buttons.
const SIDE_ROOM := 258.0
const GAP := UiKit.GAP

var tool_buttons: Dictionary[StringName, Button] = {}
var main_button: Button
var rewind_button: Button
var flow_button: Button
var notebook_button: Button
var next_button: Button
var shortcut_button: Button
var message := Label.new()
var goals := Label.new()
var header := UiKit.label("", 22, UiKit.CHALK, true)
var notebook := PanelContainer.new()
var card := StageCard.new()
## What the player learned in earlier stages, as [title, text] pairs.
var earlier_notes: Array = []

var _menu_button: Button
var _goals_panel: PanelContainer
var _edges := MarginContainer.new()
var _message_panel := PanelContainer.new()
var _tray := GridContainer.new()
## These move out of the way of the message and the tools on a narrow screen.
var _under_message: Array[MarginContainer] = []
var _over_tray := MarginContainer.new()
var _note_width := 560.0
var _stage_notes: Array = []
var _notes := VBoxContainer.new()
var _notes_scroll := ScrollContainer.new()


func _ready() -> void:
	_edges.set_anchors_preset(Control.PRESET_FULL_RECT)
	_edges.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_edges)
	_build_message()
	_build_side()
	_build_bottom()
	_build_notebook()
	_place(card, Control.SIZE_SHRINK_CENTER, Control.SIZE_SHRINK_CENTER)
	get_window().size_changed.connect(_fit_screen)
	_message_panel.resized.connect(_stack)
	_tray.resized.connect(_stack)
	_fit_screen()


## How big to draw the interface, in screen pixels per design unit.
## Density is the number of real pixels in one point, such as 3 on many phones.
static func scale_for(window: Vector2, density: float) -> float:
	var points := window / density
	var fit := minf(points.x / DESIGN_SIZE.x, points.y / DESIGN_SIZE.y)
	return maxf(fit, SMALLEST_SCALE) * density


func _fit_screen() -> void:
	var window := get_window()
	var density := maxf(1.0, DisplayServer.screen_get_scale())
	window.content_scale_factor = scale_for(Vector2(window.size), density)
	# Drawing the 3D scene at 3 pixels per point costs a lot and looks no better.
	window.scaling_3d_scale = minf(1.0, 2.0 / density)
	_fit_safe_area()
	var width := _screen_width()
	var narrow := width < NARROW
	message.custom_minimum_size.x = minf(
		650.0, width - (70.0 if narrow else SIDE_ROOM * 2.0 + 68.0)
	)
	_note_width = minf(860.0, width - 80.0)
	for label in _notes.find_children("*", "Label", true, false):
		(label as Label).custom_minimum_size.x = _note_width
	card.set_width(minf(560.0, width - 80.0))
	_tray.columns = 2 if narrow else 4
	_tray.size_flags_horizontal = Control.SIZE_FILL if narrow else Control.SIZE_SHRINK_BEGIN
	_stack()
	_fit_notebook()


## Let long notes scroll, so Close always stays on screen.
func _fit_notebook() -> void:
	var room := get_viewport().get_visible_rect().size.y - 228.0
	_notes_scroll.custom_minimum_size.y = minf(_notes.get_combined_minimum_size().y, room)


func _screen_width() -> float:
	return get_viewport().get_visible_rect().size.x


## Narrow screens stack things that sit side by side on wide ones.
func _stack() -> void:
	var narrow := _screen_width() < NARROW
	var top := int(_message_panel.size.y) + GAP if narrow else 0
	for box in _under_message:
		box.add_theme_constant_override("margin_top", top)
	var bottom := int(_tray.size.y) + GAP if narrow and _tray.visible else 0
	_over_tray.add_theme_constant_override("margin_bottom", bottom)


## Keep clear of the notch and the home bar on phones.
func _fit_safe_area() -> void:
	var margins := {"left": 16.0, "top": 14.0, "right": 16.0, "bottom": 14.0}
	if OS.has_feature("mobile"):
		var safe := Rect2(DisplayServer.get_display_safe_area())
		var screen := Vector2(DisplayServer.window_get_size())
		var scale := get_viewport().get_visible_rect().size / screen
		margins.left = maxf(margins.left, safe.position.x * scale.x)
		margins.top = maxf(margins.top, safe.position.y * scale.y)
		margins.right = maxf(margins.right, (screen.x - safe.end.x) * scale.x)
		margins.bottom = maxf(margins.bottom, (screen.y - safe.end.y) * scale.y)
	for side: String in margins:
		_edges.add_theme_constant_override("margin_" + side, int(margins[side]))


func _place(control: Control, across: Control.SizeFlags, down: Control.SizeFlags) -> void:
	control.size_flags_horizontal = across
	control.size_flags_vertical = down
	_edges.add_child(control)


## Place something in a wrapper that can push it clear of its neighbors.
func _place_in(
	box: MarginContainer, control: Control, across: Control.SizeFlags, down: Control.SizeFlags
) -> void:
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(control)
	_place(box, across, down)


func _place_under_message(control: Control, across: Control.SizeFlags) -> void:
	var box := MarginContainer.new()
	_under_message.append(box)
	_place_in(box, control, across, Control.SIZE_SHRINK_BEGIN)


func _build_message() -> void:
	var panel := _message_panel
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override(
		"panel", UiKit.box(Color(UiKit.DEEP, 0.94), Color(UiKit.CHALK, 0.7))
	)
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.add_theme_font_size_override("font_size", 21)
	message.add_theme_color_override("font_color", UiKit.CHALK)
	panel.add_child(message)
	_place(panel, Control.SIZE_SHRINK_CENTER, Control.SIZE_SHRINK_BEGIN)


func _build_side() -> void:
	var right := VBoxContainer.new()
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_theme_constant_override("separation", 10)
	flow_button = UiKit.button("Weight view", UiKit.DEEP, true)
	flow_button.toggled.connect(func(on: bool) -> void: flow_toggled.emit(on))
	notebook_button = UiKit.button("Notebook", UiKit.DEEP, true)
	notebook_button.toggled.connect(func(on: bool) -> void: notebook.visible = on)
	right.add_child(flow_button)
	right.add_child(notebook_button)
	_place_under_message(right, Control.SIZE_SHRINK_END)

	_goals_panel = PanelContainer.new()
	_goals_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_goals_panel.add_theme_stylebox_override("panel", UiKit.box(Color(UiKit.DEEP, 0.82)))
	var lines := VBoxContainer.new()
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.add_child(header)
	lines.add_child(goals)
	_goals_panel.add_child(lines)
	goals.add_theme_font_size_override("font_size", 17)
	goals.add_theme_color_override("font_color", UiKit.CHALK)
	_place_under_message(_goals_panel, Control.SIZE_SHRINK_BEGIN)


func _build_bottom() -> void:
	var tray := _tray
	tray.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tray.add_theme_constant_override("h_separation", GAP)
	tray.add_theme_constant_override("v_separation", GAP)
	_place(tray, Control.SIZE_SHRINK_BEGIN, Control.SIZE_SHRINK_END)

	var actions := HBoxContainer.new()
	actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	actions.add_theme_constant_override("separation", 10)
	rewind_button = UiKit.button("Rewind", UiKit.BLUE)
	rewind_button.pressed.connect(rewind_pressed.emit)
	main_button = UiKit.button("Test it", UiKit.ORANGE)
	main_button.pressed.connect(main_pressed.emit)
	next_button = UiKit.button("Next", UiKit.ORANGE)
	next_button.pressed.connect(next_pressed.emit)
	for button: Button in [rewind_button, main_button, next_button]:
		actions.add_child(button)
	_place_in(_over_tray, actions, Control.SIZE_SHRINK_END, Control.SIZE_SHRINK_END)


func _build_notebook() -> void:
	notebook.visible = false
	notebook.add_theme_stylebox_override("panel", UiKit.box(UiKit.DEEP, UiKit.CHALK))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	notebook.add_child(column)
	_notes.add_theme_constant_override("separation", 8)
	_notes.minimum_size_changed.connect(_fit_notebook)
	_notes_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_notes_scroll.add_child(_notes)
	column.add_child(_notes_scroll)
	# On a phone the notebook covers the button that opened it.
	var close := UiKit.button("Close", UiKit.BLUE)
	close.pressed.connect(func() -> void: notebook_button.button_pressed = false)
	var sound := UiKit.button("Sound on", UiKit.DEEP, true)
	sound.button_pressed = true
	sound.toggled.connect(
		func(on: bool) -> void:
			sound.text = "Sound on" if on else "Sound off"
			sound_toggled.emit(on)
	)
	_menu_button = UiKit.button("Menu", UiKit.DEEP)
	_menu_button.pressed.connect(menu_pressed.emit)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", GAP)
	for button: Button in [sound, _menu_button, close]:
		button.custom_minimum_size.x = 90
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(button)
	column.add_child(row)
	shortcut_button = UiKit.button("", UiKit.ORANGE)
	shortcut_button.pressed.connect(
		func() -> void:
			notebook_button.button_pressed = false
			shortcut_pressed.emit()
	)
	column.add_child(shortcut_button)
	_place(notebook, Control.SIZE_SHRINK_CENTER, Control.SIZE_SHRINK_CENTER)


## Start a stage with nothing on screen.
func clear() -> void:
	set_header("")
	set_message("")
	set_goals("")
	set_tools([], &"")
	set_main("")
	set_next("")
	set_rewind(false)
	set_flow("")
	set_shortcut("")
	flow_button.set_pressed_no_signal(false)
	notebook_button.button_pressed = false
	card.visible = false
	earlier_notes = []
	set_notes([])


func set_has_menu(has_menu: bool) -> void:
	_menu_button.visible = has_menu
	card.menu_button.visible = has_menu


func set_header(text: String) -> void:
	header.text = text
	header.visible = text != ""
	_goals_panel.visible = header.visible or goals.visible


func set_message(text: String) -> void:
	message.text = text
	_message_panel.visible = text != ""
	_stack()


func set_goals(text: String) -> void:
	goals.text = text
	goals.visible = text != ""
	_goals_panel.visible = header.visible or goals.visible


## Fill the tray. Calling it again with the same tools only updates them.
func set_tools(choices: Array[ToolChoice], chosen: StringName) -> void:
	var ids: Array = choices.map(func(choice: ToolChoice) -> StringName: return choice.id)
	if ids != tool_buttons.keys():
		for button: Button in tool_buttons.values():
			_tray.remove_child(button)
			button.queue_free()
		tool_buttons.clear()
		for id: StringName in ids:
			tool_buttons[id] = _tool_button(id)
	for choice in choices:
		var button := tool_buttons[choice.id]
		button.text = choice.label
		button.disabled = not choice.usable
		button.set_pressed_no_signal(choice.id == chosen)
	_tray.visible = not choices.is_empty()
	_stack()


func _tool_button(id: StringName) -> Button:
	var button := UiKit.button("", UiKit.DEEP, true)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(
		func() -> void:
			for other in tool_buttons:
				tool_buttons[other].set_pressed_no_signal(other == id)
			tool_chosen.emit(id)
	)
	_tray.add_child(button)
	return button


## The one orange button: a test, or whatever matters most right now.
func set_main(label: String) -> void:
	_label_button(main_button, label)


func set_next(label: String) -> void:
	_label_button(next_button, label)


func set_rewind(shown: bool, usable := true) -> void:
	rewind_button.visible = shown
	rewind_button.disabled = not usable


## The button that shows what moves through the building, such as weight, water or heat.
func set_flow(label: String, usable := true) -> void:
	_label_button(flow_button, label)
	flow_button.disabled = not usable


func is_flow_on() -> bool:
	return flow_button.visible and flow_button.button_pressed and not flow_button.disabled


## An extra button in the notebook.
func set_shortcut(label: String) -> void:
	_label_button(shortcut_button, label)


func _label_button(button: Button, label: String) -> void:
	button.text = label
	button.visible = label != ""


## What this stage has taught so far, as [title, text] pairs. Say something else until then.
func set_notes(notes: Array, nothing_yet := "") -> void:
	_stage_notes = notes
	for child in _notes.get_children():
		_notes.remove_child(child)
		child.queue_free()
	_note("Site notebook", 30, UiKit.CHALK, true)
	if notes.is_empty() and nothing_yet:
		_note(nothing_yet, 18)
	for note: Array in notes + _older_notes():
		_note(note[0], 23, UiKit.ORANGE, true)
		_note(note[1], 17)
	_note(DISCLAIMER, 14, Color(UiKit.CHALK, 0.75))


func notes_now() -> Array:
	return _stage_notes


## Earlier notes, without the ones this stage has just written again.
func _older_notes() -> Array:
	var titles := _stage_notes.map(func(note: Array) -> String: return note[0])
	return earlier_notes.filter(func(note: Array) -> bool: return not note[0] in titles)


func _note(text: String, size: int, color := UiKit.CHALK, lettered := false) -> void:
	var label := UiKit.label(text, size, color, lettered)
	label.custom_minimum_size = Vector2(_note_width, 0)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_notes.add_child(label)


## While something plays out on site, say so and put the buttons away. Set them again after.
func wait_with(text: String) -> void:
	set_message(text)
	set_goals("")
	set_tools([], &"")
	set_main("")
	set_next("")
	set_rewind(false)
