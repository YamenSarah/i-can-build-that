extends SceneTree
## Saves one picture of a scene. Called by scripts/screenshot.sh.

const SETTLE_FRAMES := 5


func _initialize() -> void:
	_capture()


func _capture() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or DisplayServer.get_name() == "headless":
		printerr("Needs a scene and an output path, and cannot run with --headless.")
		quit(2)
		return
	var packed := load(args[0]) as PackedScene
	if packed == null:
		printerr("Cannot load %s" % args[0])
		quit(1)
		return
	root.add_child(packed.instantiate())
	for _frame in SETTLE_FRAMES:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.is_empty():
		printerr("No picture was drawn.")
		quit(1)
		return
	var error := image.save_png(args[1])
	if error != OK:
		printerr("Cannot save %s: %s" % [args[1], error_string(error)])
		quit(1)
		return
	print("Saved %s" % args[1])
	quit(0)
