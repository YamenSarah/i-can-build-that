class_name Hud
extends CanvasLayer
## Buttons and words. Buttons are finger sized, and nothing here blocks taps on the wall.

signal tool_chosen(tool: WallSite.Tool)
signal roof_pressed
signal rewind_pressed
signal weight_toggled(on: bool)
signal restart_pressed
signal next_pressed
signal sound_toggled(on: bool)
signal skip_pressed

const DEEP := Color("0c2a50")
const CHALK := Color("e4f1ff")
const BLUE := Color("2c66ac")
const ORANGE := Color("f59a2e")
## The layout is drawn for this size, and scales with bigger and smaller windows.
const DESIGN_SIZE := Vector2(1280, 720)
## Buttons never shrink below this, so they stay finger sized on a phone.
const SMALLEST_SCALE := 0.68
## Below this width the tools and actions no longer fit side by side.
const NARROW := 930.0
## Room kept free on each side of the message for the goals and the side buttons.
const SIDE_ROOM := 258.0
const GAP := 10

var tool_buttons: Dictionary[WallSite.Tool, Button] = {}
var roof_button: Button
var rewind_button: Button
var weight_button: Button
var notebook_button: Button
var restart_button: Button
var next_button: Button
var skip_button: Button
var message := Label.new()
var goals := Label.new()
var notebook := PanelContainer.new()

var _goals_panel: PanelContainer
var _edges := MarginContainer.new()
var _message_panel := PanelContainer.new()
var _tray := GridContainer.new()
## These move out of the way of the message and the tools on a narrow screen.
var _under_message: Array[MarginContainer] = []
var _over_tray := MarginContainer.new()
var _note_width := 560.0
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


func _box(color: Color, border := Color.TRANSPARENT) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(5)
	style.set_content_margin_all(12)
	style.content_margin_left = 18
	style.content_margin_right = 18
	if border.a > 0.0:
		style.border_color = border
		style.set_border_width_all(2)
	return style


func _button(text: String, color: Color, toggle := false) -> Button:
	var button := Button.new()
	button.text = text
	button.toggle_mode = toggle
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(140, 68)
	button.add_theme_font_size_override("font_size", 19)
	var ink := DEEP if color == ORANGE else CHALK
	var edge := ORANGE if color == ORANGE else Color(CHALK, 0.7)
	for state: String in ["font_color", "font_hover_color", "font_focus_color"]:
		button.add_theme_color_override(state, ink)
	# A chosen tool is filled in with chalk.
	var chosen := DEEP if toggle else ink
	button.add_theme_color_override("font_pressed_color", chosen)
	button.add_theme_color_override("font_hover_pressed_color", chosen)
	button.add_theme_color_override("font_disabled_color", Color(ink, 0.5))
	button.add_theme_stylebox_override("normal", _box(color, edge))
	button.add_theme_stylebox_override("hover", _box(color.lightened(0.12), edge))
	var down := CHALK if toggle else color.darkened(0.15)
	button.add_theme_stylebox_override("pressed", _box(down, edge))
	button.add_theme_stylebox_override(
		"disabled", _box(Color(color.darkened(0.15), 0.85), Color(edge, 0.25))
	)
	return button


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
	panel.add_theme_stylebox_override("panel", _box(Color(DEEP, 0.94), Color(CHALK, 0.7)))
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.add_theme_font_size_override("font_size", 21)
	message.add_theme_color_override("font_color", CHALK)
	panel.add_child(message)
	_place(panel, Control.SIZE_SHRINK_CENTER, Control.SIZE_SHRINK_BEGIN)


func _build_side() -> void:
	var right := VBoxContainer.new()
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_theme_constant_override("separation", 10)
	weight_button = _button("Weight view", DEEP, true)
	weight_button.toggled.connect(func(on: bool) -> void: weight_toggled.emit(on))
	notebook_button = _button("Notebook", DEEP, true)
	notebook_button.toggled.connect(func(on: bool) -> void: notebook.visible = on)
	right.add_child(weight_button)
	right.add_child(notebook_button)
	_place_under_message(right, Control.SIZE_SHRINK_END)

	_goals_panel = PanelContainer.new()
	_goals_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_goals_panel.add_theme_stylebox_override("panel", _box(Color(DEEP, 0.82)))
	goals.add_theme_font_size_override("font_size", 17)
	goals.add_theme_color_override("font_color", CHALK)
	_goals_panel.add_child(goals)
	_place_under_message(_goals_panel, Control.SIZE_SHRINK_BEGIN)


func _build_bottom() -> void:
	var tray := _tray
	tray.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tray.add_theme_constant_override("h_separation", GAP)
	tray.add_theme_constant_override("v_separation", GAP)
	var group := ButtonGroup.new()
	for tool: WallSite.Tool in WallSite.Tool.values():
		var button := _button(WindowWallText.TOOL_NAMES[tool], DEEP, true)
		button.button_group = group
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(func() -> void: tool_chosen.emit(tool))
		tool_buttons[tool] = button
		tray.add_child(button)
	_place(tray, Control.SIZE_SHRINK_BEGIN, Control.SIZE_SHRINK_END)

	var actions := HBoxContainer.new()
	actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	actions.add_theme_constant_override("separation", 10)
	restart_button = _button("Play again", DEEP)
	restart_button.pressed.connect(restart_pressed.emit)
	rewind_button = _button("Rewind", BLUE)
	rewind_button.pressed.connect(rewind_pressed.emit)
	roof_button = _button("Set the roof", ORANGE)
	roof_button.pressed.connect(roof_pressed.emit)
	next_button = _button("Next", ORANGE)
	next_button.pressed.connect(next_pressed.emit)
	for button: Button in [restart_button, rewind_button, roof_button, next_button]:
		actions.add_child(button)
	_place_in(_over_tray, actions, Control.SIZE_SHRINK_END, Control.SIZE_SHRINK_END)


func _build_notebook() -> void:
	notebook.visible = false
	notebook.add_theme_stylebox_override("panel", _box(DEEP, CHALK))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	notebook.add_child(column)
	_notes.add_theme_constant_override("separation", 8)
	_notes.minimum_size_changed.connect(_fit_notebook)
	_notes_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_notes_scroll.add_child(_notes)
	column.add_child(_notes_scroll)
	# On a phone the notebook covers the button that opened it.
	var close := _button("Close", BLUE)
	close.pressed.connect(func() -> void: notebook_button.button_pressed = false)
	var sound := _button("Sound on", DEEP, true)
	sound.button_pressed = true
	sound.toggled.connect(
		func(on: bool) -> void:
			sound.text = "Sound on" if on else "Sound off"
			sound_toggled.emit(on)
	)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", GAP)
	for button: Button in [sound, close]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(button)
	column.add_child(row)
	skip_button = _button("Skip to nailing", ORANGE)
	skip_button.pressed.connect(
		func() -> void:
			notebook_button.button_pressed = false
			skip_pressed.emit()
	)
	column.add_child(skip_button)
	_place(notebook, Control.SIZE_SHRINK_CENTER, Control.SIZE_SHRINK_CENTER)


func _write_notebook(phase: WindowWallLevel.Phase) -> void:
	for child in _notes.get_children():
		_notes.remove_child(child)
		child.queue_free()
	_note(_notes, "Site notebook", 30, CHALK, true)
	if phase < WindowWallLevel.Phase.EXPLORE:
		_note(_notes, "Parts get written down here once you've made them work.", 18, CHALK)
	for entry: Array in WindowWallText.NOTEBOOK:
		if phase >= entry[0]:
			_note(_notes, entry[1], 23, ORANGE, true)
			_note(_notes, entry[2], 17, CHALK)
	_note(_notes, WindowWallText.DISCLAIMER, 14, Color(CHALK, 0.75))


func _note(column: Node, text: String, size: int, color: Color, lettered := false) -> void:
	var label := Label.new()
	label.text = text
	label.custom_minimum_size = Vector2(_note_width, 0)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	if lettered:
		label.add_theme_font_override("font", Blueprint.LETTERING)
	column.add_child(label)


func refresh(level: WindowWallLevel, tool: WallSite.Tool) -> void:
	message.text = WindowWallText.message(level)
	var tools := level.tools()
	_tray.visible = not tools.is_empty()
	for each: WallSite.Tool in tool_buttons:
		var button := tool_buttons[each]
		button.visible = each in tools
		button.set_pressed_no_signal(each == tool)
		var needs_spot := not (
			each in [WallSite.Tool.PULL, WallSite.Tool.HAMMER, WallSite.Tool.NAIL_GUN]
		)
		var useful := not needs_spot or not level.spots_for(each).is_empty()
		button.disabled = level.site().is_broken() or not useful
	roof_button.visible = level.can_use_roof_button()
	skip_button.visible = level.phase < WindowWallLevel.Phase.NAIL
	roof_button.text = WindowWallText.roof_button(level)
	next_button.visible = level.can_move_on()
	next_button.text = WindowWallText.next_button(level)
	rewind_button.visible = not tools.is_empty()
	rewind_button.disabled = not level.can_rewind()
	restart_button.visible = level.phase == WindowWallLevel.Phase.DONE
	# Seeing the answer would spoil the inspector's question.
	weight_button.disabled = (
		(level.is_tracing() and not level.trace.is_finished()) or level.is_nailing()
	)
	goals.text = WindowWallText.goals(level)
	_goals_panel.visible = goals.text != ""
	_write_notebook(level.phase)
	_stack()


## While something plays out on site, say so and put the buttons away.
func wait_with(text: String) -> void:
	message.text = text
	_tray.visible = false
	_goals_panel.visible = false
	for button: Button in [roof_button, next_button, rewind_button]:
		button.visible = false
	_stack()
