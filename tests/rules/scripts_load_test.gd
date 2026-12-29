extends GdUnitTestSuite
## Loads every script, because Godot's import can pass although one does not parse.

const FOLDERS: Array[String] = ["res://src", "res://tests", "res://tools"]


func test_every_script_loads() -> void:
	var paths: Array[String] = []
	for folder in FOLDERS:
		paths.append_array(_scripts_in(folder))
	assert_int(paths.size()).is_greater(20)
	for path in paths:
		var script := load(path) as GDScript
		var parses := script != null and script.can_instantiate()
		assert_bool(parses).override_failure_message("%s does not load" % path).is_true()


func _scripts_in(folder: String) -> Array[String]:
	var found: Array[String] = []
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			found.append(folder.path_join(file))
	for child in DirAccess.get_directories_at(folder):
		found.append_array(_scripts_in(folder.path_join(child)))
	return found
