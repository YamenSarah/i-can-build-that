class_name StageInfo
extends RefCounted
## One line of the stage list. It knows where the stage's scripts live, and if they exist yet.

var number: int
var id: StringName
var title: String
## One sentence on what the player does.
var line: String
## What the player should understand afterwards.
var learned: String


static func make(at: int, key: StringName, words: Array[String]) -> StageInfo:
	var info := StageInfo.new()
	info.number = at
	info.id = key
	info.title = words[0]
	info.line = words[1]
	info.learned = words[2]
	return info


## True once the stage can be played.
func is_ready() -> bool:
	return ResourceLoader.exists(_script("stage"))


func new_stage() -> Stage:
	return (load(_script("stage")) as GDScript).new()


## The finished work of this stage, or null if nobody has drawn it yet.
func new_built() -> StageBuilt:
	if not ResourceLoader.exists(_script("built")):
		return null
	return (load(_script("built")) as GDScript).new()


func _script(part: String) -> String:
	return "res://src/stages/%s/%s.gd" % [id, part]
