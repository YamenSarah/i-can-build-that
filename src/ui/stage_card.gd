class_name StageCard
extends PanelContainer
## Shown when a stage is finished: what it taught, and where to go from here.

signal again_pressed
signal next_pressed
signal menu_pressed

var next_button: Button
var again_button: Button
var menu_button: Button

var _title := UiKit.label("", 30, UiKit.CHALK, true)
var _learned := UiKit.label("", 21)
var _coming := UiKit.label("", 17, Color(UiKit.CHALK, 0.8))


func _init() -> void:
	visible = false
	add_theme_stylebox_override("panel", UiKit.box(UiKit.DEEP, UiKit.CHALK))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	add_child(column)
	for label: Label in [_title, _learned, _coming]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(label)
	menu_button = UiKit.button("Menu", UiKit.DEEP)
	menu_button.pressed.connect(menu_pressed.emit)
	again_button = UiKit.button("Play again", UiKit.DEEP)
	again_button.pressed.connect(again_pressed.emit)
	next_button = UiKit.button("Next stage", UiKit.ORANGE)
	next_button.pressed.connect(next_pressed.emit)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UiKit.GAP)
	for button: Button in [menu_button, again_button, next_button]:
		button.custom_minimum_size.x = 96
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(button)
	column.add_child(row)


func set_width(width: float) -> void:
	for label: Label in [_title, _learned, _coming]:
		label.custom_minimum_size.x = width


func show_stage(info: StageInfo, following: StageInfo) -> void:
	_title.text = "%s: done" % info.title
	_learned.text = info.learned
	_coming.visible = following != null
	next_button.visible = following != null
	if following:
		_coming.text = "Next, stage %d. %s" % [following.number, following.line]
	visible = true
