class_name BuildState
extends RefCounted
## What one stage hands to the next: which are finished, what the player's work left behind,
## and what they have learned. Plain data, so it can be saved.

## Facts by stage. Keep them to text, numbers, true or false, lists and dictionaries of those.
var facts: Dictionary[StringName, Dictionary] = {}
## What the notebook holds so far, as [title, text] pairs.
var notes: Array = []


## Note that a stage is finished. Doing it again replaces what it left behind.
func record(stage: StringName, left_behind: Dictionary, learned: Array = []) -> void:
	facts[stage] = left_behind.duplicate(true)
	for note: Array in learned:
		var at := notes.find_custom(func(old: Array) -> bool: return old[0] == note[0])
		if at < 0:
			notes.append(note.duplicate())
		else:
			notes[at] = note.duplicate()


func is_done(stage: StringName) -> bool:
	return facts.has(stage)


## Something a stage left behind. The default has to stand for sound work, because a stage can
## also be opened by itself.
func fact(stage: StringName, name: String, default: Variant) -> Variant:
	return facts.get(stage, {}).get(name, default)


## The first stage that can be played and is not finished, or null.
func next_stage() -> StageInfo:
	for info in StageList.all():
		if info.is_ready() and not is_done(info.id):
			return info
	return null


func to_dict() -> Dictionary:
	var saved := {}
	for stage in facts:
		saved[String(stage)] = facts[stage].duplicate(true)
	return {"facts": saved, "notes": notes.duplicate(true)}


## Read a saved state. Anything damaged or unknown is left out.
static func from_dict(data: Dictionary) -> BuildState:
	var state := BuildState.new()
	var saved: Variant = data.get("facts")
	if saved is Dictionary:
		for stage: Variant in saved:
			if StageList.STAGES.has(StringName(str(stage))) and saved[stage] is Dictionary:
				state.facts[StringName(str(stage))] = saved[stage].duplicate(true)
	var written: Variant = data.get("notes")
	if written is Array:
		for note: Variant in written:
			if note is Array and note.size() == 2 and note[0] is String and note[1] is String:
				state.notes.append(note.duplicate())
	return state
