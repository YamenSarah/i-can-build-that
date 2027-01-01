class_name BenchText
extends RefCounted
## Every word the first job says.


static func message(job: BenchJob) -> String:
	match job.step:
		BenchJob.Step.LOOK:
			return "Before the office, a quick workbench. Drag to look around it."
		BenchJob.Step.BUILD:
			return _building(job)
		BenchJob.Step.LOAD:
			return "That's a workbench. See if it can hold 80 pounds of tools."
		BenchJob.Step.WEIGHT:
			return "It holds. Turn on Weight view to see how."
		BenchJob.Step.PULL:
			return _pulling(job)
		BenchJob.Step.REWIND:
			return _fallen(job)
	return "Good as new. Now build something you can walk into."


static func _building(job: BenchJob) -> String:
	if job.built.is_empty():
		return "Chalk lines show what isn't built yet. Tap the glowing legs to build them."
	if job.built.size() == 1:
		return "Real lumber. Now the other legs."
	if not BenchJob.TOP in job.built:
		return "Legs are up. Tap the top to set it on them."
	return "Last piece: the shelf."


static func _pulling(job: BenchJob) -> String:
	if job.pulled == BenchJob.SHELF:
		return "Nothing moved, because the shelf wasn't carrying anything. Try another piece."
	return (
		"The weight runs along the top and down the legs, half on each side. "
		+ "Now tap any piece to pull it out."
	)


static func _fallen(job: BenchJob) -> String:
	if job.pulled == BenchJob.TOP:
		return "With no top, nothing could pass the weight to the legs. Rewind to put it back."
	return (
		"With legs on one side only, half the weight had no way down. "
		+ "Breaking things is free here. Rewind to put it back."
	)
