class_name MaterialCount
extends RefCounted
## How many of one material the office needs, and how to work it out from its sizes.

var id: StringName
var name: String
## What one of them is called, and more than one.
var unit: String
var units: String
## The sum, one line at a time. The last line gives the answer.
var steps: Array[String] = []
var total := 0.0
## The little drawing beside the sum: pieces in a row, or an area being covered.
var sketch := Sketch.NONE
## How many pieces it shows, and how much of the last one is needed, from 0 to 1.
var marks := 0
var last_used := 1.0

enum Sketch { NONE, ROW, AREA }


static func make(key: StringName, title: String, one: String, many: String) -> MaterialCount:
	var count := MaterialCount.new()
	count.id = key
	count.name = title
	count.unit = one
	count.units = many
	return count


## Pieces at a regular spacing, with one more to close the end.
func along(length: float, spacing: float) -> MaterialCount:
	var spaces := ceilf(length / spacing - 0.001)
	steps.append("%s long, one every %s inches" % [Blueprint.feet(length), number(spacing)])
	steps.append(
		"%s ÷ %s = %s spaces" % [number(length), number(spacing), _rounded(length / spacing)]
	)
	total = spaces + 1
	steps.append("Plus 1 for the far end = %s" % amount())
	marks = int(total)
	sketch = Sketch.ROW
	return self


## Enough to cover an area in square feet. Extra is for waste, such as 0.15.
func cover(what: String, area: float, each: float, extra := 0.0) -> MaterialCount:
	steps.append("%s: %s square feet" % [what, number(area)])
	var needed := area
	if extra > 0.0:
		needed = area * (1.0 + extra)
		steps.append("Plus %d%% for waste = %s" % [roundi(extra * 100), number(needed)])
	steps.append(
		(
			"One %s covers %s, so %s ÷ %s = %s"
			% [unit, number(each), number(needed), number(each), number(needed / each)]
		)
	)
	total = ceilf(needed / each - 0.001)
	steps.append("Round up = %s" % amount())
	marks = int(total)
	last_used = needed / each - (total - 1.0)
	sketch = Sketch.AREA
	return self


func times(by: int, why: String) -> MaterialCount:
	steps.append("%s × %d %s = %s" % [number(total), by, why, number(total * by)])
	total *= by
	steps[-1] = steps[-1].trim_suffix(number(total)) + amount()
	return self


func amount() -> String:
	return "%s %s" % [number(total), unit if is_equal_approx(total, 1.0) else units]


## Three answers to guess from, in order, with the right one among them.
func guesses() -> Array[float]:
	var step := maxf(1.0, roundf(total * 0.35))
	# Any steady choice will do, as long as the right one is not always in the same place.
	var place := String(id).length() % 3
	if total - step * place <= 0.0:
		place = 0
	var found: Array[float] = []
	for index in 3:
		found.append(total + step * (index - place))
	return found


static func number(value: float) -> String:
	var text := "%.2f" % value
	return text.rstrip("0").trim_suffix(".") if "." in text else text


static func _rounded(value: float) -> String:
	var whole := ceilf(value - 0.001)
	if is_equal_approx(whole, value):
		return number(whole)
	return "%s, rounded up to %s" % [number(value), number(whole)]
