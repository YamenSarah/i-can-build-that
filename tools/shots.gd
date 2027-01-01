extends SceneTree
## Plays the level and saves pictures of each step. Usage:
##   godot --path . --fixed-fps 60 -s res://tools/shots.gd -- <folder>

var build: BuildGame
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
	build = load("res://scenes/build.tscn").instantiate()
	root.add_child(build)
	build.play(&"walls")
	game = build.stage
	await _shot("01_start")
	var level: Object = game.level
	for id: StringName in [&"stud_left", &"king_left", &"king_right", &"stud_right"]:
		level.place(1, id)
	level.set_roof()
	await _shot("02_fails", 3.0)
	game.hud.flow_button.button_pressed = true
	await _shot("03_fails_weight", 0.5)
	game.hud.flow_button.button_pressed = false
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
	game.hud.flow_button.button_pressed = true
	await _shot("07_holds_weight", 0.5)
	game.hud.notebook_button.button_pressed = true
	await _shot("08_notebook", 0.3)
	game.hud.notebook_button.button_pressed = false
	level.pull(&"stud_left")
	await _shot("09_spare", 1.0)
	game.hud.flow_button.button_pressed = false
	level.pull(&"sill")
	await _shot("10_sill", 1.5)
	level.rewind()
	level.pull(&"beam")
	level.rewind()
	level.move_on()
	level.nail_or_test()
	await _shot("10b_no_nails", 3.5)
	level.nail_or_test()
	await _shot("10c_lying_down", 2.0)
	var clock := 0.0
	for index: int in level.nails.joints.size():
		for z: float in [-0.7, 0.7]:
			for blow in 4:
				clock += 0.55
				level.tap_nail(level.nails.centers[index], z, clock)
		if index == 2:
			await _shot("10d_nailing", 0.6)
		level.move_on()
	level.nail_or_test()
	await _shot("10e_nailed", 6.0)
	level.move_on()
	await _shot("11_side", 2.5)
	level.pull(&"beam")
	game.hud.flow_button.button_pressed = true
	await _shot("12_side_weight", 1.0)
	game.hud.flow_button.button_pressed = false
	level.move_on()
	await _shot("13_crew", 2.5)
	level.set_roof()
	await _shot("14_crew_fails", 3.0)
	level.rewind()
	level.pull(&"beam")
	level.place(4, &"beam")
	level.set_roof()
	await _shot("15_left_out_stud", 3.0)
	level.rewind()
	level.place(1, &"stud_left")
	level.set_roof()
	await _shot("16_crew_holds", 3.0)
	level.move_on()
	await _shot("17_inspector", 2.5)
	level.trace_through(&"top_plate")
	level.trace_through(&"beam")
	level.trace_through(&"king_left")
	await _shot("18_tracing", 0.5)
	level.trace_through(&"jack_left")
	level.trace_through(&"bottom_plate")
	level.move_on()
	level.trace_through(&"sill")
	level.trace_through(level.trace.asked)
	level.trace_through(&"bottom_plate")
	level.move_on()
	await _shot("19_passed", 0.5)
	game.next()
	await _shot("20_card", 0.5)
	quit()
