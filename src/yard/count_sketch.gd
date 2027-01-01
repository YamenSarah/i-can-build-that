class_name CountSketch
extends Control
## A chalk drawing of a count. Pieces light up one by one as the sum is worked out.

var count: MaterialCount:
	set(value):
		count = value
		lit = 0.0
		queue_redraw()
## How many of the pieces are lit so far.
var lit := 0.0:
	set(value):
		lit = value
		queue_redraw()


func _draw() -> void:
	if not count or count.marks == 0:
		return
	if count.sketch == MaterialCount.Sketch.ROW:
		_draw_row()
	else:
		_draw_area()


func _draw_row() -> void:
	var chalk := Color(UiKit.CHALK, 0.7)
	draw_rect(Rect2(0, 0, size.x, 5), chalk, false, 1.5)
	draw_rect(Rect2(0, size.y - 5, size.x, 5), chalk, false, 1.5)
	var wide := clampf(size.x / count.marks * 0.3, 2.0, 9.0)
	for index in count.marks:
		var x := (size.x - wide) * index / maxf(1.0, count.marks - 1)
		_piece(Rect2(x, 6, wide, size.y - 12), index)


func _draw_area() -> void:
	var gap := 4.0
	var columns := mini(count.marks, 8)
	var rows := ceili(float(count.marks) / columns)
	var each := Vector2(
		minf((size.x + gap) / columns - gap, size.y * 1.4), (size.y + gap) / rows - gap
	)
	for index in count.marks:
		var at := Vector2(index % columns * (each.x + gap), index / columns * (each.y + gap))
		var used := count.last_used if index == count.marks - 1 else 1.0
		_piece(Rect2(at, each), index, used)


func _piece(box: Rect2, index: int, used := 1.0) -> void:
	if index < lit:
		var filled := box
		filled.size.x *= used
		draw_rect(filled, Color("dcbb88"))
	draw_rect(box, Color(UiKit.CHALK, 0.85), false, 1.5)
