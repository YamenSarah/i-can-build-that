class_name FinishLevel
extends RefCounted
## Stage 9: paint and floor in either order, then trim, then move in.
## Knows nothing about graphics, so tests can play the whole stage without a screen.

signal changed
signal happened(what: Happening)

enum Phase { WORK, TRIM, FURNISH, DONE }
enum Tool { FILLER, ROLLER, FLOOR }
enum Happening {
	ROLLED,
	FILLED,
	PAINTED,
	ROW_MOVED,
	FLOOR_LAID,
	FLOOR_LIFTED,
	WIPED,
	TRIMMED,
	PLACED,
	REFUSED,
	MOVED_ON,
	MOVED_IN
}

const TRIM: Array[StringName] = [&"base_back", &"base_side", &"base_right", &"casing"]
const COLORS: Dictionary[StringName, Color] = {
	&"Chalk white": Color("f1eee4"),
	&"Sage": Color("a9bfa0"),
	&"Clay": Color("cf9c82"),
	&"Butter": Color("ecd79a"),
	&"Slate blue": Color("7f9bb8"),
}
## Inches of rolling between drips.
const DRIP_EVERY := 120.0

var phase := Phase.WORK
var outlet_works := true
var wall: PaintWall
var floor_job := FloorJob.new()
var furnishing := Furnishing.new()
var color: StringName = &"Chalk white"
var painted := false
## Paint on the finished floor: x from the left wall, y from the back wall.
var drips: Array[Vector2] = []
var trimmed: Array[StringName] = []
## The last piece of furniture did not fit where it was put.
var refused := false

var _rolled := 0.0


func _init(rough: Array[Vector2] = [], power := true) -> void:
	wall = PaintWall.new(rough)
	outlet_works = power


func tools() -> Array[Tool]:
	if phase != Phase.WORK:
		return []
	return [Tool.FILLER, Tool.ROLLER, Tool.FLOOR]


func next_color() -> void:
	if phase == Phase.WORK:
		var names := COLORS.keys()
		color = names[(names.find(color) + 1) % names.size()]
		changed.emit()


func roll(from: Vector2, to: Vector2) -> bool:
	if phase != Phase.WORK or not wall.roll(from, to):
		return false
	if floor_job.laid:
		_rolled += from.distance_to(to)
		while _rolled >= DRIP_EVERY:
			_rolled -= DRIP_EVERY
			drips.append(Vector2(to.x, 5.0 + fposmod(drips.size() * 3.7, 9.0)))
	painted = painted and wall.is_enough()
	_after(Happening.ROLLED)
	return true


func fill(from: Vector2, to: Vector2) -> bool:
	var coverage := wall.covered()
	if phase != Phase.WORK or not wall.fill(from, to):
		return false
	# A bare spot where the paint came off needs another coat.
	painted = painted and wall.covered() >= coverage
	_after(Happening.FILLED)
	return true


func can_call_painters() -> bool:
	return phase == Phase.WORK and not painted and wall.is_enough()


## The crew touches up this wall and paints the others.
func call_painters() -> bool:
	if not can_call_painters():
		return false
	wall.touch_up()
	painted = true
	_after(Happening.PAINTED)
	return true


func slide_row(right_end: bool, to: float) -> bool:
	if phase != Phase.WORK or floor_job.laid:
		return false
	floor_job.slide(right_end, to)
	_after(Happening.ROW_MOVED)
	return true


## The crew lays every other row against the first one.
func lay_floor() -> bool:
	if phase != Phase.WORK or floor_job.laid:
		return false
	floor_job.laid = true
	_after(Happening.FLOOR_LAID)
	return true


func lift_floor() -> bool:
	if phase != Phase.WORK or not floor_job.laid:
		return false
	floor_job.laid = false
	drips.clear()
	_after(Happening.FLOOR_LIFTED)
	return true


func wipe(at: Vector2) -> bool:
	for drip in drips:
		if drip.distance_to(at) < 7.0:
			drips.erase(drip)
			_after(Happening.WIPED)
			return true
	return false


func put_up(piece: StringName) -> bool:
	if phase != Phase.TRIM or piece in trimmed or not piece in TRIM:
		return false
	trimmed.append(piece)
	_after(Happening.TRIMMED)
	return true


func place(item: Furnishing.Item, at: Vector2) -> bool:
	if phase != Phase.FURNISH:
		return false
	var placed := furnishing.place(item, at) == Furnishing.Refusal.NONE
	refused = not placed
	_after(Happening.PLACED if placed else Happening.REFUSED)
	return placed


func lamp_is_lit() -> bool:
	return outlet_works and furnishing.cord_reaches()


func can_move_on() -> bool:
	match phase:
		Phase.WORK:
			return painted and floor_job.laid
		Phase.TRIM:
			return trimmed.size() == TRIM.size()
		Phase.FURNISH:
			return furnishing.is_furnished()
	return false


func move_on() -> bool:
	if not can_move_on():
		return false
	phase = (phase + 1) as Phase
	_after(Happening.MOVED_IN if phase == Phase.DONE else Happening.MOVED_ON)
	return true


func _after(what: Happening) -> void:
	happened.emit(what)
	changed.emit()
