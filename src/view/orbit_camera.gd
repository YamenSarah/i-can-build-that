class_name OrbitCamera
extends Camera3D
## One finger or the mouse orbits, pinch or the wheel zooms, and a tap picks something.

signal tapped(screen_position: Vector2)
## The moment a finger or the mouse button goes down. Only sent while held still.
signal pressed(screen_position: Vector2)
signal stroke_started(screen_position: Vector2)
signal stroke_moved(screen_position: Vector2)
## Comes after every stroke_started, even if a second finger lands or the player leaves.
signal stroke_ended(screen_position: Vector2)

const TAP_SLOP := 12.0
const YAW_LIMIT := deg_to_rad(80.0)
const PITCH_MIN := deg_to_rad(-4.0)
const PITCH_MAX := deg_to_rad(65.0)
const NEAREST := 1.6
const FARTHEST := 11.0
## Seconds to move from one wall to the next.
const GLIDE := 1.4

var focus := Vector3(0.0, 1.38, -0.1)
## The direction the wall in question faces. Looking around is limited to either side of it.
var facing := 0.0
## Stops the player looking around, so quick taps never turn the view.
var held_still := false
## Asked with a position when a finger lands. If it says yes, the view stays put and the
## stroke signals follow the finger until it lifts.
var wants_stroke: Callable
var yaw := deg_to_rad(-22.0)
var pitch := deg_to_rad(9.0)
var distance := 5.0
## How close the player can zoom. Going to a close-up allows at least that much.
var nearest := NEAREST

var _pressed_at := Vector2.INF
var _dragging := false
## Where the stroke is now. Vector2.INF when there is none.
var _stroke_at := Vector2.INF
## Carries the camera to the next wall, and always finishes.
var _travel: Tween
## Swings to the best view of it, until the player takes over.
var _swing: Tween
var _touches: Dictionary[int, Vector2] = {}


func _ready() -> void:
	get_viewport().size_changed.connect(_fit_screen)
	_fit_screen()
	_place()


## On an upright phone, fit the width of the wall instead of the height of the view.
func _fit_screen() -> void:
	var screen := get_viewport().get_visible_rect().size
	var upright := screen.x < screen.y * 1.1
	keep_aspect = Camera3D.KEEP_WIDTH if upright else Camera3D.KEEP_HEIGHT
	fov = 44.0 if upright else 50.0


## Follow a stroke here, before the buttons see it, so that it also ends over one of them.
func _input(event: InputEvent) -> void:
	var touch := event as InputEventScreenTouch
	if touch and not touch.pressed:
		# Seen here because a button under the finger can keep it from _unhandled_input.
		_touches.erase(touch.index)
	if _stroke_at == Vector2.INF:
		return
	# The stroke's own finger lands just after the mouse press it stands for, when no finger is
	# tracked yet. Its number says nothing, because iPhones don't count fingers from 0.
	if touch and (touch.canceled or (touch.pressed and not _touches.is_empty())):
		_end_stroke()
		return
	var button := event as InputEventMouseButton
	if event is InputEventMouseMotion:
		_stroke_at = event.position
		stroke_moved.emit(_stroke_at)
	elif button and button.button_index == MOUSE_BUTTON_LEFT and not button.pressed:
		_stroke_at = button.position
		_end_stroke()
	else:
		return
	get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		_touches.clear()
		_end_stroke()


func _end_stroke() -> void:
	if _stroke_at != Vector2.INF:
		var at := _stroke_at
		_stroke_at = Vector2.INF
		stroke_ended.emit(at)


func _start_stroke(event: InputEvent) -> bool:
	var button := event as InputEventMouseButton
	if not button or not button.pressed or button.button_index != MOUSE_BUTTON_LEFT:
		return false
	if not wants_stroke.is_valid() or not wants_stroke.call(button.position):
		return false
	_stroke_at = button.position
	stroke_started.emit(_stroke_at)
	return true


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_track_touch(event)
	if _stroke_at != Vector2.INF or (_touches.size() < 2 and _start_stroke(event)):
		return
	if held_still:
		var button := event as InputEventMouseButton
		if button and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
			pressed.emit(button.position)
		return
	if event is InputEventScreenDrag:
		_pinch(event)
	elif event is InputEventMouseButton:
		_mouse_button(event)
	elif event is InputEventMouseMotion and _pressed_at != Vector2.INF and _touches.size() < 2:
		if event.position.distance_to(_pressed_at) > TAP_SLOP:
			_dragging = true
		if _dragging:
			orbit(event.relative)


## Move smoothly to look at another wall.
func go_to(
	spot: Vector3,
	wall_facing: float,
	new_yaw: float,
	new_distance: float,
	new_pitch := deg_to_rad(9.0),
	seconds := GLIDE
) -> void:
	yaw += facing - wall_facing
	facing = wall_facing
	nearest = minf(NEAREST, new_distance)
	_travel = _new_glide(_travel)
	_travel.tween_property(self, "focus", spot, seconds)
	_travel.parallel().tween_method(func(_along: float) -> void: _place(), 0.0, 1.0, seconds)
	_swing = _new_glide(_swing)
	_swing.tween_property(self, "yaw", new_yaw, seconds)
	_swing.parallel().tween_property(self, "pitch", new_pitch, seconds)
	_swing.parallel().tween_property(self, "distance", new_distance, seconds)
	# Last, so that the final frame shows where everything ended up.
	_swing.parallel().tween_method(func(_along: float) -> void: _place(), 0.0, 1.0, seconds)


func _new_glide(old: Tween) -> Tween:
	if old:
		old.kill()
	return create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


func _stop_swing() -> void:
	if _swing:
		_swing.kill()


func _ease_inside_limit() -> void:
	if absf(yaw) <= YAW_LIMIT:
		return
	_swing = _new_glide(_swing)
	_swing.tween_property(self, "yaw", signf(yaw) * YAW_LIMIT, 0.5)
	_swing.parallel().tween_method(func(_along: float) -> void: _place(), 0.0, 1.0, 0.5)


func orbit(pixels: Vector2) -> void:
	_stop_swing()
	# Partway to another wall the view can still be past the limit, so ease back from there.
	var limit := maxf(YAW_LIMIT, absf(yaw))
	yaw = clampf(yaw - pixels.x * 0.006, -limit, limit)
	_ease_inside_limit()
	pitch = clampf(pitch + pixels.y * 0.006, PITCH_MIN, PITCH_MAX)
	_place()


func zoom(factor: float) -> void:
	_stop_swing()
	distance = clampf(distance * factor, nearest, FARTHEST)
	_ease_inside_limit()
	_place()


## Touches also arrive as mouse events, so this only tracks fingers for pinching.
func _track_touch(event: InputEventScreenTouch) -> void:
	if event.pressed:
		_touches[event.index] = event.position
		if _touches.size() > 1:
			_dragging = true
	else:
		_touches.erase(event.index)


func _pinch(event: InputEventScreenDrag) -> void:
	if _touches.size() == 2 and _touches.has(event.index):
		var before := _touches.values()
		var old_gap: float = before[0].distance_to(before[1])
		_touches[event.index] = event.position
		var after := _touches.values()
		zoom(old_gap / maxf(1.0, after[0].distance_to(after[1])))
	else:
		_touches[event.index] = event.position


func _mouse_button(event: InputEventMouseButton) -> void:
	match event.button_index:
		MOUSE_BUTTON_WHEEL_UP:
			if event.pressed:
				zoom(0.92)
		MOUSE_BUTTON_WHEEL_DOWN:
			if event.pressed:
				zoom(1.08)
		MOUSE_BUTTON_LEFT:
			if event.pressed:
				_pressed_at = event.position
				_dragging = _touches.size() > 1
			elif _pressed_at != Vector2.INF:
				_pressed_at = Vector2.INF
				if not _dragging:
					tapped.emit(event.position)


func _place() -> void:
	var direction := Vector3.BACK.rotated(Vector3.RIGHT, -pitch).rotated(Vector3.UP, facing + yaw)
	position = focus + direction * distance
	look_at_from_position(position, focus)
