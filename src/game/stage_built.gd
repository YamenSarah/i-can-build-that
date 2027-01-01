class_name StageBuilt
extends Node3D
## The finished work of one stage, for later stages to stand on. Extend this in
## src/stages/<id>/built.gd. It needs no arguments to make.


## Draw the work the way the player left it. Runs once, after this is in the scene.
func show_state(_state: BuildState) -> void:
	pass
