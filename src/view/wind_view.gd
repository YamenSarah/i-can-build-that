class_name WindView
extends Node3D
## A gust you can see: chalk streaks racing past the wall.

const STREAKS := 26

var _streaks: Array[MeshInstance3D] = []


func _init() -> void:
	name = "Wind"
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(Blueprint.CHALK, 0.6)
	for index in STREAKS:
		var streak := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.9, 0.012, 0.012)
		streak.mesh = box
		streak.material_override = material
		streak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		streak.visible = false
		add_child(streak)
		_streaks.append(streak)


func blow(seconds: float) -> void:
	for index in _streaks.size():
		var streak := _streaks[index]
		# Spread them out evenly but not in rows.
		var height := 0.1 + 2.9 * fposmod(index * 0.618, 1.0)
		var depth := -1.6 + 3.0 * fposmod(index * 0.382, 1.0)
		var start := (seconds - 0.7) * index / _streaks.size()
		streak.position = Vector3(-4.5, height, depth)
		var tween := create_tween()
		tween.tween_interval(maxf(start, 0.001))
		tween.tween_callback(streak.show)
		tween.tween_property(streak, "position:x", 5.0, 0.6)
		tween.tween_callback(streak.hide)
