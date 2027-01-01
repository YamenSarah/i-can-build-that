extends SceneTree
## Renders round two. Needs --fixed-fps 60 and --rendering-method gl_compatibility.
##   ... -s res://mockups/art_style2/shoot.gd -- <folder> <scale> [day night blueprint ink] [hero close weight]

const FINISH := {
	"day": ["film", {"gain": Vector3(1.05, 1.0, 0.93), "contrast": 1.16, "saturation": 1.0}],
	"night": ["film", {"gain": Vector3(1.03, 1.0, 1.0), "contrast": 1.10, "saturation": 1.08, "vignette": 0.45}],
	"blueprint": ["paperblue", {}],
	"ink": ["watercolor", {}],
}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var words := Array(OS.get_cmdline_user_args())
	var folder: String = words.pop_front()
	var scale := float(words.pop_front())
	DirAccess.make_dir_recursive_absolute(folder)
	var sizes := {"hero": Vector2(1440, 1560), "close": Vector2(712, 640), "weight": Vector2(712, 640)}
	for style: String in FINISH.keys().filter(func(s: String) -> bool: return s in words):
		var port := SubViewport.new()
		port.own_world_3d = true
		port.render_target_update_mode = SubViewport.UPDATE_DISABLED
		port.msaa_3d = Viewport.MSAA_4X
		root.add_child(port)
		var scene: Node3D = load("res://mockups/art_style2/scene.gd").new()
		scene.style = style
		port.add_child(scene)
		# Nothing needs drawing while the roof settles. Needs --fixed-fps, and has to go if
		# the game ever uses GPU particles.
		RenderingServer.render_loop_enabled = false
		await create_timer(2.5).timeout
		RenderingServer.render_loop_enabled = true
		scene.dress()
		# The finished picture goes through one more pass, like a game's screen effects.
		var print_port := SubViewport.new()
		print_port.render_target_update_mode = SubViewport.UPDATE_DISABLED
		root.add_child(print_port)
		var paper := TextureRect.new()
		paper.texture = port.get_texture()
		paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		paper.material = ShaderMaterial.new()
		paper.material.shader = load("res://mockups/art_style2/%s.gdshader" % FINISH[style][0])
		for key: String in FINISH[style][1]:
			paper.material.set_shader_parameter(key, FINISH[style][1][key])
		print_port.add_child(paper)
		for view: String in ["hero", "close", "weight"]:
			if not view in words:
				continue
			port.size = Vector2i(sizes[view] * scale)
			print_port.size = port.size
			paper.size = port.size
			if style == "ink":
				paper.material.set_shader_parameter("zoom", sizes[view].x / 1440.0)
				paper.material.set_shader_parameter("steady", 1.0 if view == "weight" else 0.0)
			scene.look(view)
			await process_frame
			port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			print_port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			for frame in 4:
				await RenderingServer.frame_post_draw
			print_port.get_texture().get_image().save_png("%s/%s_%s.png" % [folder, style, view])
			port.render_target_update_mode = SubViewport.UPDATE_DISABLED
			print_port.render_target_update_mode = SubViewport.UPDATE_DISABLED
		port.queue_free()
		print_port.queue_free()
		await process_frame
	quit()
