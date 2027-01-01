class_name StageList
extends RefCounted
## The backyard office, from bare ground to furniture. A stage joins the game as soon as
## src/stages/<id>/stage.gd exists, so nobody has to edit this list to add one.

const STAGES: Dictionary[StringName, Array] = {
	&"base":
	[
		"Base",
		"Level a gravel pad and set the skids.",
		"Everything above copies the base, so level matters most here."
	],
	&"floor":
	[
		"Floor",
		"Set the joists, insulate, then glue and screw the floor down.",
		"Joists are small bridges, and glue stops squeaks."
	],
	&"walls":
	[
		"Walls",
		"Frame the walls, and find out what holds up the roof over a window.",
		"A header carries weight around an opening. A wider opening needs a bigger one."
	],
	&"bracing":
	["Bracing", "Nail panels over the studs.", "Studs alone fold sideways. Panels stop them."],
	&"roof":
	[
		"Roof",
		"Cut one rafter, then use it as the pattern for the rest.",
		"A roof needs holding down as well as up."
	],
	&"weather":
	[
		"Weatherproofing",
		"Flash the openings, set the door and windows, and shingle the roof.",
		"Every upper layer laps over the one below."
	],
	&"power":
	[
		"Power",
		"Drill the studs, pull the cable and switch on the lights.",
		"Power needs a full loop, and a safe path before it is hidden."
	],
	&"close_up":
	[
		"Close up",
		"Fit the insulation, seal the gaps and hang the wall panels.",
		"Squashed or gappy insulation leaks heat."
	],
	&"finish":
	[
		"Finish",
		"Paint, lay the floor, add the trim, then furnish.",
		"Trim hides the gaps every building has."
	],
}


static func all() -> Array[StageInfo]:
	var found: Array[StageInfo] = []
	for id in STAGES:
		found.append(_info(id))
	return found


static func find(id: StringName) -> StageInfo:
	return _info(id) if STAGES.has(id) else null


## The next stage that can be played after this one, or null. With no id, the first one.
static func next_ready(after: StringName = &"") -> StageInfo:
	var from := STAGES.keys().find(after) + 1
	for info in all().slice(from):
		if info.is_ready():
			return info
	return null


static func _info(id: StringName) -> StageInfo:
	var words: Array[String] = []
	words.assign(STAGES[id])
	return StageInfo.make(STAGES.keys().find(id) + 1, id, words)
