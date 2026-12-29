class_name Hud
extends CanvasLayer
## Buttons and words. Buttons are finger sized, and nothing here blocks taps on the wall.

signal tool_chosen(tool: WindowWallLevel.Tool)
signal roof_pressed
signal rewind_pressed
signal weight_toggled(on: bool)
signal restart_pressed

const INK := Color(0.10, 0.13, 0.18)
const PAPER := Color(0.98, 0.96, 0.91)
const BLUE := Color(0.13, 0.42, 0.75)
const ORANGE := Color(0.93, 0.52, 0.13)

var tool_buttons: Dictionary[WindowWallLevel.Tool, Button] = {}
var roof_button: Button
var rewind_button: Button
var weight_button: Button
var notebook_button: Button
var restart_button: Button
var message := Label.new()
var goals := Label.new()
var notebook := PanelContainer.new()

var _goals_panel: PanelContainer
var _edges := MarginContainer.new()


func _ready() -> void:
	_edges.set_anchors_preset(Control.PRESET_FULL_RECT)
	_edges.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_edges)
	get_viewport().size_changed.connect(_fit_safe_area)
	_fit_safe_area()
	_build_message()
	_build_side()
	_build_bottom()
	_build_notebook()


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
	style.set_corner_radius_all(12)
	style.set_content_margin_all(12)
	style.content_margin_left = 18
	style.content_margin_right = 18
	if border.a > 0.0:
		style.border_color = border
		style.set_border_width_all(3)
	return style


func _button(text: String, color: Color, toggle := false) -> Button:
	var button := Button.new()
	button.text = text
	button.toggle_mode = toggle
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(140, 68)
	button.add_theme_font_size_override("font_size", 19)
	var ink := INK if color == PAPER else Color.WHITE
	for state: String in ["font_color", "font_hover_color", "font_focus_color"]:
		button.add_theme_color_override(state, ink)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	button.add_theme_color_override("font_hover_pressed_color", Color.WHITE)
	button.add_theme_color_override("font_disabled_color", Color(ink, 0.5))
	button.add_theme_stylebox_override("normal", _box(color))
	button.add_theme_stylebox_override("hover", _box(color.lightened(0.12)))
	button.add_theme_stylebox_override("pressed", _box(BLUE if toggle else color.darkened(0.15)))
	button.add_theme_stylebox_override("disabled", _box(Color(color.lerp(Color.GRAY, 0.35), 0.85)))
	return button


func _place(control: Control, across: Control.SizeFlags, down: Control.SizeFlags) -> void:
	control.size_flags_horizontal = across
	control.size_flags_vertical = down
	_edges.add_child(control)


func _build_message() -> void:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _box(Color(PAPER, 0.96)))
	message.custom_minimum_size = Vector2(650, 0)
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.add_theme_font_size_override("font_size", 21)
	message.add_theme_color_override("font_color", INK)
	panel.add_child(message)
	_place(panel, Control.SIZE_SHRINK_CENTER, Control.SIZE_SHRINK_BEGIN)


func _build_side() -> void:
	var right := VBoxContainer.new()
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_theme_constant_override("separation", 10)
	weight_button = _button("Weight view", PAPER, true)
	weight_button.toggled.connect(func(on: bool) -> void: weight_toggled.emit(on))
	notebook_button = _button("Notebook", PAPER, true)
	notebook_button.toggled.connect(func(on: bool) -> void: notebook.visible = on)
	right.add_child(weight_button)
	right.add_child(notebook_button)
	_place(right, Control.SIZE_SHRINK_END, Control.SIZE_SHRINK_BEGIN)

	_goals_panel = PanelContainer.new()
	_goals_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_goals_panel.add_theme_stylebox_override("panel", _box(Color(INK, 0.82)))
	goals.add_theme_font_size_override("font_size", 17)
	goals.add_theme_color_override("font_color", PAPER)
	_goals_panel.add_child(goals)
	_place(_goals_panel, Control.SIZE_SHRINK_BEGIN, Control.SIZE_SHRINK_BEGIN)


func _build_bottom() -> void:
	var tray := HBoxContainer.new()
	tray.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tray.add_theme_constant_override("separation", 10)
	var group := ButtonGroup.new()
	for tool: WindowWallLevel.Tool in WindowWallLevel.Tool.values():
		var button := _button(WindowWallText.TOOL_NAMES[tool], PAPER, true)
		button.button_group = group
		button.pressed.connect(func() -> void: tool_chosen.emit(tool))
		tool_buttons[tool] = button
		tray.add_child(button)
	_place(tray, Control.SIZE_SHRINK_BEGIN, Control.SIZE_SHRINK_END)

	var actions := HBoxContainer.new()
	actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	actions.add_theme_constant_override("separation", 10)
	restart_button = _button("Play again", PAPER)
	restart_button.pressed.connect(restart_pressed.emit)
	rewind_button = _button("Rewind", BLUE)
	rewind_button.pressed.connect(rewind_pressed.emit)
	roof_button = _button("Set the roof", ORANGE)
	roof_button.pressed.connect(roof_pressed.emit)
	for button: Button in [restart_button, rewind_button, roof_button]:
		actions.add_child(button)
	_place(actions, Control.SIZE_SHRINK_END, Control.SIZE_SHRINK_END)


func _build_notebook() -> void:
	notebook.visible = false
	notebook.add_theme_stylebox_override("panel", _box(PAPER, Color(0.80, 0.74, 0.62)))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	notebook.add_child(column)
	_place(notebook, Control.SIZE_SHRINK_CENTER, Control.SIZE_SHRINK_CENTER)


func _write_notebook(named: bool) -> void:
	var column := notebook.get_child(0)
	for child in column.get_children():
		column.remove_child(child)
		child.queue_free()
	_note(column, "Site notebook", 24, INK)
	if named:
		for entry: Array in WindowWallText.NOTEBOOK:
			_note(column, entry[0], 19, BLUE)
			_note(column, entry[1], 17, INK)
	else:
		_note(column, "Parts get written down here once you've made them work.", 18, INK)
	_note(column, WindowWallText.DISCLAIMER, 14, Color(INK, 0.7))


func _note(column: Node, text: String, size: int, color: Color) -> void:
	var label := Label.new()
	label.text = text
	label.custom_minimum_size = Vector2(560, 0)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	column.add_child(label)


func refresh(level: WindowWallLevel, tool: WindowWallLevel.Tool) -> void:
	var named := level.phase >= WindowWallLevel.Phase.EXPLORE
	message.text = WindowWallText.message(level)
	for each: WindowWallLevel.Tool in tool_buttons:
		var button := tool_buttons[each]
		button.visible = each in level.tools()
		button.set_pressed_no_signal(each == tool)
		var useful := each == WindowWallLevel.Tool.PULL or not level.spots_for(each).is_empty()
		button.disabled = level.is_broken() or not useful
	roof_button.visible = not level.roof_on
	rewind_button.disabled = not level.can_rewind()
	restart_button.visible = level.phase == WindowWallLevel.Phase.DONE
	_goals_panel.visible = named
	goals.text = "Pull pieces out\n%s The header\n%s One the wall can spare" % [
		_tick(level.goal_pulled_header), _tick(level.goal_pulled_spare)
	]
	_write_notebook(named)


func _tick(done: bool) -> String:
	return "[x]" if done else "[  ]"
