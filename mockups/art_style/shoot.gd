extends SceneTree
## Renders the art style mock-ups.
##   godot --path . --fixed-fps 60 -s res://mockups/art_style/shoot.gd -- <folder> <scale> [style ...] [view ...]
## Styles: model, real, toon. Views: hero, close, weight.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var words := Array(OS.get_cmdline_user_args())
	var folder: String = words.pop_front()
	var scale := float(words.pop_front())
	DirAccess.make_dir_recursive_absolute(folder)
	var sizes := {"hero": Vector2(1440, 1560), "close": Vector2(712, 640), "weight": Vector2(712, 640)}
	for style: String in ["model", "real", "toon"].filter(func(s: String) -> bool: return s in words):
		var port := SubViewport.new()
		port.own_world_3d = true
		port.render_target_update_mode = SubViewport.UPDATE_DISABLED
		port.msaa_3d = Viewport.MSAA_4X
		root.add_child(port)
		var scene: Node3D = load("res://mockups/art_style/style_scene.gd").new()
		scene.style = style
		port.add_child(scene)
		# Nothing needs drawing while the roof settles. Needs --fixed-fps, and has to go if
		# the game ever uses GPU particles.
		RenderingServer.render_loop_enabled = false
		await create_timer(2.5).timeout
		RenderingServer.render_loop_enabled = true
		scene.dress()
		for view: String in ["hero", "close", "weight"]:
			if view in words:
				port.size = Vector2i(sizes[view] * scale)
				scene.look(view)
				await process_frame
				port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
				for frame in 4:
					await RenderingServer.frame_post_draw
				port.get_texture().get_image().save_png("%s/%s_%s.png" % [folder, style, view])
				port.render_target_update_mode = SubViewport.UPDATE_DISABLED
		port.queue_free()
		await process_frame
	quit()
