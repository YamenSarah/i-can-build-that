class_name SpotGlow
extends MeshInstance3D
## An outline that brightens and dims, to ask for a tap.

var _material: ShaderMaterial
var _time := 0.0
var _strength: float


## The box is in meters, in the space of whatever this is added to.
func _init(box: AABB, strength := 1.0) -> void:
	_strength = strength
	var shape := BoxMesh.new()
	shape.size = box.size + Vector3.ONE * 0.006
	mesh = shape
	position = box.get_center()
	_material = Blueprint.lumber(shape.size, 0.0, LumberMesh.SEE_THROUGH)
	_material.set_shader_parameter(&"built", 0.0)
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(delta: float) -> void:
	_time += delta
	_material.set_shader_parameter(&"beckon", _strength * (0.50 + 0.28 * sin(_time * 4.0)))
