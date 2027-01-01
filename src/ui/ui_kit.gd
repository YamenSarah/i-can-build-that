class_name UiKit
extends RefCounted
## The look of every panel, button and line of text on screen.

const DEEP := Color("0c2a50")
const CHALK := Color("e4f1ff")
const BLUE := Color("2c66ac")
## Kept for weight and the main button.
const ORANGE := Color("f59a2e")
const GAP := 10


static func box(color: Color, border := Color.TRANSPARENT) -> StyleBoxFlat:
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


## A finger sized button. A toggle fills with chalk while it is on.
static func button(text: String, color: Color, toggle := false) -> Button:
	var made := Button.new()
	made.text = text
	made.toggle_mode = toggle
	made.focus_mode = Control.FOCUS_NONE
	made.custom_minimum_size = Vector2(140, 68)
	made.add_theme_font_size_override("font_size", 19)
	var ink := DEEP if color == ORANGE else CHALK
	var edge := ORANGE if color == ORANGE else Color(CHALK, 0.7)
	for state: String in ["font_color", "font_hover_color", "font_focus_color"]:
		made.add_theme_color_override(state, ink)
	# A chosen tool is filled in with chalk.
	var chosen := DEEP if toggle else ink
	made.add_theme_color_override("font_pressed_color", chosen)
	made.add_theme_color_override("font_hover_pressed_color", chosen)
	made.add_theme_color_override("font_disabled_color", Color(ink, 0.5))
	made.add_theme_stylebox_override("normal", box(color, edge))
	made.add_theme_stylebox_override("hover", box(color.lightened(0.12), edge))
	var down := CHALK if toggle else color.darkened(0.15)
	made.add_theme_stylebox_override("pressed", box(down, edge))
	made.add_theme_stylebox_override(
		"disabled", box(Color(color.darkened(0.15), 0.85), Color(edge, 0.25))
	)
	return made


static func label(text: String, size: int, color := CHALK, lettered := false) -> Label:
	var made := Label.new()
	made.text = text
	made.add_theme_font_size_override("font_size", size)
	made.add_theme_color_override("font_color", color)
	if lettered:
		made.add_theme_font_override("font", Blueprint.LETTERING)
	return made


## Room to leave around the edges, clear of the notch and the home bar on phones.
static func safe_margins(viewport: Viewport, least := Vector2(16, 14)) -> Dictionary:
	var margins := {"left": least.x, "top": least.y, "right": least.x, "bottom": least.y}
	if OS.has_feature("mobile"):
		var safe := Rect2(DisplayServer.get_display_safe_area())
		var screen := Vector2(DisplayServer.window_get_size())
		var scale := viewport.get_visible_rect().size / screen
		margins.left = maxf(margins.left, safe.position.x * scale.x)
		margins.top = maxf(margins.top, safe.position.y * scale.y)
		margins.right = maxf(margins.right, (screen.x - safe.end.x) * scale.x)
		margins.bottom = maxf(margins.bottom, (screen.y - safe.end.y) * scale.y)
	return margins


## Keep a full-screen container inside those margins.
static func keep_safe(edges: MarginContainer) -> void:
	var margins := safe_margins(edges.get_viewport())
	for side: String in margins:
		edges.add_theme_constant_override("margin_" + side, int(margins[side]))
