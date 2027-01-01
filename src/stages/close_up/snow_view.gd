class_name SnowView
extends MultiMeshInstance3D
## Snow falling behind and beside the office, never inside it.

const FLAKES := 260
const TOP := 3.4
const GROUND := -0.27

var _spots: Array[Vector3] = []
var _clock := 0.0


func _init() -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	var flake := SphereMesh.new()
	flake.radius = 0.011
	flake.height = 0.022
	flake.radial_segments = 6
	flake.rings = 3
	flake.material = Blueprint.ink(Color.WHITE)
	batch.mesh = flake
	batch.instance_count = FLAKES
	multimesh = batch
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var random := RandomNumberGenerator.new()
	random.seed = 31
	for index in FLAKES:
		var beside := index % 3 == 0
		var x := random.randf_range(-4.0, -1.5) if beside else random.randf_range(-4.0, 4.0)
		var z := random.randf_range(-2.4, 1.0) if beside else random.randf_range(-5.0, -2.5)
		_spots.append(Vector3(x, random.randf_range(0.0, TOP - GROUND), z))
	_fall()


func _process(delta: float) -> void:
	if visible:
		_clock += delta
		_fall()


func _fall() -> void:
	for index in FLAKES:
		var spot := _spots[index]
		var height := TOP - fposmod(spot.y + _clock * (0.5 + index % 5 * 0.08), TOP - GROUND)
		var drift := sin(_clock * 0.8 + index) * 0.06
		multimesh.set_instance_transform(
			index, Transform3D(Basis.IDENTITY, Vector3(spot.x + drift, height, spot.z))
		)
