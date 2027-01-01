class_name SaveFile
extends RefCounted
## What the game remembers between visits. A missing or damaged file means a fresh start.

const PATH := "user://save.dat"

## Whether the first job has been played or skipped.
var practiced := false
var sound := true
## The build so far, in the form BuildState writes it.
var build := {}

var _path: String


static func read(path := PATH) -> SaveFile:
	var save := SaveFile.new()
	save._path = path
	if not FileAccess.file_exists(path):
		return save
	var file := FileAccess.open(path, FileAccess.READ)
	if not file:
		return save
	var json := JSON.new()
	if json.parse(file.get_as_text()) != OK or not json.data is Dictionary:
		return save
	var found: Dictionary = json.data
	save.practiced = found.get("practiced") == true
	save.sound = found.get("sound") != false
	if found.get("build") is Dictionary:
		var stored: Variant = JSON.to_native(found.build)
		if stored is Dictionary:
			save.build = stored
	return save


## Write beside the old file first, and only replace it with a whole one.
func write() -> void:
	var fresh := _path + ".new"
	var file := FileAccess.open(fresh, FileAccess.WRITE)
	if not file:
		push_warning("Could not save: %s" % error_string(FileAccess.get_open_error()))
		return
	var kept := {"practiced": practiced, "sound": sound, "build": JSON.from_native(build)}
	var stored := file.store_string(JSON.stringify(kept))
	file.flush()
	stored = stored and file.get_error() == OK
	file.close()
	if not stored:
		push_warning("Could not save, so the last save was kept.")
		DirAccess.remove_absolute(fresh)
		return
	var error := DirAccess.rename_absolute(fresh, _path)
	if error != OK:
		push_warning("Could not save: %s" % error_string(error))


## Forget the build, but keep the settings.
func start_over() -> void:
	build = {}
	practiced = false
	write()
