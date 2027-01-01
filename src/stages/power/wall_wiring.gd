class_name WallWiring
extends Node3D
## Holes, plates, cable, boxes and the ceiling light, on the back wall seen from inside.
## The wall is the earlier stages' work. Sizes are in inches, and studs count from the left.

const INCH := LumberMesh.INCH
const BACK := -OfficeSizes.DEPTH
## The side of the studs that faces the room.
const FACE := BACK + OfficeSizes.WALL_THICK / 2.0
const HEIGHT := 18.0
const SWITCH_HEIGHT := 48.0
const LIGHT_AT := Vector3(0.0, 72.0, BACK + 24.0)
const STEEL := Color("aab4bd")
const BOX := Color("3f78b8")
const CABLE := Color("f2e27a")
const WIRES: Dictionary[LightLoop.Part, Color] = {
	LightLoop.Part.HOT: Color("1d1f24"),
	LightLoop.Part.SWITCHED: Color("b8322e"),
	LightLoop.Part.NEUTRAL: Color("f4f4f0"),
	LightLoop.Part.GROUND: Color("b87a4b"),
}

var light_wires: Dictionary[LightLoop.Part, WireView] = {}

var _run: StudRun
var _holes: Array[MeshInstance3D] = []
var _plates: Array[MeshInstance3D] = []
var _cable := WireView.new(CABLE, 0.011)
var _bulb := MeshInstance3D.new()
var _bulb_ink := StandardMaterial3D.new()
var _glow := OmniLight3D.new()
var _lever: MeshInstance3D
var _light := Node3D.new()


func _init(run: StudRun) -> void:
	name = "Wiring"
	_run = run
	for stud in StudRun.STUDS:
		_holes.append(_hole())
		var plate := _box(Vector3(1.5, 5.0, 0.1), Vector3(stud_x(stud), HEIGHT, FACE + 0.06), STEEL)
		_plates.append(plate)
	add_child(_cable)
	_box(Vector3(2.3, 4.0, 2.6), outlet_at(), BOX)
	_build_light()
	sync()


## The middle of a stud, counted from 0 at the left end.
static func stud_x(stud: int) -> float:
	var half := OfficeSizes.WIDTH / 2.0 - 0.75
	return lerpf(-half, half, stud / 6.0)


## The outlet's box, on the left face of stud 4.
static func outlet_at() -> Vector3:
	return Vector3(stud_x(4) - 1.9, HEIGHT, FACE - 1.1)


static func switch_at() -> Vector3:
	return Vector3(stud_x(6) - 1.9, SWITCH_HEIGHT, FACE - 1.1)


## Where a tap on the side of this stud lands: how deep from the room side, in inches.
## It is -1 if the tap missed the stud.
static func depth_at(camera: Camera3D, at: Vector2, stud: int) -> float:
	var side := Plane(Vector3.RIGHT, (stud_x(stud) + 0.75) * INCH)
	var hit: Variant = side.intersects_ray(
		camera.project_ray_origin(at), camera.project_ray_normal(at)
	)
	if hit == null:
		return -1.0
	var point: Vector3 = hit / INCH
	var depth := FACE - point.z
	# A little outside the edges still counts as the edge.
	if depth < -0.4 or depth > StudRun.DEPTH + 0.4 or absf(point.y - HEIGHT) > 9.0:
		return -1.0
	return clampf(depth, 0.0, StudRun.DEPTH)


## The middle of the hole in this stud, or of the stud if there is none yet.
func hole_at(stud: int) -> Vector3:
	var depth := _run.holes[stud] if _run.is_drilled(stud) else StudRun.DEPTH / 2.0
	return Vector3(stud_x(stud), HEIGHT, FACE - depth)


## The cable's whole way from outside the corner to the box, and out into the room.
func cable_path() -> PackedVector3Array:
	var points := PackedVector3Array()
	points.append(Vector3(stud_x(0) - 6.0, HEIGHT, hole_at(0).z) * INCH)
	for stud in StudRun.STUDS:
		points.append((hole_at(stud) - Vector3(0.8, 0, 0)) * INCH)
		points.append((hole_at(stud) + Vector3(0.8, 0, 0)) * INCH)
	points.append((outlet_at() - Vector3(1.2, 0, 0)) * INCH)
	return points


func plate_boxes() -> Dictionary[StringName, AABB]:
	var found: Dictionary[StringName, AABB] = {}
	for stud in StudRun.STUDS:
		if _run.is_drilled(stud) and not _run.plates[stud]:
			var size := Vector3(2.5, 9.0, StudRun.DEPTH) * INCH
			var middle := Vector3(stud_x(stud), HEIGHT, BACK) * INCH
			found[StringName(str(stud))] = AABB(middle - size / 2.0, size)
	return found


func sync() -> void:
	for stud in StudRun.STUDS:
		_holes[stud].visible = _run.is_drilled(stud)
		_holes[stud].position = hole_at(stud) * INCH
		_plates[stud].visible = _run.plates[stud]
	show_cable()


func show_cable(finished := false) -> void:
	_cable.visible = _run.pulled > 0.0
	if not _cable.visible:
		return
	var path := cable_path()
	var along := minf(_run.pulled / StudRun.LENGTH, 1.0) * FlowDots.length_of(path)
	var shown := FlowDots.cut(path, along)
	if _run.spare() > 0.0:
		var box := outlet_at() * INCH
		shown.append(box)
		if not finished:
			# What sticks out bends down as it gets longer.
			var out := _run.spare()
			var bend := minf(out, 4.0)
			shown.append(box + Vector3(0, 0, 1.0 + bend) * INCH)
			if out > bend:
				shown.append(box + Vector3(0.6, -(out - bend) * 0.9, 1.6 + bend) * INCH)
	_cable.draw(shown)


func show_light(on: bool) -> void:
	_light.visible = on


func set_light(loop: LightLoop) -> void:
	for part in light_wires:
		light_wires[part].visible = not part in loop.missing
	_bulb_ink.albedo_color = Color("fff3b0") if loop.is_lit() else Color("8494a3")
	_bulb_ink.emission_energy_multiplier = 2.0 if loop.is_lit() else 0.0
	_glow.visible = loop.is_lit()
	_lever.rotation.x = -0.45 if loop.switch_on else 0.45


## The light's wires, laid out like a diagram on the wall. They run to the same corner as
## the outlet's cable, which leads to the breaker box outside.
func _build_light() -> void:
	add_child(_light)
	_box(Vector3(2.3, 4.0, 2.6), switch_at(), BOX, _light)
	_box(Vector3(2.9, 4.7, 0.25), switch_at() + Vector3(0, 0, 1.6), Color("f4f4ef"), _light)
	_lever = _box(Vector3(0.5, 1.1, 0.9), switch_at() + Vector3(0, 0, 1.9), Color("dfe3e6"), _light)
	var start := stud_x(0) - 6.0
	var end := switch_at()
	var z := BACK
	var routes: Dictionary[LightLoop.Part, Array] = {
		LightLoop.Part.HOT:
		[Vector3(start, 40, z), Vector3(end.x - 3, 40, z), end - Vector3(3, 2, 0), end],
		LightLoop.Part.SWITCHED:
		[end, Vector3(end.x, 66, z), Vector3(8, 66, z), LIGHT_AT + Vector3(1, 0, 0)],
		LightLoop.Part.NEUTRAL:
		[LIGHT_AT - Vector3(1, 0, 0), Vector3(-8, 64, z), Vector3(start, 64, z)],
		LightLoop.Part.GROUND: [Vector3(start, 52, z), Vector3(-5, 52, z), LIGHT_AT],
	}
	for part in routes:
		var wire := WireView.new(WIRES[part], 0.011)
		_light.add_child(wire)
		var points := PackedVector3Array()
		for point: Vector3 in routes[part]:
			points.append(point * INCH)
		wire.draw(points)
		light_wires[part] = wire
	var globe := SphereMesh.new()
	globe.radius = 0.07
	globe.height = 0.14
	_bulb_ink.emission_enabled = true
	_bulb_ink.emission = Color("ffe48a")
	globe.material = _bulb_ink
	_bulb.mesh = globe
	_bulb.position = (LIGHT_AT - Vector3(0, 3, 0)) * INCH
	_bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_light.add_child(_bulb)
	_glow.position = _bulb.position + Vector3(0, -0.1, 0.1)
	_glow.light_color = Color("ffe9b0")
	_glow.light_energy = 1.2
	_glow.omni_range = 2.6
	_light.add_child(_glow)
	_light.visible = false


func _hole() -> MeshInstance3D:
	var tube := CylinderMesh.new()
	tube.top_radius = StudRun.HOLE / 2.0 * INCH
	tube.bottom_radius = tube.top_radius
	tube.height = 1.54 * INCH
	tube.radial_segments = 20
	tube.material = Blueprint.ink(Color("2a1a0e"))
	var node := MeshInstance3D.new()
	node.mesh = tube
	node.rotation.z = PI / 2.0
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


func _box(size: Vector3, at: Vector3, color: Color, parent: Node3D = self) -> MeshInstance3D:
	var node := Blueprint.piece(size, at)
	node.material_override = Blueprint.painted(size * INCH, color)
	parent.add_child(node)
	return node
