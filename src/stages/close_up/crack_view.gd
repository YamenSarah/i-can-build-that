class_name CrackView
extends Node3D
## Cracks in the office. Cold air streams in as chalk streaks until sealant fills the crack.
## Sits in the room.

const INCH := Blueprint.INCH
const SEALANT := Color("f4f2ea")
## How far into the room the cold air reaches, in inches.
const REACH := 16.0
const STREAKS_PER_POINT := 2

var show_air := true
## The wall panels cover the sealant.
var show_sealant := true

var _gaps: Array[AirGap] = []
var _beads := Node3D.new()
var _air := MultiMeshInstance3D.new()
## For each streak: the point it starts from and the way it blows.
var _starts: Array[Vector3] = []
var _ways: Array[Vector3] = []
var _clock := 0.0


func _init(gaps: Array[AirGap]) -> void:
	_gaps = gaps
	add_child(_beads)
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	var mesh := BoxMesh.new()
	var material := Blueprint.ink(Color.WHITE)
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.material = material
	batch.mesh = mesh
	_air.multimesh = batch
	_air.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_air)
	sync()


func sync() -> void:
	RoomView.clear(_beads)
	_starts.clear()
	_ways.clear()
	for gap in _gaps:
		var surface := (
			RoomView.Surface.BACK if gap.wall == AirGap.Wall.BACK else RoomView.Surface.SIDE
		)
		var place := RoomView.place_of(surface)
		for index in gap.points.size():
			var at := gap.points[index]
			if gap.sealed[index] and not show_sealant:
				continue
			if gap.sealed[index]:
				_bead(place, at, gap.id == &"outlet")
			else:
				for count in STREAKS_PER_POINT:
					_starts.append(place * (Vector3(at.x, at.y, 0.6) * INCH))
					_ways.append(place.basis * Vector3(0, -0.12, 1))
	_air.multimesh.instance_count = _starts.size()
	_blow()


func _process(delta: float) -> void:
	_air.visible = show_air and not _starts.is_empty()
	if _air.visible:
		_clock += delta
		_blow()


func _bead(place: Transform3D, at: Vector2, round_box: bool) -> void:
	var size := Vector2(4.4, 5.4) if round_box else Vector2(AirGap.STEP + 0.4, AirGap.STEP + 0.4)
	var node := RoomView.blotch(Rect2(at - size / 2.0, size), 0.65, Color(SEALANT, 0.95))
	node.transform = place * node.transform
	_beads.add_child(node)


func _blow() -> void:
	for index in _starts.size():
		var along := fposmod(_clock * 0.55 + index * 0.377, 1.0)
		var way := _ways[index]
		var length := lerpf(1.0, 4.5, sin(along * PI)) * INCH
		var thick := 0.16 * INCH
		var turn := Basis.looking_at(way, Vector3.UP).scaled_local(Vector3(thick, thick, length))
		var at := _starts[index] + way * along * REACH * INCH
		at.y += sin(along * 5.0 + index) * 0.5 * INCH
		_air.multimesh.set_instance_transform(index, Transform3D(turn, at))
		_air.multimesh.set_instance_color(index, Color(0.86, 0.95, 1.0, 0.75 * sin(along * PI)))
