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
	# Text, because reading anything else from a damaged file reports errors.
	var found: Variant = JSON.parse_string(file.get_as_text())
	if not found is Dictionary:
		return save
	save.practiced = found.get("practiced") == true
	save.sound = found.get("sound") != false
	var stored: Variant = JSON.to_native(found.get("build"))
	if stored is Dictionary:
		save.build = stored
	return save


func write() -> void:
	# Write beside the old file first, so closing the game halfway never loses it.
	var fresh := _path + ".new"
	var file := FileAccess.open(fresh, FileAccess.WRITE)
	if not file:
		push_warning("Could not save: %s" % error_string(FileAccess.get_open_error()))
		return
	var kept := {"practiced": practiced, "sound": sound, "build": JSON.from_native(build)}
	file.store_string(JSON.stringify(kept))
	file.close()
	DirAccess.rename_absolute(fresh, _path)


## Forget the build, but keep the settings.
func start_over() -> void:
	build = {}
	practiced = false
	write()
