extends SceneTree
## Plays the level and saves pictures of each step. Usage:
##   godot --path . --fixed-fps 60 -s res://tools/shots.gd -- <folder>

var game: Node
var folder: String


func _initialize() -> void:
	folder = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(folder)
	_play.call_deferred()


func _shot(title: String, seconds := 2.0) -> void:
	# Skip drawing while waiting, which is slow without a GPU. This needs --fixed-fps,
	# and has to go if the game ever uses GPU particles.
	RenderingServer.render_loop_enabled = false
	await create_timer(seconds).timeout
	RenderingServer.render_loop_enabled = true
	for frame in 5:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder.path_join(title + ".png"))


func _play() -> void:
	game = load("res://scenes/window_wall.tscn").instantiate()
	root.add_child(game)
	await _shot("01_start")
	var level: Object = game.level
	for id: StringName in [&"stud_16", &"king_left", &"king_right", &"stud_80"]:
		level.place(1, id)
	level.set_roof()
	await _shot("02_fails", 3.0)
	game.hud.weight_button.button_pressed = true
	await _shot("03_fails_weight", 0.5)
	game.hud.weight_button.button_pressed = false
	level.rewind()
	await _shot("04_fix", 1.5)
	level.place(3, &"beam")
	level.set_roof()
	await _shot("05_beam_falls", 3.0)
	level.rewind()
	level.place(1, &"jack_left")
	level.place(1, &"jack_right")
	level.set_roof()
	await _shot("06_holds", 3.0)
	game.hud.weight_button.button_pressed = true
	await _shot("07_holds_weight", 0.5)
	game.hud.notebook_button.button_pressed = true
	await _shot("08_notebook", 0.3)
	game.hud.notebook_button.button_pressed = false
	level.pull(&"stud_16")
	await _shot("09_spare", 1.0)
	game.hud.weight_button.button_pressed = false
	level.pull(&"sill")
	await _shot("10_sill", 1.5)
	quit()
