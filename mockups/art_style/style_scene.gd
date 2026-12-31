extends Node3D
## The real window wall, header in and roof on, redrawn in one of three art styles.
## A picture-making mock-up, not game code. Sizes come from the game's own pieces.

const INCH := 0.0254
const HERE := "res://mockups/art_style/"
const GROUND := -0.267

var style := "model"
var camera := Camera3D.new()
var wall: WallView
var _base: OfficeBase
var _wall_wood: Array[MeshInstance3D] = []
var _solid: Array[Material] = []
var _ghost: Array[Material] = []
var _rng := RandomNumberGenerator.new()
var _count := 0
var _props: Array[Node3D] = []


func _ready() -> void:
	_rng.seed = 7
	var level := WindowWallLevel.new()
	for id in level.front.plan.plan_studs:
		level.place(WallSite.Tool.STUD, id)
	level.set_roof()
	level.rewind()
	level.place(WallSite.Tool.BIG_BEAM, &"beam")
	level.place(WallSite.Tool.STUD, &"jack_left")
	level.place(WallSite.Tool.STUD, &"jack_right")
	level.set_roof()
	assert(level.front.outcome == WallSite.Outcome.HOLDS)
	_base = OfficeBase.new(96.0, 84.0, 78.0)
	add_child(_base)
	wall = WallView.new(level.front, RoofView.new(level.front.plan, 84.0, 78.0, false))
	add_child(wall)
	add_child(camera)


## Swap the game's plain pieces for styled ones, and add everything around them.
func dress() -> void:
	for node in _base.get_children():
		var index := node.get_index()
		var size: Vector3 = node.mesh.size
		if index == 0:
			_floor(size, node.position)
		elif index >= 5 and index <= 7:
			_wood(size, node.global_transform, "treated")
		elif index == 8:
			_gravel(size, node.position)
		else:
			_wood(size, node.global_transform)
	_base.hide()
	for node in wall.frame.get_children():
		if node is LumberMesh:
			_wall_piece(node)
			node.hide()
	for node in wall.window.get_children():
		if node.mesh is BoxMesh:
			_window_piece(node)
	wall.window.hide()
	for node in wall.roof.get_children():
		var batch: MultiMesh = node.multimesh
		for index in batch.instance_count:
			var at := batch.get_instance_transform(index)
			var stretch := at.basis.get_scale()
			_wood(batch.mesh.size * stretch, at.orthonormalized())
	wall.roof.hide()
	match style:
		"model":
			_model_world()
		"real":
			_real_world()
		"toon":
			_toon_world()


func look(view: String) -> void:
	var weight := view == "weight"
	wall.weight.visible = weight
	for prop in _props:
		prop.visible = not weight
	for index in _wall_wood.size():
		_wall_wood[index].material_override = _ghost[index] if weight else _solid[index]
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	match view:
		"hero":
			_aim(Vector3(0.04, 1.12, -0.4), -25.0, 12.0, 7.9, 35.0)
		"close":
			_aim(Vector3(-0.52, 2.13, 0.0), -33.0, 5.0, 2.5, 30.0)
		"weight":
			_aim(Vector3(0.0, 1.26, 0.0), -20.0, 7.0, 6.2, 30.0)


func _aim(spot: Vector3, yaw: float, pitch: float, distance: float, fov: float) -> void:
	var way := Vector3.BACK.rotated(Vector3.RIGHT, -deg_to_rad(pitch)).rotated(Vector3.UP, deg_to_rad(yaw))
	camera.fov = fov
	camera.look_at_from_position(spot + way * distance, spot)


# Pieces from the game


func _wall_piece(node: LumberMesh) -> void:
	var size: Vector3 = node.mesh.size
	var from := get_child_count()
	if node.part.id == &"top_plate":
		for side: float in [-1.0, 1.0]:
			var at := node.global_transform.translated(Vector3(0, side * size.y / 4.0, 0))
			_wood(Vector3(size.x, size.y / 2.0 - 0.0008, size.z), at)
	elif node.part.id == &"beam":
		for side: float in [-1.0, 1.0]:
			var at := node.global_transform.translated(Vector3(0, 0, side * size.z / 4.0))
			_wood(Vector3(size.x, size.y, size.z / 2.0 - 0.0008), at)
	else:
		_wood(size, node.global_transform)
	for index in range(from, get_child_count()):
		var made: MeshInstance3D = get_child(index)
		_wall_wood.append(made)
		_solid.append(made.material_override)
		var ghost: ShaderMaterial = made.material_override.duplicate()
		ghost.shader = load(HERE + "wood_ghost.gdshader")
		ghost.next_pass = null
		_ghost.append(ghost)


func _floor(size: Vector3, at: Vector3) -> void:
	# Two sheets of plywood across the office.
	for side: float in [-1.0, 1.0]:
		var sheet := Vector3(size.x / 2.0 - 0.003, size.y, size.z)
		_wood(sheet, Transform3D(Basis.IDENTITY, at + Vector3(side * size.x / 4.0, 0, 0)), "ply")


func _window_piece(node: MeshInstance3D) -> void:
	var size: Vector3 = node.mesh.size
	var glass := size.z < 0.01
	var material: Material
	if glass:
		var pane := StandardMaterial3D.new()
		pane.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pane.roughness = 0.04
		pane.albedo_color = {
			"model": Color(0.80, 0.90, 0.92, 0.30),
			"real": Color(0.55, 0.65, 0.68, 0.22),
			"toon": Color(0.55, 0.88, 1.0, 0.55),
		}[style]
		if style == "toon":
			pane.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material = pane
	else:
		material = _paint(Color(0.95, 0.94, 0.91) if style != "toon" else Color(1, 1, 1), 0.0, 0.0, 0.45)
	var made := _put(_block(size, 0.002 if glass else _edge(size) * 0.7), node.global_transform, material)
	if glass:
		made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if style == "toon":
			_glints(node.global_transform)


func _glints(at: Transform3D) -> void:
	var white := StandardMaterial3D.new()
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	white.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	white.albedo_color = Color(1, 1, 1, 0.75)
	for spot: Vector3 in [Vector3(-0.38, 0.22, 0.07), Vector3(-0.27, 0.16, 0.035), Vector3(0.20, 0.22, 0.07)]:
		var tilt := Transform3D(Basis(Vector3.BACK, -0.7), Vector3(spot.x, spot.y, 0.012))
		var made := _put(_block(Vector3(spot.z, 0.42, 0.002), 0.001), at * tilt, white)
		made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# Materials


func _shader(file: String, values: Dictionary) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load(HERE + file)
	for key: String in values:
		material.set_shader_parameter(key, values[key])
	return material


func _outlined(material: ShaderMaterial, width := 0.010) -> ShaderMaterial:
	material.next_pass = _shader("outline.gdshader", {"width": width})
	return material


func _paint(color: Color, bump := 0.0, mottle := 0.0, rough := 0.7, metal := 0.0, grain := 60.0) -> ShaderMaterial:
	if style == "toon":
		return _outlined(_shader("toon.gdshader", {"color": color}))
	return _shader(
		"cloth.gdshader",
		{"color": color, "bump": bump, "mottle": mottle, "rough": rough, "metal": metal, "bump_size": grain}
	)


func _edge(size: Vector3) -> float:
	var least := minf(size.x, minf(size.y, size.z))
	return minf({"model": 0.0045, "real": 0.0030, "toon": 0.011}[style], least * 0.42)


func _wood(size: Vector3, at: Transform3D, kind := "stud") -> MeshInstance3D:
	_count += 1
	var axis := size.max_axis_index()
	var values := {"axis": float(axis), "seed": fmod(_count * 0.6180339, 1.0) * 10.0, "size": size}
	if style == "toon":
		# Fatter than real, so the shapes read as a drawing.
		var fat := Vector3.ONE * 0.014
		fat[axis] = 0.0
		size += fat
		var pair := [Color("ffc765"), Color("e8963c")]
		if kind == "treated":
			pair = [Color("a98a4e"), Color("84693a")]
		elif kind == "ply":
			pair = [Color("ffdc94"), Color("f2b964")]
		values.merge({"is_wood": 1.0, "light_wood": pair[0], "dark_wood": pair[1], "ring_size": 0.02, "contrast": 0.8})
		return _put(_block(size, _edge(size)), at, _outlined(_shader("toon.gdshader", values)))
	var model := style == "model"
	values.merge(
		{
			"light_wood": Color("e8bd86") if model else Color("d3ae78"),
			"dark_wood": Color("b67d47") if model else Color("94643a"),
			"ring_size": 0.0125 if model else 0.0062,
			"contrast": 0.72 if model else 0.62,
			"fibre": 0.12 if model else 0.42,
			"knots": 0.0 if model else 0.55,
			"weather": 0.0 if model else 0.55,
			"rough": 0.62 if model else 0.8,
		}
	)
	if kind == "treated":
		values["light_wood"] = Color("a88a5e") if model else Color("85794f")
		values["dark_wood"] = Color("7a5a38") if model else Color("55502f")
	elif kind == "ply":
		values["light_wood"] = Color("ecd3a6") if model else Color("cda978")
		values["dark_wood"] = Color("cda06a") if model else Color("9c7446")
		values["ring_size"] = 0.02
		values["contrast"] = 0.45
	return _put(_block(size, _edge(size)), at, _shader("wood.gdshader", values))


# Shapes


func _put(mesh: Mesh, at: Transform3D, material: Material, parent: Node3D = self) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	parent.add_child(node)
	node.transform = at
	return node


## A box with rounded edges.
func _block(size: Vector3, radius: float, steps := 3) -> ArrayMesh:
	var half := size / 2.0
	radius = minf(radius, minf(half.x, minf(half.y, half.z)) * 0.98)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base := 0
	for axis in 3:
		for side: float in [-1.0, 1.0]:
			var u := (axis + 1) % 3
			var v := (axis + 2) % 3
			var spots := [_ticks(half[u], radius, steps), _ticks(half[v], radius, steps)]
			for a: float in spots[0]:
				for b: float in spots[1]:
					var point := Vector3.ZERO
					point[axis] = side * half[axis]
					point[u] = a
					point[v] = b
					var room := half - Vector3.ONE * radius
					var inner := point.clamp(-room, room)
					var normal := (point - inner).normalized()
					tool.set_normal(normal)
					tool.add_vertex(inner + normal * radius)
			var count: int = spots[0].size()
			for i in count - 1:
				for j in count - 1:
					var a := base + i * count + j
					var quad := [a, a + 1, a + count + 1, a, a + count + 1, a + count]
					if side < 0.0:
						quad.reverse()
					for index: int in quad:
						tool.add_index(index)
			base += count * count
	return tool.commit()


func _ticks(half: float, radius: float, steps: int) -> Array:
	var out := []
	for step in steps + 1:
		out.append(-half + radius - radius * tan(PI / 4.0 * (1.0 - float(step) / steps)))
	var other := out.duplicate()
	other.reverse()
	return out + other.map(func(x: float) -> float: return -x)


## Spin a profile of (radius, height) points, listed from the bottom up.
func _lathe(points: Array, sides := 40) -> ArrayMesh:
	var curve := Curve2D.new()
	for index in points.size():
		var before: Vector2 = points[maxi(index - 1, 0)]
		var after: Vector2 = points[mini(index + 1, points.size() - 1)]
		var pull := (after - before) / 7.0
		curve.add_point(points[index], -pull, pull)
	curve.bake_interval = curve.get_baked_length() / 48.0
	var line := curve.get_baked_points()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in line.size():
		var along := (line[mini(index + 1, line.size() - 1)] - line[maxi(index - 1, 0)]).normalized()
		for side in sides + 1:
			var turn := TAU * side / sides
			tool.set_normal(Vector3(cos(turn) * along.y, -along.x, sin(turn) * along.y))
			tool.add_vertex(Vector3(cos(turn) * line[index].x, line[index].y, sin(turn) * line[index].x))
	for index in line.size() - 1:
		for side in sides:
			var a := index * (sides + 1) + side
			for corner: int in [a, a + 1, a + sides + 2, a, a + sides + 2, a + sides + 1]:
				tool.add_index(corner)
	return tool.commit()


## A rounded stick from one point to another.
func _limb(from: Vector3, to: Vector3, thick_from: float, thick_to: float, material: Material, parent: Node3D) -> void:
	var length := from.distance_to(to)
	var points := []
	for step in 7:
		var turn := -PI / 2.0 + PI / 2.0 * step / 6.0
		points.append(Vector2(cos(turn), sin(turn)) * thick_from)
	for step in 7:
		var turn := PI / 2.0 * step / 6.0
		points.append(Vector2(cos(turn), sin(turn)) * thick_to + Vector2(0, length))
	var up := (to - from).normalized()
	var side := up.cross(Vector3(0.13, 0.2, 0.97)).normalized()
	_put(_lathe(points, 24), Transform3D(Basis(side, up, side.cross(up)), from), material, parent)


func _ball(radius: float, at: Vector3, material: Material, parent: Node3D, squash := Vector3.ONE) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 40
	mesh.rings = 24
	_put(mesh, Transform3D(Basis.from_scale(squash), at), material, parent)


func _at(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))


func _holder(at: Vector3, turn: float, size := 1.0) -> Node3D:
	var node := Node3D.new()
	add_child(node)
	node.position = at
	node.rotation.y = turn
	node.scale = Vector3.ONE * size
	return node


# Things around the wall


## A carpenter with a 2x4 on one shoulder and a hammer in the other hand.
func _person(at: Vector3, turn: float, shirt: Color, hat: Color, skin: Color, head: float) -> void:
	var toon := style == "toon"
	var body := _holder(at, turn)
	_props.append(body)
	var cloth := _paint(shirt, 0.10, 0.04, 0.8, 0.0, 160.0)
	var jeans := _paint(Color("3d5a80") if toon else Color("4a5d73"), 0.10, 0.05, 0.85, 0.0, 160.0)
	var flesh := _paint(skin, 0.0, 0.0, 0.6)
	var boot := _paint(Color("7a4a2b"), 0.0, 0.04, 0.6)
	var leather := _paint(Color("a86a3a"), 0.05, 0.05, 0.6)
	var hard := _paint(hat, 0.0, 0.0, 0.3)
	var dark := _paint(Color("2b2320"), 0.0, 0.0, 0.35)
	for side: float in [-1.0, 1.0]:
		var step := side * 0.07
		_put(_block(Vector3(0.15, 0.11, 0.27), 0.05), _at(side * 0.115, 0.055, 0.045 + step), boot, body)
		_limb(Vector3(side * 0.115, 0.13, step), Vector3(side * 0.095, 0.60, 0), 0.078, 0.10, jeans, body)
	var trunk := [
		Vector2(0.0, 0.53), Vector2(0.15, 0.54), Vector2(0.195, 0.62), Vector2(0.20, 0.76), Vector2(0.205, 0.94),
		Vector2(0.18, 1.05), Vector2(0.10, 1.115), Vector2(0.0, 1.13)
	]
	_put(_lathe(trunk), Transform3D(Basis.from_scale(Vector3(1, 1, 0.82)), Vector3.ZERO), cloth, body)
	var belt := [Vector2(0.19, 0.60), Vector2(0.215, 0.61), Vector2(0.215, 0.66), Vector2(0.19, 0.67)]
	_put(_lathe(belt), Transform3D(Basis.from_scale(Vector3(1.0, 1, 0.86)), Vector3.ZERO), leather, body)
	_put(_block(Vector3(0.12, 0.15, 0.07), 0.025), _at(0.12, 0.57, 0.17), leather, body)
	_put(_block(Vector3(0.12, 0.15, 0.07), 0.025), _at(-0.12, 0.57, 0.17), leather, body)
	# Head, sized by style.
	var middle := Vector3(0, 1.10 + head * 0.92, 0.01)
	_ball(head, middle, flesh, body, Vector3(1, 1.04, 0.96))
	_ball(head * 0.16, middle + Vector3(0, -head * 0.08, head * 0.97), flesh, body)
	var dome := [
		Vector2(head * 1.42, 0.0), Vector2(head * 1.44, 0.012), Vector2(head * 1.12, head * 0.14),
		Vector2(head * 1.08, head * 0.42), Vector2(head * 0.86, head * 0.82), Vector2(head * 0.42, head * 1.04),
		Vector2(0.0, head * 1.08)
	]
	var tip := Transform3D(Basis(Vector3.RIGHT, -0.10), middle + Vector3(0, head * 0.36, 0))
	_put(_lathe(dome), tip, hard, body)
	_put(_block(Vector3(head * 0.3, head * 0.28, head * 1.5), head * 0.12), tip * _at(0, head * 0.98, 0), hard, body)
	for side: float in [-1.0, 1.0]:
		_ball(head * 0.2, middle + Vector3(side * head * 0.98, -head * 0.05, 0), flesh, body)
		var eye := middle + Vector3(side * head * 0.38, head * 0.06, head * 0.86)
		if toon:
			_ball(head * 0.25, eye, _shader("toon.gdshader", {"color": Color.WHITE}), body, Vector3(0.9, 1.25, 0.5))
			var pupil := _shader("toon.gdshader", {"color": Color("2a1a1a")})
			_ball(head * 0.13, eye + Vector3(-side * head * 0.03, 0, head * 0.1), pupil, body, Vector3(0.9, 1.25, 0.5))
		else:
			_ball(head * 0.085, eye + Vector3(0, 0, head * 0.05), dark, body, Vector3(0.9, 1.15, 0.5))
	var lips := _shader("toon.gdshader", {"color": Color("4a1c1c")}) if toon else dark
	if style != "real":
		for step in 21:
			var bend := lerpf(-0.95, 0.95, step / 20.0)
			var across := head * 0.30 * sin(bend)
			var lower := -head * (0.18 + 0.27 * cos(bend))
			var out := sqrt(maxf(0.0, head * head * 0.92 - across * across - lower * lower)) * 0.985
			_ball(head * (0.045 if toon else 0.032), middle + Vector3(across, lower, out), lips, body)
	# Arms: one steadies an upright 2x4, the other holds a hammer.
	var hand := 0.072 if toon else 0.058
	var glove := _paint(Color("fff3dc") if toon else Color("c9a56a"), 0.0, 0.03, 0.7)
	_limb(Vector3(-0.20, 1.0, 0), Vector3(-0.37, 0.87, 0.06), 0.066, 0.06, cloth, body)
	_limb(Vector3(-0.37, 0.87, 0.06), Vector3(-0.42, 1.03, 0.20), 0.052, 0.048, flesh, body)
	_ball(hand, Vector3(-0.42, 1.06, 0.215), glove, body)
	_limb(Vector3(0.20, 1.0, 0), Vector3(0.32, 0.80, 0.02), 0.066, 0.06, cloth, body)
	_limb(Vector3(0.32, 0.80, 0.02), Vector3(0.33, 0.68, 0.18), 0.052, 0.048, flesh, body)
	_ball(hand, Vector3(0.33, 0.66, 0.21), glove, body)
	var reach := Transform3D(Basis(Vector3.RIGHT, 0.75), Vector3(0.33, 0.62, 0.17))
	_hammer(reach, 1.15 if not toon else 1.5, body)
	var board := Transform3D(Basis(Vector3.BACK, 0.03), Vector3(-0.45, 0.80, 0.15))
	var made := _wood(Vector3(3.5, 62.0, 1.5) * INCH, board)
	made.reparent(body, false)


func _hammer(at: Transform3D, size: float, parent: Node3D) -> void:
	var node := Node3D.new()
	parent.add_child(node)
	node.transform = at.scaled_local(Vector3.ONE * size)
	var steel := _paint(Color("aab2b8"), 0.0, 0.04, 0.35, 0.55 if style != "toon" else 0.0)
	var grip := _paint(Color("d9482f"), 0.0, 0.0, 0.55)
	_limb(Vector3.ZERO, Vector3(0, 0.15, 0), 0.017, 0.015, grip, node)
	_limb(Vector3(0, 0.14, 0), Vector3(0, 0.30, 0), 0.011, 0.011, steel, node)
	_limb(Vector3(0, 0.31, 0.0), Vector3(0, 0.31, 0.06), 0.016, 0.018, steel, node)
	_limb(Vector3(0, 0.312, 0.0), Vector3(0, 0.285, -0.075), 0.015, 0.006, steel, node)


## A rolling tool chest, lid up, with the framing tools on top.
func _chest(at: Vector3, turn: float, size: float, tools: float) -> void:
	var box := _holder(at, turn, size)
	_props.append(box)
	var red := _paint({"model": Color("b8412f"), "real": Color("8e1b17"), "toon": Color("ee3f36")}[style], 0.0, 0.02, 0.38)
	var steel := _paint(Color("c5cbd0"), 0.0, 0.02, 0.35, 0.5 if style != "toon" else 0.0)
	var black := _paint(Color("2a2a2c"), 0.0, 0.0, 0.7)
	var soft := 0.012 if style == "real" else 0.03
	_put(_block(Vector3(0.74, 0.66, 0.42), soft), _at(0, 0.45, 0), red, box)
	for row: Array in [[0.70, 0.10], [0.575, 0.12], [0.43, 0.14], [0.255, 0.18]]:
		_put(_block(Vector3(0.68, row[1], 0.03), soft * 0.4), _at(0, row[0], 0.212), red, box)
		_put(_block(Vector3(0.50, 0.022, 0.03), 0.009), _at(0, row[0] + row[1] * 0.28, 0.238), steel, box)
	for x: float in [-0.29, 0.29]:
		for z: float in [-0.14, 0.14]:
			var wheel := [Vector2(0, -0.022), Vector2(0.055, -0.022), Vector2(0.06, 0.0), Vector2(0.055, 0.022), Vector2(0, 0.022)]
			var lying := Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(x, 0.06, z))
			_put(_lathe(wheel, 28), lying, black, box)
	_put(_block(Vector3(0.70, 0.012, 0.38), 0.004), _at(0, 0.787, 0), black, box)
	var lid := Transform3D(Basis(Vector3.RIGHT, -0.25), Vector3(0, 0.95, -0.24))
	_put(_block(Vector3(0.74, 0.34, 0.035), 0.015), lid, red, box)
	# On top: speed square leaning on the lid, level, tape measure, hammer.
	var blue := _paint(Color("2f7fb8"), 0.0, 0.0, 0.4)
	var yellow := _paint(Color("f0b429"), 0.0, 0.0, 0.4)
	var top := 0.80
	var prism := PrismMesh.new()
	prism.left_to_right = 0.0
	prism.size = Vector3(0.2, 0.2, 0.012) * tools
	var lean := Transform3D(Basis(Vector3.RIGHT, -0.22), Vector3(0.2, top + 0.1 * tools, -0.13))
	_put(prism, lean, blue if style != "toon" else _shader("toon.gdshader", {"color": Color("2f9fe8")}), box)
	var level_at := Transform3D(Basis(Vector3.UP, 0.05), Vector3(-0.02, top + 0.03 * tools, 0.13))
	_put(_block(Vector3(0.6, 0.055 * tools, 0.024 * tools), 0.006), level_at, yellow, box)
	var vial := _paint(Color("b9e24a"), 0.0, 0.0, 0.2)
	_put(_block(Vector3(0.06, 0.026, 0.026) * tools, 0.005), level_at * _at(0, 0.006, 0), vial, box)
	var tape := Vector3(0.075, 0.075, 0.045) * tools
	_put(_block(tape, 0.02), _at(0.03, top + tape.y / 2.0, -0.02), yellow, box)
	_put(_block(Vector3(0.045, 0.045, 0.05) * tools, 0.01), _at(0.03, top + tape.y / 2.0, -0.02), black, box)
	var down := Basis(Vector3.UP, 1.3) * Basis(Vector3.RIGHT, PI / 2.0) * Basis(Vector3.UP, PI / 2.0)
	_hammer(Transform3D(down, Vector3(-0.31, top + 0.03, 0.02)), tools, box)


## Two sawhorses with a few 2x4s waiting on them.
func _sawhorses(at: Vector3, turn: float) -> void:
	var spot := Transform3D(Basis(Vector3.UP, turn), at)
	for x: float in [-0.5, 0.5]:
		_wood(Vector3(3.5, 1.5, 26) * INCH, spot * _at(x, 0.62, 0))
		for z: float in [-0.25, 0.25]:
			for lean: float in [-0.25, 0.25]:
				var leg := Transform3D(Basis(Vector3.BACK, lean), Vector3(x + lean * 0.31, 0.31, z))
				_wood(Vector3(1.5, 24.5, 3.5) * INCH, spot * leg)
	for z: float in [-0.17, -0.05, 0.08]:
		_wood(Vector3(66, 1.5, 3.5) * INCH, spot * _at(z * 0.6, 0.66, z))
	_wood(Vector3(58, 1.5, 3.5) * INCH, spot * Transform3D(Basis(Vector3.UP, 0.06), Vector3(0.05, 0.70, -0.09)))


func _gravel(size: Vector3, at: Vector3) -> void:
	match style:
		"toon":
			_put(_block(size + Vector3(0, 0.03, 0), 0.05), Transform3D(Basis.IDENTITY, at), _paint(Color("a9b0c6")))
		"model":
			var card := _paint(Color("b5ada0"), 0.9, 0.16, 0.95, 0.0, 85.0)
			_put(_block(size, 0.03), Transform3D(Basis.IDENTITY, at), card)
		"real":
			var stones := {"kind": 3.0, "a": Color("9d978c"), "b": Color("6a6660")}
			_put(_block(size, 0.01), Transform3D(Basis.IDENTITY, at), _shader("ground.gdshader", stones))
			_pebbles(size, at)


func _batch(mesh: Mesh, spots: Array[Transform3D], material: Material, custom: Array[Color] = [], tint := false) -> MultiMeshInstance3D:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = not custom.is_empty() and not tint
	batch.use_colors = tint
	batch.mesh = mesh
	batch.instance_count = spots.size()
	for index in spots.size():
		batch.set_instance_transform(index, spots[index])
		if tint:
			batch.set_instance_color(index, custom[index])
		elif not custom.is_empty():
			batch.set_instance_custom_data(index, custom[index])
	var node := MultiMeshInstance3D.new()
	node.multimesh = batch
	node.material_override = material
	add_child(node)
	return node


func _pebbles(size: Vector3, at: Vector3) -> void:
	var stone := SphereMesh.new()
	stone.radius = 0.5
	stone.height = 1.0
	stone.radial_segments = 7
	stone.rings = 4
	var spots: Array[Transform3D] = []
	var tints: Array[Color] = []
	for index in 16000:
		var spread := Vector2(_rng.randf_range(-0.53, 0.53) * size.x, _rng.randf_range(-0.53, 0.53) * size.z)
		var turn := Basis.from_euler(Vector3(_rng.randf(), _rng.randf(), _rng.randf()) * TAU)
		var wide := _rng.randf_range(0.014, 0.036)
		var shape := turn.scaled_local(Vector3(wide, wide * 0.7, wide * _rng.randf_range(0.6, 1.0)))
		spots.append(Transform3D(shape, at + Vector3(spread.x, size.y / 2.0 + 0.002, spread.y)))
		tints.append(Color("5f5b54").lerp(Color("a39c8f"), _rng.randf()).darkened(_rng.randf() * 0.35))
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 0.95
	_batch(stone, spots, material, tints, true)


# The three worlds


func _sun(angles: Vector3, color: Color, energy: float, blur: float, shadow := true) -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = angles
	sun.light_color = color
	sun.light_energy = energy
	sun.shadow_enabled = shadow
	sun.shadow_blur = blur
	sun.shadow_bias = 0.03 if style != "toon" else 0.07
	sun.shadow_normal_bias = 2.0 if style != "toon" else 5.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 15.0
	add_child(sun)


func _world(sky: ShaderMaterial, ambient: float) -> Environment:
	var environment := Environment.new()
	var dome := Sky.new()
	dome.sky_material = sky
	environment.background_mode = Environment.BG_SKY
	environment.sky = dome
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = ambient
	environment.ssao_enabled = true
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	return environment


func _model_world() -> void:
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_ULTRA)
	RenderingServer.directional_shadow_atlas_set_size(4096, false)
	var cream := Color("a9b9bd")
	var sky := _shader("sky.gdshader", {"top": Color("7f9aa6"), "horizon": cream, "low": cream})
	var environment := _world(sky, 0.50)
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_white = 3.2
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.12
	environment.adjustment_saturation = 1.12
	_sun(Vector3(-46, 38, 0), Color("ffe0b4"), 1.0, 3.5)
	# The model's own baseboard, on a plain table.
	var flock := _shader("ground.gdshader", {"kind": 1.0, "a": Color("7f9a58"), "b": Color("5a7440")})
	_put(_block(Vector3(5.8, 0.24, 7.2), 0.03), _at(0.15, GROUND - 0.12, -2.05), flock)
	var table := PlaneMesh.new()
	table.size = Vector2(80, 80)
	var top := _shader("ground.gdshader", {"kind": 0.0, "a": Color("8d9a99")})
	_put(table, _at(0, GROUND - 0.24, 0), top)
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_light_color = cream
	environment.fog_depth_begin = 13.0
	environment.fog_depth_end = 24.0
	environment.fog_sky_affect = 0.0
	_model_fir(Vector3(-2.35, GROUND, -3.3), 1.15, Color("5f7f52"))
	_model_fir(Vector3(-1.35, GROUND, -4.6), 1.45, Color("6d8c5a"))
	_model_fir(Vector3(2.55, GROUND, -4.3), 1.3, Color("587a54"))
	_model_round(Vector3(1.35, GROUND, -4.7), 1.35, Color("9aa95c"))
	_model_round(Vector3(2.75, GROUND, -2.6), 0.85, Color("a9b066"))
	_person(Vector3(-1.62, GROUND, 0.92), -0.12, Color("3f7f8c"), Color("f2b92f"), Color("b98560"), 0.165)
	_chest(Vector3(1.30, GROUND + 0.01, 0.95), -0.42, 1.0, 1.35)
	_sawhorses(Vector3(2.35, GROUND, -0.55), 1.35)


func _model_fir(at: Vector3, size: float, color: Color) -> void:
	var tree := _holder(at, _rng.randf() * TAU, size)
	var foam := _paint(color, 0.55, 0.14, 0.95, 0.0, 38.0)
	_limb(Vector3(0, -0.02, 0), Vector3(0, 0.6, 0), 0.055, 0.05, _paint(Color("9a6b43"), 0.0, 0.05), tree)
	for index in 4:
		var wide := 0.56 - index * 0.11
		var y := 0.42 + index * 0.40
		var skirt := [
			Vector2(0.03, y + 0.05), Vector2(wide * 0.8, y - 0.01), Vector2(wide, y + 0.05), Vector2(wide * 0.86, y + 0.15),
			Vector2(wide * 0.45, y + 0.40), Vector2(0.05, y + 0.62), Vector2(0.0, y + 0.64)
		]
		_put(_lathe(skirt), Transform3D.IDENTITY, foam, tree)


func _model_round(at: Vector3, size: float, color: Color) -> void:
	var tree := _holder(at, _rng.randf() * TAU, size)
	var foam := _paint(color, 0.6, 0.14, 0.95, 0.0, 34.0)
	_limb(Vector3(0, -0.02, 0), Vector3(0, 0.95, 0), 0.05, 0.035, _paint(Color("9a6b43"), 0.0, 0.05), tree)
	for puff: Array in [[0, 1.35, 0, 0.44], [0.27, 1.17, 0.1, 0.30], [-0.27, 1.2, 0.08, 0.31], [0.05, 1.15, -0.28, 0.3], [0.08, 1.66, 0.02, 0.28]]:
		_ball(puff[3], Vector3(puff[0], puff[1], puff[2]), foam, tree)


func _real_world() -> void:
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
	RenderingServer.directional_shadow_atlas_set_size(8192, false)
	var sky := _shader(
		"sky.gdshader",
		{"top": Color("5f8fc0"), "horizon": Color("cfdbe2"), "low": Color("6c705a"), "clouds": 1.0}
	)
	var environment := _world(sky, 0.7)
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.tonemap_white = 4.0
	environment.tonemap_exposure = 1.0
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_light_color = Color("b9c6c9")
	environment.fog_depth_begin = 14.0
	environment.fog_depth_end = 110.0
	environment.fog_sky_affect = 0.0
	_sun(Vector3(-40, 38, 0), Color("fff0d8"), 1.6, 1.0)
	var lawn := PlaneMesh.new()
	lawn.size = Vector2(300, 300)
	var soil := {"kind": 2.0, "a": Color("4a5424"), "b": Color("38421c")}
	_put(lawn, _at(0, GROUND, 0), _shader("ground.gdshader", soil))
	_lawn_blades()
	for spot: Array in [
		[-3.4, -7.5, 5.6], [3.0, -9.0, 6.6], [6.4, -8.0, 5.4], [-6.5, -11, 7.4], [0.2, -14, 7.8], [-2.8, -17, 8.5],
		[5.2, -16, 8.0], [9.5, -13, 7.0], [-10, -17, 8.8], [2.4, -22, 9.5], [8.5, -23, 9.4], [-6, -24, 9.8],
		[13.5, -20, 8.8], [-13, -26, 10.0], [17, -28, 10.4], [-1, -30, 10.5], [5, -33, 11.0], [12, -34, 11.0], [8, -38, 12.0], [15, -40, 12.0], [20, -36, 11.0], [25, -42, 12.0], [21, -46, 13.0], [11, -45, 12.5], [30, -40, 12.0], [17, -21, 7.0]
	]:
		_real_fir(Vector3(spot[0], GROUND, spot[1]), spot[2])
	_chest(Vector3(1.30, GROUND + 0.01, 0.95), -0.42, 1.0, 1.0)
	_sawhorses(Vector3(2.35, GROUND, -0.55), 1.35)


func _lawn_blades() -> void:
	var blade := SurfaceTool.new()
	blade.begin(Mesh.PRIMITIVE_TRIANGLES)
	for corner: Array in [[-0.5, 0, 0], [0.5, 0, 0], [0.32, 0.6, 0.15], [-0.5, 0, 0], [0.32, 0.6, 0.15], [-0.32, 0.6, 0.15], [-0.32, 0.6, 0.15], [0.32, 0.6, 0.15], [0, 1, 0.5]]:
		blade.set_normal(Vector3.UP)
		blade.set_uv(Vector2(0, corner[1]))
		blade.add_vertex(Vector3(corner[0], corner[1], corner[2]))
	var spots: Array[Transform3D] = []
	while spots.size() < 170000:
		# Thick near the camera, thinner far away.
		var far := pow(_rng.randf(), 1.7)
		var z := 3.4 - far * 15.0
		var x := _rng.randf_range(-1.0, 1.0) * (2.6 + far * 7.0) - 0.4
		if absf(x) < 1.74 and z < 0.57 and z > -2.7:
			continue
		var tall := _rng.randf_range(0.035, 0.085)
		var turn := Basis(Vector3.UP, _rng.randf() * TAU) * Basis(Vector3.RIGHT, _rng.randf_range(-0.2, 0.7))
		spots.append(Transform3D(turn.scaled_local(Vector3(0.007 + far * 0.012, tall, tall)), Vector3(x, GROUND, z)))
	var node := _batch(blade.commit(), spots, _shader("grass.gdshader", {}))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _real_fir(at: Vector3, tall: float) -> void:
	var picture := ImageTexture.create_from_image(_mipped("branch.png"))
	var bark := _shader("cloth.gdshader", {"color": Color("4d3d30"), "bump": 1.0, "mottle": 0.3, "rough": 1.0, "bump_size": 30.0})
	var trunk := CylinderMesh.new()
	trunk.bottom_radius = tall * 0.022
	trunk.top_radius = 0.01
	trunk.height = tall
	_put(trunk, Transform3D(Basis.IDENTITY, at + Vector3(0, tall / 2.0, 0)), bark)
	var card := QuadMesh.new()
	card.size = Vector2(0.55, 1.0)
	card.center_offset = Vector3(0, 0.5, 0)
	var spots: Array[Transform3D] = []
	var lights: Array[Color] = []
	for index in 1100:
		var up := pow(_rng.randf(), 1.25)
		var angle := index * 2.39996
		var way := Vector3(cos(angle), 0, sin(angle))
		var length := (tall * 0.24 * (1.0 - up) + 0.14) * _rng.randf_range(0.7, 1.15)
		var tip := (way + Vector3.UP * lerpf(-0.35, 0.5, up) + Vector3(_rng.randfn(), _rng.randfn(), _rng.randfn()) * 0.10).normalized()
		var side := tip.cross(Vector3.UP).normalized()
		var turn := Basis(side, tip, side.cross(tip)) * Basis(Vector3.UP, _rng.randf_range(-0.7, 0.7))
		var y := tall * (0.10 + 0.90 * up)
		spots.append(Transform3D(turn.scaled_local(Vector3.ONE * length), at + Vector3(0, y, 0)))
		var normal := (way + Vector3.UP * 0.55).normalized()
		lights.append(Color(normal.x, normal.y, normal.z))
	_batch(card, spots, _shader("leaf.gdshader", {"card": picture}), lights)


func _mipped(file: String) -> Image:
	var picture := Image.load_from_file(ProjectSettings.globalize_path(HERE + file))
	picture.generate_mipmaps()
	return picture


func _toon_world() -> void:
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW)
	RenderingServer.directional_shadow_atlas_set_size(8192, false)
	var sky := _shader("sky.gdshader", {"top": Color("35a7f0"), "horizon": Color("b8ecff"), "low": Color("8fd65a")})
	var environment := _world(sky, 0.0)
	environment.ssao_enabled = false
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("a9b4e8")
	environment.ambient_light_energy = 0.47
	_sun(Vector3(-46, 38, 0), Color("ffedc4"), 0.56, 0.4)
	var lawn := PlaneMesh.new()
	lawn.size = Vector2(400, 400)
	_put(lawn, _at(0, GROUND, 0), _shader("toon.gdshader", {"color": Color("74bd45")}))
	for hill: Array in [[-9, -24, 9, Color("63bd4a")], [7, -28, 11, Color("55ad4c")], [22, -30, 10, Color("63bd4a")], [-24, -30, 11, Color("55ad4c")]]:
		_ball(hill[2], Vector3(hill[0], GROUND - hill[2] * 0.55, hill[1]), _shader("toon.gdshader", {"color": hill[3]}), self)
	for cloud: Vector3 in [Vector3(-7.5, 8.2, -30), Vector3(8, 10.2, -32), Vector3(1.5, 13.0, -34)]:
		for puff: Array in [[0, 0, 1.5], [1.6, -0.3, 1.1], [-1.6, -0.35, 1.15], [0.7, 0.7, 1.1]]:
			var white := StandardMaterial3D.new()
			white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_ball(puff[2], cloud + Vector3(puff[0], puff[1], 0), white, self, Vector3(1.15, 0.85, 0.3))
	_toon_tree(Vector3(-3.1, GROUND, -4.2), 1.5, Color("3fae49"))
	_toon_tree(Vector3(2.9, GROUND, -5.0), 1.8, Color("4dbb4a"))
	_toon_tree(Vector3(-0.8, GROUND, -7.0), 2.0, Color("37a04a"))
	_toon_tree(Vector3(5.2, GROUND, -7.5), 2.0, Color("3fae49"))
	for index in 60:
		var spot := Vector3(_rng.randf_range(-3.5, 3.5), GROUND, _rng.randf_range(-3.5, 2.4))
		if absf(spot.x) < 1.95 and spot.z < 0.75:
			continue
		for lean: float in [-0.4, 0.0, 0.4]:
			var tuft := _shader("toon.gdshader", {"color": Color("5cb53a")})
			_limb(spot, spot + Vector3(lean * 0.12, 0.09, 0), 0.012, 0.003, tuft, self)
	_person(Vector3(-1.62, GROUND, 0.92), -0.12, Color("ff7a2f"), Color("ffd21f"), Color("c98a5e"), 0.205)
	_chest(Vector3(1.30, GROUND + 0.01, 0.95), -0.42, 1.0, 1.75)
	_sawhorses(Vector3(2.35, GROUND, -0.55), 1.35)


func _toon_tree(at: Vector3, size: float, color: Color) -> void:
	var tree := _holder(at, _rng.randf() * TAU, size)
	_limb(Vector3(0, -0.02, 0), Vector3(0, 0.95, 0), 0.10, 0.06, _paint(Color("a5642f")), tree)
	# One dark shell behind all the puffs, so only the outer edge gets a line.
	for puff: Array in [[0, 1.4, 0, 0.55], [0.38, 1.15, 0.1, 0.38], [-0.38, 1.18, 0.08, 0.4], [0.05, 1.12, 0.33, 0.36], [0.05, 1.15, -0.35, 0.38]]:
		_ball(puff[3], Vector3(puff[0], puff[1], puff[2]), _paint(color), tree)
