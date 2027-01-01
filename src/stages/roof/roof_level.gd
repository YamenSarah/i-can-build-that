class_name RoofLevel
extends RefCounted
## The story of the roof stage: cut one rafter, copy it, lose the roof in a storm, and tie it
## down with clips. No graphics.

signal changed
signal happened(what: Happening)

enum Phase { NOTCH, RAFTERS, SHEETS, CLIP, CLIPPED, EXPLORE, ASK, DONE }
enum Happening {
	MARKED,
	CUT,
	TRIED,
	NEW_BOARD,
	MOVED_ON,
	SHEETED,
	NAILED,
	STORM,
	PULLED,
	UNDONE,
	GOAL,
	TRACED,
	WRONG
}

## What holds the roof down, from the top.
const CHAIN: Array[StringName] = [&"rafter", &"clip", &"plate", &"stud", &"floor"]

var phase := Phase.NOTCH
var job := RafterJob.new()
var is_marked := false
## Whether the rafter, or all of them, has been set on the walls with weight on it.
var is_tried := false
var clips: RoofClips
## Which of the first clip's holes have nails. The upper five go into the rafter.
var holes: Array[int] = []
var is_tested := false
var lifted := false
var goal_pulled := false
var traced := 0
var last_wrong: StringName

var _pulled: Array[int] = []


func _init() -> void:
	clips = RoofClips.new(PackedFloat32Array(WallPlan.front().rafter_spots))


func move_notch(offset: float, depth: float) -> void:
	if phase != Phase.NOTCH or job.is_cut:
		return
	job.move_notch(offset, depth)
	is_marked = true
	_after(Happening.MARKED)


## The orange button, whatever it says right now.
func act() -> void:
	match phase:
		Phase.NOTCH:
			if not job.is_cut:
				if is_marked and job.cut():
					_after(Happening.CUT)
			elif not is_tried:
				is_tried = true
				_after(Happening.TRIED)
			elif not job.holds():
				_take_new_board()
		Phase.RAFTERS:
			if job.holds():
				phase = Phase.SHEETS
				_after(Happening.SHEETED)
			else:
				_take_new_board()
		Phase.SHEETS, Phase.CLIPPED, Phase.EXPLORE:
			_storm()


func can_call_storm() -> bool:
	return phase in [Phase.SHEETS, Phase.CLIPPED, Phase.EXPLORE] and not is_tested


func _take_new_board() -> void:
	job.take_new_board()
	is_marked = false
	is_tried = false
	phase = Phase.NOTCH
	_after(Happening.NEW_BOARD)


func _storm() -> void:
	if is_tested:
		return
	is_tested = true
	lifted = clips.roof_lifts()
	happened.emit(Happening.STORM)
	if phase == Phase.CLIPPED and not lifted:
		phase = Phase.EXPLORE
	elif phase == Phase.EXPLORE and not _pulled.is_empty() and not goal_pulled:
		goal_pulled = true
		happened.emit(Happening.GOAL)
	changed.emit()


func tap_hole(index: int) -> void:
	if phase != Phase.CLIP or index < 0 or index >= RoofClips.HOLES * 2 or index in holes:
		return
	holes.append(index)
	_count_nails()
	_after(Happening.NAILED)


func pull_clip(joint: int) -> void:
	if phase != Phase.EXPLORE or joint < 0 or not clips.clipped[joint] or (is_tested and lifted):
		return
	clips.clipped[joint] = false
	_pulled.append(joint)
	is_tested = false
	_after(Happening.PULLED)


func can_rewind() -> bool:
	match phase:
		Phase.CLIP:
			return not holes.is_empty()
		Phase.EXPLORE:
			return not _pulled.is_empty()
	return false


func rewind() -> void:
	if not can_rewind():
		return
	if phase == Phase.CLIP:
		holes.pop_back()
		_count_nails()
	else:
		clips.clipped[_pulled.pop_back()] = true
		is_tested = false
		lifted = false
	_after(Happening.UNDONE)


func can_move_on() -> bool:
	match phase:
		Phase.NOTCH:
			return job.is_cut and (not is_tried or job.holds())
		Phase.SHEETS, Phase.CLIPPED:
			return is_tested and lifted
		Phase.CLIP:
			return not holes.is_empty()
		Phase.EXPLORE:
			return goal_pulled
	return false


func move_on() -> bool:
	if not can_move_on():
		return false
	match phase:
		Phase.NOTCH:
			phase = Phase.RAFTERS
			is_tried = true
		Phase.SHEETS, Phase.CLIPPED:
			phase = Phase.CLIP
		Phase.CLIP:
			clips.clip_all()
			phase = Phase.CLIPPED
		Phase.EXPLORE:
			clips.clip_all()
			_pulled.clear()
			phase = Phase.ASK
	is_tested = false
	lifted = false
	_after(Happening.MOVED_ON)
	return true


## Show the inspector what holds the roof down, one piece after another.
func trace(piece: StringName) -> void:
	if phase != Phase.ASK or not piece or piece in CHAIN.slice(0, traced):
		return
	if piece != CHAIN[traced]:
		last_wrong = piece
		_after(Happening.WRONG)
		return
	last_wrong = &""
	traced += 1
	if traced == CHAIN.size():
		phase = Phase.DONE
		_after(Happening.GOAL)
	else:
		_after(Happening.TRACED)


func _count_nails() -> void:
	clips.upper = holes.filter(func(at: int) -> bool: return at < RoofClips.HOLES).size()
	clips.lower = holes.size() - clips.upper


func _after(what: Happening) -> void:
	happened.emit(what)
	changed.emit()
