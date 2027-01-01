class_name OfficeBase
extends Node3D
## Everything under the walls of a finished office: gravel, skids and floor. The top of the
## floor is zero, and the front wall stands on the line where Z is zero.

const BASE := preload("res://src/stages/base/built.gd")
const FLOOR := preload("res://src/stages/floor/built.gd")


func _init(width: float, depth: float) -> void:
	var plan := FloorPlan.new(width, depth)
	BASE.draw(plan, self)
	FLOOR.draw(plan, self)
