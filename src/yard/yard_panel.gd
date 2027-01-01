class_name YardPanel
extends CanvasLayer
## The words and buttons over the tool chest and the materials.

signal tapped(at: Vector2)
signal view_chosen(tools: bool)
signal close_pressed
signal use_pressed
signal put_back_pressed
signal guessed(number: float)
signal list_pressed

const NARROW := 760.0
## How wide the words are when they sit beside the tools instead of under them.
const BESIDE := 330.0

var tools_button := UiKit.button("Tools", UiKit.DEEP, true)
var materials_button := UiKit.button("Materials", UiKit.DEEP, true)
var close_button := UiKit.button("Back to work", UiKit.BLUE)
var use_button := UiKit.button("Use it", UiKit.ORANGE)
var back_button := UiKit.button("Put it back", UiKit.DEEP)
var list_button := UiKit.button("Whole list", UiKit.DEEP)
var guess_buttons: Array[Button] = []
var title := UiKit.label("", 26, UiKit.CHALK, true)
var words := UiKit.label("", 19)
var sketch := CountSketch.new()
var card := PanelContainer.new()

var _edges := MarginContainer.new()
var _scroll := ScrollContainer.new()
var _text := VBoxContainer.new()


func _init() -> void:
	layer = 2
	visible = false
	var catcher := Control.new()
	catcher.set_anchors_preset(Control.PRESET_FULL_RECT)
	catcher.gui_input.connect(_on_input)
	add_child(catcher)
	_edges.set_anchors_preset(Control.PRESET_FULL_RECT)
	_edges.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_edges)
	_build_top()
	_build_card()


func _ready() -> void:
	get_viewport().size_changed.connect(_fit)
	visibility_changed.connect(_fit)


## Show what the card says. Buttons stay hidden unless they are named here.
func show_card(heading: String, text: String, buttons: Array = []) -> void:
	title.text = heading
	words.text = text
	sketch.visible = false
	for button: Button in [use_button, back_button, list_button] + guess_buttons:
		button.visible = button in buttons
	_fit()


func set_view(tools: bool) -> void:
	tools_button.set_pressed_no_signal(tools)
	materials_button.set_pressed_no_signal(not tools)


func offer_guesses(numbers: Array[float]) -> void:
	for index in guess_buttons.size():
		guess_buttons[index].text = MaterialCount.number(numbers[index])
		guess_buttons[index].set_meta(&"number", numbers[index])


func show_sketch(count: MaterialCount) -> void:
	sketch.count = count
	sketch.visible = count.sketch != MaterialCount.Sketch.NONE
	_fit()


func _build_top() -> void:
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top.add_theme_constant_override("separation", UiKit.GAP)
	tools_button.pressed.connect(func() -> void: view_chosen.emit(true))
	materials_button.pressed.connect(func() -> void: view_chosen.emit(false))
	close_button.pressed.connect(close_pressed.emit)
	var space := Control.new()
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for node: Control in [tools_button, materials_button, space, close_button]:
		top.add_child(node)
	_edges.add_child(top)


func _build_card() -> void:
	card.add_theme_stylebox_override("panel", UiKit.box(Color(UiKit.DEEP, 0.95), UiKit.CHALK))
	card.size_flags_vertical = Control.SIZE_SHRINK_END
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	card.add_child(column)
	column.add_child(title)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_text.add_theme_constant_override("separation", 10)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.add_child(words)
	sketch.custom_minimum_size.y = 54
	_text.add_child(sketch)
	_text.minimum_size_changed.connect(_fit)
	_scroll.add_child(_text)
	column.add_child(_scroll)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UiKit.GAP)
	for index in 3:
		var button := UiKit.button("", UiKit.BLUE)
		button.pressed.connect(func() -> void: guessed.emit(button.get_meta(&"number")))
		guess_buttons.append(button)
	use_button.pressed.connect(use_pressed.emit)
	back_button.pressed.connect(put_back_pressed.emit)
	list_button.pressed.connect(list_pressed.emit)
	for button: Button in [back_button, list_button, use_button] + guess_buttons:
		button.custom_minimum_size.x = 90
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(button)
	column.add_child(row)
	_edges.add_child(card)


func _fit() -> void:
	if not visible or not is_inside_tree():
		return
	UiKit.keep_safe(_edges)
	var screen := get_viewport().get_visible_rect().size
	var beside := _is_wide()
	card.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN if beside else Control.SIZE_FILL
	var wide := BESIDE if beside else screen.x - 72.0
	words.custom_minimum_size.x = wide
	sketch.custom_minimum_size.x = wide
	# Leave the tools in view, and let long lists scroll.
	var room := screen.y - 270.0 if beside else screen.y * 0.5 - 130.0
	_scroll.custom_minimum_size = Vector2(
		wide, minf(_text.get_combined_minimum_size().y, maxf(room, 60.0))
	)
	for button: Button in [tools_button, materials_button, close_button]:
		button.custom_minimum_size.x = 100.0 if screen.x < NARROW else 140.0


## The part of the screen that the words leave free, whatever they say.
func free_space() -> Rect2:
	var screen := get_viewport().get_visible_rect().size
	if _is_wide():
		var left := BESIDE + 70.0
		return Rect2(left, 10, screen.x - left - 10.0, screen.y - 20.0)
	return Rect2(10, 90, screen.x - 20.0, screen.y * 0.66 - 90.0)


func _is_wide() -> bool:
	var screen := get_viewport().get_visible_rect().size
	return screen.x > screen.y * 1.1


func _on_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		tapped.emit(button.position)
