class_name FallingWeather
extends MultiMeshInstance3D
## Chalk rain or snow over the building, for when a season goes by.

const DROPS := 150
const TOP := 2.8
const BOTTOM := -0.25

var _speed := 0.0
var _wander := 0.0
var _left := 0.0
var _spots: Array[Vector3] = []


func _init() -> void:
	name = "Weather"
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = BoxMesh.new()
	multimesh.instance_count = DROPS
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(Blueprint.CHALK, 0.7)
	material_override = material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false
	for index in DROPS:
		# Spread them out evenly but not in rows.
		_spots.append(
			Vector3(
				-1.9 + 3.8 * fposmod(index * 0.618, 1.0),
				lerpf(BOTTOM, TOP, fposmod(index * 0.755, 1.0)),
				-3.0 + 3.8 * fposmod(index * 0.382, 1.0)
			)
		)


func rain(seconds: float) -> void:
	_start(seconds, 7.0, 0.0, Vector3(0.007, 0.16, 0.007))


func snow(seconds: float) -> void:
	_start(seconds, 1.1, 0.12, Vector3(0.022, 0.022, 0.022))


func stop() -> void:
	_left = 0.0
	visible = false


func _start(seconds: float, speed: float, wander: float, size: Vector3) -> void:
	(multimesh.mesh as BoxMesh).size = size
	_speed = speed
	_wander = wander
	_left = seconds
	visible = true


func _process(delta: float) -> void:
	if not visible:
		return
	_left -= delta
	if _left <= 0.0:
		visible = false
		return
	for index in DROPS:
		var spot := _spots[index]
		spot.y -= _speed * delta
		if spot.y < BOTTOM:
			spot.y += TOP - BOTTOM
		_spots[index] = spot
		var sway := Vector3(sin(spot.y * 4.0 + index) * _wander, 0, 0)
		multimesh.set_instance_transform(index, Transform3D(Basis(), spot + sway))
