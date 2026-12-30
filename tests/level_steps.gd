class_name LevelSteps
## Plays the level up to a later part through its rules, for tests that start there.


static func frame_plan(level: WindowWallLevel) -> void:
	for id in level.front.plan.plan_studs:
		level.place(WallSite.Tool.STUD, id)


static func reach_fix(level: WindowWallLevel) -> void:
	frame_plan(level)
	level.set_roof()
	level.rewind()


static func reach_explore(level: WindowWallLevel) -> void:
	reach_fix(level)
	level.place(WallSite.Tool.BIG_BEAM, &"beam")
	level.place(WallSite.Tool.STUD, &"jack_left")
	level.place(WallSite.Tool.STUD, &"jack_right")
	level.set_roof()


## Finish the front wall, leaving some spare pieces out of it.
static func reach_side(
	level: WindowWallLevel, left_out: Array[StringName] = [&"cripple_2"]
) -> void:
	reach_explore(level)
	level.pull(&"beam")
	level.rewind()
	for id in left_out:
		level.pull(id)
	level.move_on()
	nail_everything(level)
	level.nail_or_test()
	level.move_on()


## Put two good nails in every stud, with a steady hammer.
static func nail_everything(level: WindowWallLevel) -> void:
	level.nail_or_test()
	level.nail_or_test()
	nail_studs(level, level.nails.joints.size())


## Nail this many studs by hand, moving along after each.
static func nail_studs(level: WindowWallLevel, count: int) -> void:
	var clock := 0.0
	for index in count:
		for z: float in [-0.7, 0.7]:
			for blow in 4:
				clock += NailJob.BEAT
				level.tap_nail(level.nails.centers[index], z, clock)
		level.move_on()


static func reach_crew(
	level: WindowWallLevel, left_out: Array[StringName] = [&"cripple_2"]
) -> void:
	reach_side(level, left_out)
	level.pull(&"beam")
	level.move_on()


static func reach_inspector(level: WindowWallLevel) -> void:
	reach_crew(level)
	level.pull(&"beam")
	level.place(WallSite.Tool.HUGE_BEAM, &"beam")
	level.set_roof()
	level.move_on()
