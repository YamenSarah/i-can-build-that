class_name RaiseJob
extends RefCounted
## Tilting walls up. Hold to lift, and let go when the bubble is in the middle.
## A wall stands only if it meets a standing wall at a corner, or has a brace.

enum State { FLAT, LIFTING, SINKING, FALLING, STANDING }

const UPRIGHT := 90.0
## How far from upright still counts, in degrees.
const PLUMB := 3.0
const TOO_FAR := 100.0
const LIFT_SPEED := 34.0
## It slows near the top, where the hands have to be careful.
const CAREFUL_SPEED := 13.0
const CAREFUL_FROM := 76.0
const FALL_SPEED := 70.0

const CORNERS: Dictionary[StringName, Array] = {
	&"front": [&"left", &"right"],
	&"back": [&"left", &"right"],
	&"left": [&"front", &"back"],
	&"right": [&"front", &"back"],
}

## The front wall is already up, held by its own brace.
var standing: Array[StringName] = [&"front"]
var braced: Array[StringName] = [&"front"]
var current: StringName
var angle := 0.0
var state := State.FLAT
## Why the last wall did not stay up: it was let go too early, went too far, or stood alone.
var fell_alone := false
var went_over := false


func waiting() -> Array[StringName]:
	var found: Array[StringName] = []
	for id in CORNERS:
		if not id in standing:
			found.append(id)
	return found


func is_done() -> bool:
	return waiting().is_empty()


func choose(id: StringName) -> bool:
	if state in [State.LIFTING, State.SINKING, State.FALLING] or not id in waiting():
		return false
	current = id
	angle = 0.0
	state = State.FLAT
	fell_alone = false
	went_over = false
	return true


func has_corner(id: StringName) -> bool:
	return CORNERS[id].any(func(other: StringName) -> bool: return other in standing)


func add_brace() -> bool:
	if not current or state != State.FLAT or current in braced:
		return false
	braced.append(current)
	fell_alone = false
	return true


func hold() -> bool:
	if not current or not state in [State.FLAT, State.SINKING]:
		return false
	state = State.LIFTING
	fell_alone = false
	went_over = false
	return true


func let_go() -> void:
	if state != State.LIFTING:
		return
	if absf(angle - UPRIGHT) > PLUMB:
		state = State.SINKING
	elif has_corner(current) or current in braced:
		angle = UPRIGHT
		state = State.STANDING
		standing.append(current)
	else:
		fell_alone = true
		state = State.FALLING


func is_plumb() -> bool:
	return absf(angle - UPRIGHT) <= PLUMB


func step(delta: float) -> void:
	match state:
		State.LIFTING:
			angle += delta * (CAREFUL_SPEED if angle >= CAREFUL_FROM else LIFT_SPEED)
			if angle >= TOO_FAR:
				went_over = true
				state = State.FALLING
		State.SINKING, State.FALLING:
			angle = maxf(0.0, angle - delta * FALL_SPEED)
			if angle <= 0.0:
				state = State.FLAT
