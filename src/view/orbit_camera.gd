class_name OrbitCamera
extends Camera3D
## One finger or the mouse orbits, pinch or the wheel zooms, and a tap picks something.

signal tapped(screen_position: Vector2)

const TAP_SLOP := 12.0
const YAW_LIMIT := deg_to_rad(80.0)
const PITCH_MIN := deg_to_rad(-4.0)
const PITCH_MAX := deg_to_rad(65.0)
const NEAREST := 1.6
const FARTHEST := 11.0

var focus := Vector3(0.0, 1.38, -0.1)
## The direction the wall in question faces. Looking around is limited to either side of it.
var facing := 0.0
var yaw := deg_to_rad(-22.0)
var pitch := deg_to_rad(9.0)
var distance := 5.0

var _pressed_at := Vector2.INF
var _dragging := false
var _glide: Tween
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


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_track_touch(event)
	elif event is InputEventScreenDrag:
		_pinch(event)
	elif event is InputEventMouseButton:
		_mouse_button(event)
	elif event is InputEventMouseMotion and _pressed_at != Vector2.INF and _touches.size() < 2:
		if event.position.distance_to(_pressed_at) > TAP_SLOP:
			_dragging = true
		if _dragging:
			orbit(event.relative)


## Move smoothly to look at another wall.
func go_to(spot: Vector3, wall_facing: float, new_yaw: float, new_distance: float) -> void:
	_stop_glide()
	var from := [focus, facing + yaw, pitch, distance]
	var to := [spot, wall_facing + new_yaw, deg_to_rad(9.0), new_distance]
	facing = wall_facing
	var step := func(along: float) -> void:
		focus = (from[0] as Vector3).lerp(to[0], along)
		yaw = lerpf(from[1], to[1], along) - facing
		pitch = lerpf(from[2], to[2], along)
		distance = lerpf(from[3], to[3], along)
		_place()
	_glide = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_glide.tween_method(step, 0.0, 1.0, 1.4)


func _stop_glide() -> void:
	if _glide:
		_glide.kill()


func orbit(pixels: Vector2) -> void:
	_stop_glide()
	yaw = clampf(yaw - pixels.x * 0.006, -YAW_LIMIT, YAW_LIMIT)
	pitch = clampf(pitch + pixels.y * 0.006, PITCH_MIN, PITCH_MAX)
	_place()


func zoom(factor: float) -> void:
	_stop_glide()
	distance = clampf(distance * factor, NEAREST, FARTHEST)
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
