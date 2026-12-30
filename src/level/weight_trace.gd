class_name WeightTrace
extends RefCounted
## The inspector's question. The player answers "what is this piece doing?" by tapping
## each piece the weight passes through, from the top down to the ground.

enum Answer { RIGHT, CARRIES_NOTHING, NOT_NEXT, MISSES_THE_PIECE, FINISHED }

var asked: StringName
var path: Array[StringName] = []

var _report: LoadReport


func _init(report: LoadReport, about: StringName) -> void:
	_report = report
	asked = about


func is_finished() -> bool:
	return not path.is_empty() and _report.handoffs.get(path[-1], []).is_empty()


func tap(id: StringName) -> Answer:
	if is_finished():
		return Answer.FINISHED
	if _report.carried_by(id) < 1.0:
		return Answer.CARRIES_NOTHING
	var next: Array = _report.landed_on if path.is_empty() else _report.handoffs[path[-1]]
	if not id in next:
		return Answer.NOT_NEXT
	if not asked in path and not _reaches(id):
		return Answer.MISSES_THE_PIECE
	path.append(id)
	return Answer.FINISHED if is_finished() else Answer.RIGHT


## Whether weight on this piece ever gets to the one being asked about.
func _reaches(id: StringName) -> bool:
	if id == asked:
		return true
	for below: StringName in _report.handoffs.get(id, []):
		if _reaches(below):
			return true
	return false
