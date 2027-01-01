class_name Stage
extends Node3D
## One playable stage. Extend this in src/stages/<id>/stage.gd and override what you need.
## See docs/stages.md.

signal finished(facts: Dictionary)

## Set before begin() runs.
var state: BuildState
var camera: OrbitCamera
var hud: Hud
var sounds: SiteSounds
## What earlier stages built, one child each, named after its stage. Hide it, or a child, when
## it is in the way. It comes back for the next stage.
var earlier: Node3D

var _is_over := false


## Build the scene and say the first words. Everything above is ready by now.
func begin() -> void:
	pass


## The player tapped the site, not a button. Use Picker to find out what is there.
func tap(_at: Vector2) -> void:
	pass


## A finger just landed. Only sent while camera.held_still is on, for quick, timed taps.
func press(_at: Vector2) -> void:
	pass


## Say yes to take over this drag or hold. Otherwise it turns the camera.
func wants_stroke(_at: Vector2) -> bool:
	return false


func stroke_started(_at: Vector2) -> void:
	pass


func stroke_moved(_at: Vector2) -> void:
	pass


## Always comes after stroke_started, even if a second finger lands or the player leaves.
func stroke_ended(_at: Vector2) -> void:
	pass


func choose_tool(_id: StringName) -> void:
	pass


## The orange button, set with hud.set_main().
func test() -> void:
	pass


func next() -> void:
	pass


func rewind() -> void:
	pass


func show_flow(_on: bool) -> void:
	pass


## The extra button in the notebook, set with hud.set_shortcut().
func shortcut() -> void:
	pass


## End the stage and hand over what it left behind.
func finish(facts: Dictionary = {}) -> void:
	if not _is_over:
		_is_over = true
		finished.emit(facts)
