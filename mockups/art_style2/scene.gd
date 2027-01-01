extends "res://mockups/art_style/style_scene.gd"
## Round two: two realistic looks (day, night) and two creative ones (blueprint, watercolor).

const KIT := "res://mockups/art_style2/"
const BLUE := Color("123a6b")
const CHALK := Color(0.82, 0.92, 1.0)
const IRON := Color("5a5452")

var _trees := {}
var _stick_batch: Array[Transform3D] = []
var _note_batch: Array[Transform3D] = []


func dress() -> void:
	super.dress()
	for ghost: ShaderMaterial in _ghost:
		if _real():
			ghost.shader = load(KIT + "lumber_ghost.gdshader")
			ghost.set_shader_parameter("ghost", 1.0)
		elif style == "ink":
			ghost.shader = load(HERE + "wood_ghost.gdshader")
			ghost.set_shader_parameter("light_wood", Color("f3e6cf"))
			ghost.set_shader_parameter("tint", Color("f4f1ea"))
		else:
			ghost.set_shader_parameter("tint", Color("4d79b0"))
	match style:
		"day":
			_day()
		"night":
			_night()
		"blueprint":
			_blueprint()
		"ink":
			_ink()
	if not _stick_batch.is_empty():
		_flush_sticks()


func look(view: String) -> void:
	super.look(view)
	match view:
		"hero":
			_aim(Vector3(0.10, 1.10, -0.4), -25.0, 7.5 if _real() else 12.0, 7.9, 35.0)
		"weight":
			_aim(Vector3(0.0, 1.30, 0.0), -20.0, 7.0, 6.4, 30.0)
	if style == "ink":
		for label in wall.weight.get_children():
			if label is Label3D:
				label.modulate = Color("b5401a")
				label.outline_modulate = Color(1, 0.98, 0.94)


func _real() -> bool:
	return style == "day" or style == "night"


func _edge(size: Vector3) -> float:
	return minf(0.0028, minf(size.x, minf(size.y, size.z)) * 0.42)


func _paint(color: Color, bump := 0.0, mottle := 0.0, rough := 0.7, metal := 0.0, grain := 60.0) -> ShaderMaterial:
	if style == "ink":
		return _shader("../art_style2/wash.gdshader", {"color": color})
	if style == "blueprint":
		return _shader("cloth.gdshader", {"color": color, "rough": rough})
	return super._paint(color, bump, mottle, rough, metal, grain)


func _wood(size: Vector3, at: Transform3D, kind := "stud") -> MeshInstance3D:
	_count += 1
	if style == "blueprint" and (kind == "treated" or not _is_built(at.origin)):
		kind = "drawn"
	var axis := size.max_axis_index()
	var values := {"axis": float(axis), "seed": fmod(_count * 0.6180339, 1.0) * 10.0, "size": size}
	match style:
		"ink":
			var hue := Color("e9c48c")
			if kind == "treated":
				hue = Color("b9a27c")
			elif kind == "ply":
				hue = Color("f0dcb4")
			values.merge({"color": hue, "grainy": 0.45, "ring_size": 0.014})
			_sticks(size, at, 0.0034, 0.022)
			return _put(_block(size, 0.001, 1), at, _shader("../art_style2/wash.gdshader", values))
		"blueprint":
			if kind == "drawn":
				_sticks(size, at, 0.0062, 0.030)
				var fill := StandardMaterial3D.new()
				fill.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				fill.albedo_color = BLUE.lightened(0.045)
				var made := _put(_block(size, 0.001, 1), at, fill)
				made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				return made
	values.merge(
		{
			"light_wood": Color("dcbb88"), "dark_wood": Color("a87442"), "ring_size": 0.0056, "contrast": 0.50,
			"fibre": 0.30, "knots": 0.42, "weather": 0.28, "rough": 0.72
		}
	)
	if kind == "treated":
		values.merge({"light_wood": Color("8f8258"), "dark_wood": Color("5e5636"), "weather": 0.8}, true)
	elif kind == "ply":
		values["osb"] = 1.0
	var body := _put(_block(size, _edge(size)), at, _shader("../art_style2/lumber_real.gdshader", values))
	return body


## In the blueprint only the floor and the front wall are built. The rest is still a drawing.
func _is_built(at: Vector3) -> bool:
	return at.y < -0.0 or (absf(at.z) < 0.08 and at.y < 2.5)


func _gravel(size: Vector3, at: Vector3) -> void:
	match style:
		"day", "night":
			var stones := {"kind": 3.0, "a": Color("7f786c"), "b": Color("514c45")}
			_put(_block(size, 0.01), Transform3D(Basis.IDENTITY, at), _shader("ground.gdshader", stones))
			_pebbles(size, at)
			_pebbles(size * Vector3(1.04, 1, 1.04), at + Vector3(0.02, 0.006, 0.02))
		"ink":
			var wash := {"color": Color("d8d6cd")}
			_put(_block(size, 0.004), Transform3D(Basis.IDENTITY, at), _shader("../art_style2/wash.gdshader", wash))
		"blueprint":
			_sticks(size, Transform3D(Basis.IDENTITY, at), 0.005, 0.0)


func _window_piece(node: MeshInstance3D) -> void:
	var size: Vector3 = node.mesh.size
	if size.z >= 0.01:
		var white := _paint(Color("e9e8e3") if _real() else Color("fbfaf6"), 0.0, 0.0, 0.4)
		_put(_block(size, 0.0015), node.global_transform, white)
		if style == "ink":
			_sticks(size, node.global_transform, 0.0034, 0.010)
		return
	var pane := StandardMaterial3D.new()
	pane.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pane.roughness = 0.02
	pane.metallic_specular = 0.9
	pane.albedo_color = Color(0.30, 0.36, 0.36, 0.16)
	if style == "ink":
		pane.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pane.albedo_color = Color(0.58, 0.76, 0.86, 0.42)
	elif style == "blueprint":
		pane.albedo_color = Color(0.6, 0.8, 1.0, 0.16)
	_put(_block(size, 0.001), node.global_transform, pane).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# Line drawing


## The twelve edges of a box, running slightly past each corner the way a drafter's lines do.
func _sticks(size: Vector3, at: Transform3D, thick: float, past: float) -> void:
	for axis in 3:
		for a: float in [-0.5, 0.5]:
			for b: float in [-0.5, 0.5]:
				var middle := Vector3.ZERO
				middle[(axis + 1) % 3] = a * size[(axis + 1) % 3]
				middle[(axis + 2) % 3] = b * size[(axis + 2) % 3]
				var stick := Vector3.ONE * thick * _rng.randf_range(0.7, 1.15)
				var over := past * (_rng.randf_range(0.2, 1.0) if size[axis] > 0.2 else 0.0)
				stick[axis] = size[axis] + over * 2.0
				_stick_batch.append(at * Transform3D(Basis.from_scale(stick), middle))


func _line(from: Vector3, to: Vector3, thick := 0.006) -> void:
	var up := Vector3.UP if absf((to - from).normalized().y) < 0.9 else Vector3.RIGHT
	var basis := Basis.looking_at(to - from, up).scaled_local(Vector3(thick, thick, from.distance_to(to)))
	_note_batch.append(Transform3D(basis, (from + to) / 2.0))


func _flush_sticks() -> void:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = IRON if style == "ink" else CHALK
	material.disable_fog = true
	var box := BoxMesh.new()
	_batch(box, _stick_batch, material).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not _note_batch.is_empty():
		var notes := _batch(box, _note_batch, material)
		notes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_props.append(notes)


func _words(text: String, at: Vector3, size := 0.16, turn := Vector3.ZERO) -> void:
	var label := Label3D.new()
	var font := FontFile.new()
	font.load_dynamic_font(ProjectSettings.globalize_path(KIT + "assets/ArchitectsDaughter.ttf"))
	label.font = font
	label.text = text
	label.font_size = 128
	label.pixel_size = size / 128.0
	label.modulate = CHALK if style == "blueprint" else IRON
	label.outline_size = 0
	label.position = at
	label.rotation = turn
	label.double_sided = true
	label.render_priority = 8
	add_child(label)
	_props.append(label)


## A dimension line with a slash at each end.
func _dimension(from: Vector3, to: Vector3, text: String, lift: Vector3, turn := Vector3.ZERO) -> void:
	_line(from, to, 0.005)
	for end: Vector3 in [from, to]:
		_line(end + Vector3(-0.035, -0.035, 0), end + Vector3(0.035, 0.035, 0), 0.008)
	_words(text, (from + to) / 2.0 + lift, 0.17, turn)


# Trees and people


func _picture(file: String) -> ImageTexture:
	var image := Image.load_from_file(ProjectSettings.globalize_path(KIT + "assets/" + file))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


func _tree_meshes(kind: String) -> Array:
	if _trees.has(kind):
		return _trees[kind]
	var file := FileAccess.open(ProjectSettings.globalize_path(KIT + "assets/%s.tree" % kind), FileAccess.READ)
	var counts := [file.get_32(), file.get_32(), file.get_32(), file.get_32()]
	var meshes := []
	for part in 2:
		var points: int = counts[part * 2]
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _vectors(file.get_buffer(points * 12).to_float32_array())
		arrays[Mesh.ARRAY_NORMAL] = _vectors(file.get_buffer(points * 12).to_float32_array())
		var flat := file.get_buffer(points * 8).to_float32_array()
		var uvs := PackedVector2Array()
		for index in points:
			uvs.append(Vector2(flat[index * 2], 1.0 - flat[index * 2 + 1]))
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		var order := file.get_buffer(counts[part * 2 + 1] * 4).to_int32_array()
		# Godot winds triangles the other way round.
		for index in range(0, order.size(), 3):
			var keep := order[index + 1]
			order[index + 1] = order[index + 2]
			order[index + 2] = keep
		arrays[Mesh.ARRAY_INDEX] = order
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		meshes.append(mesh)
	_trees[kind] = meshes
	return meshes


func _vectors(flat: PackedFloat32Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for index in flat.size() / 3:
		out.append(Vector3(flat[index * 3], flat[index * 3 + 1], flat[index * 3 + 2]))
	return out


func _tree(kind: String, at: Vector3, tall: float, tint := Color.WHITE) -> void:
	var meshes := _tree_meshes(kind)
	var box: AABB = meshes[0].get_aabb().merge(meshes[1].get_aabb())
	var size := tall / box.end.y
	var spot := Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled_local(Vector3.ONE * size), at)
	var pine := kind.begins_with("pine")
	var bark: Material
	var leaf := {
		"card": _picture("pine_leaf.png" if pine else ("oak_leaf.png" if kind.begins_with("oak") else "ash.png")),
		"middle": Vector3(0, box.end.y * (0.3 if pine else 0.55), 0),
		"tint": tint,
	}
	if style == "ink":
		bark = _shader("../art_style2/wash.gdshader", {"color": Color("a08a76")})
		leaf["flat_wash"] = 1.0
	elif style == "blueprint":
		var chalk := StandardMaterial3D.new()
		chalk.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		chalk.albedo_color = tint
		chalk.disable_fog = true
		bark = chalk
	else:
		var real := StandardMaterial3D.new()
		real.albedo_texture = _picture("bark_pine.jpg" if pine else "bark_oak.jpg")
		real.roughness = 1.0
		bark = real
	_put(meshes[0], spot, bark)
	if style != "blueprint":
		_put(meshes[1], spot, _shader("../art_style2/leaf2.gdshader", leaf))


## A plain standing figure, for scale.
func _figure(at: Vector3, turn: float, material: Material) -> void:
	var body := _holder(at, turn)
	_props.append(body)
	for side: float in [-1.0, 1.0]:
		_limb(Vector3(side * 0.10, 0.04, side * 0.06), Vector3(side * 0.09, 0.48, side * 0.02), 0.045, 0.06, material, body)
		_limb(Vector3(side * 0.09, 0.48, side * 0.02), Vector3(side * 0.085, 0.90, 0), 0.06, 0.085, material, body)
		_limb(Vector3(side * 0.10, 0.035, side * 0.06), Vector3(side * 0.12, 0.03, side * 0.06 + 0.15), 0.04, 0.03, material, body)
	var trunk := [
		Vector2(0.0, 0.84), Vector2(0.15, 0.88), Vector2(0.155, 1.0), Vector2(0.15, 1.12), Vector2(0.185, 1.32),
		Vector2(0.19, 1.42), Vector2(0.11, 1.49), Vector2(0.055, 1.53), Vector2(0.05, 1.60), Vector2(0.0, 1.61)
	]
	_put(_lathe(trunk), Transform3D(Basis.from_scale(Vector3(1, 1, 0.62)), Vector3.ZERO), material, body)
	_ball(0.098, Vector3(0, 1.67, 0.015), material, body, Vector3(0.86, 1.18, 1.0))
	var hat := [Vector2(0.15, 1.715), Vector2(0.118, 1.73), Vector2(0.112, 1.80), Vector2(0.06, 1.85), Vector2(0.0, 1.86)]
	_put(_lathe(hat), Transform3D(Basis.from_scale(Vector3(0.92, 1, 1.05)), Vector3(0, 0, 0.01)), material, body)
	# One hand on the hip, the other holding a rolled-up plan.
	_limb(Vector3(-0.18, 1.40, 0), Vector3(-0.36, 1.17, -0.03), 0.055, 0.045, material, body)
	_limb(Vector3(-0.36, 1.17, -0.03), Vector3(-0.17, 1.00, 0.06), 0.042, 0.035, material, body)
	_limb(Vector3(0.18, 1.40, 0), Vector3(0.25, 1.12, 0.02), 0.055, 0.045, material, body)
	_limb(Vector3(0.25, 1.12, 0.02), Vector3(0.24, 0.94, 0.16), 0.042, 0.035, material, body)
	_limb(Vector3(0.24, 0.90, 0.02), Vector3(0.24, 0.98, 0.42), 0.032, 0.032, material, body)


# Real job site


func _pile(at: Vector3, turn: float) -> void:
	var spot := Transform3D(Basis(Vector3.UP, turn), at)
	for z: float in [-0.75, 0.75]:
		_wood(Vector3(0.62, 0.038, 0.089), spot * _at(0, 0.02, z), "treated")
	for layer in 5:
		for index in (6 if layer < 4 else 4):
			var nudge := Vector3(_rng.randf_range(-0.004, 0.004), 0, _rng.randf_range(-0.035, 0.035))
			var x := -0.245 + index * 0.093 + (0.05 if layer == 4 else 0.0)
			var place := Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.012, 0.012)), Vector3(x, 0.058 + layer * 0.039, 0) + nudge)
			_wood(Vector3(0.089, 0.038, 2.2), spot * place)


func _bucket(at: Vector3) -> void:
	var body := _holder(at, 0.4)
	var orange := _paint(Color("c4501a"), 0.0, 0.05, 0.45)
	var wall_line := [Vector2(0.0, 0.0), Vector2(0.125, 0.0), Vector2(0.13, 0.01), Vector2(0.148, 0.34), Vector2(0.155, 0.345), Vector2(0.155, 0.37), Vector2(0.145, 0.37), Vector2(0.142, 0.33), Vector2(0.0, 0.30)]
	_put(_lathe(wall_line), Transform3D.IDENTITY, orange, body)


func _real_site() -> void:
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_ULTRA)
	RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
	RenderingServer.directional_shadow_atlas_set_size(8192, false)
	var lawn := PlaneMesh.new()
	lawn.size = Vector2(300, 300)
	var soil := {"dirt": _picture("dirt_color.jpg"), "turf": _picture("grass.jpg")}
	_put(lawn, _at(0, GROUND, 0), _shader("../art_style2/soil.gdshader", soil))
	_meadow()
	_pile(Vector3(1.95, GROUND, 0.35), 0.16)
	_sawhorses(Vector3(-2.45, GROUND, -1.0), 1.25)
	_bucket(Vector3(1.42, GROUND, 1.25))
	for index in 9:
		var spot := Vector3(_rng.randf_range(-1.6, 1.5), GROUND + 0.055, _rng.randf_range(0.35, 1.5))
		var long := _rng.randf_range(0.10, 0.30)
		_wood(Vector3(long, 0.038, 0.089), Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), spot))
	# Nail heads along the front rim.
	var nail := CylinderMesh.new()
	nail.top_radius = 0.0045
	nail.bottom_radius = 0.0045
	nail.height = 0.002
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("55524e")
	steel.metallic = 0.7
	steel.roughness = 0.45
	var nails: Array[Transform3D] = []
	var flat := Basis(Vector3.RIGHT, PI / 2.0)
	for x in range(-48, 49, 16):
		for y: float in [-1.9, -3.5, -5.1]:
			nails.append(Transform3D(flat, Vector3(x + _rng.randf_range(-0.3, 0.3), y, 3.96) * INCH))
	_batch(nail, nails, steel)
	for spot: Array in [
		["oak1", -4.6, -7.0, 6.0], ["ash1", 4.9, -9.0, 7.2], ["pine1", -8.0, -12.0, 9.5], ["oak2", 1.0, -14.0, 9.0],
		["pine2", 9.5, -14.0, 11.0], ["pine1", -2.6, -18.0, 11.5], ["oak1", 6.0, -20.0, 9.5], ["ash1", -12.0, -20.0, 10.0],
		["pine2", 3.6, -26.0, 13.0], ["oak2", 13.0, -25.0, 12.0], ["pine1", 18.0, -30.0, 14.0], ["oak2", -7.0, -30.0, 13.0],
		["ash1", 9.0, -34.0, 13.0], ["pine2", 24.0, -36.0, 15.0], ["oak1", 15.0, -40.0, 14.0], ["pine1", 1.0, -40.0, 15.0],
		["pine1", 7.5, -25.0, 11.0], ["pine2", 12.0, -33.0, 14.0], ["oak2", 19.0, -38.0, 13.0], ["pine1", 23.0, -44.0, 15.0],
		["pine2", 29.0, -48.0, 16.0], ["ash1", 34.0, -50.0, 15.0], ["pine2", 17.0, -47.0, 15.0], ["pine1", -3.0, -36.0, 14.0]
	]:
		_tree(spot[0], Vector3(spot[1], GROUND, spot[2]), spot[3], Color(0.56, 0.60, 0.48))
	for spot: Array in [["bush1", 3.4, -4.6, 1.3], ["bush1", -5.6, -5.2, 1.5], ["bush1", 7.0, -7.0, 1.7], ["bush1", -2.4, -8.2, 1.4]]:
		_tree(spot[0], Vector3(spot[1], GROUND - 0.1, spot[2]), spot[3], Color(0.55, 0.58, 0.44))
	var lens := QuadMesh.new()
	var glass := _shader("../art_style2/lens.gdshader", {})
	glass.render_priority = -100
	var pane := _put(lens, Transform3D.IDENTITY, glass)
	pane.extra_cull_margin = 16384.0
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _meadow() -> void:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.55
	var spots: Array[Transform3D] = []
	var blade := SurfaceTool.new()
	blade.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := [[0.0, 0.5, 0.0], [0.4, 0.42, 0.10], [0.75, 0.25, 0.34], [1.0, 0.0, 0.62]]
	for row in 3:
		var a: Array = rows[row]
		var b: Array = rows[row + 1]
		for corner: Array in [[-a[1], a[0], a[2]], [a[1], a[0], a[2]], [b[1], b[0], b[2]], [-a[1], a[0], a[2]], [b[1], b[0], b[2]], [-b[1], b[0], b[2]]]:
			blade.set_normal(Vector3(corner[0] * 0.8, 0.5, 0.8).normalized())
			blade.set_uv(Vector2(0.5, corner[1]))
			blade.add_vertex(Vector3(corner[0], corner[1], corner[2]))
	var tries := 0
	while spots.size() < 150000 and tries < 600000:
		tries += 1
		var far := pow(_rng.randf(), 1.6)
		var z := 3.6 - far * 17.0
		var x := _rng.randf_range(-1.0, 1.0) * (2.8 + far * 9.0) - 0.3
		if absf(x) < 1.78 and z < 0.62 and z > -2.75:
			continue
		# Worn to bare soil near the work, thick further out.
		var worn := Vector2((x - 0.3) * 0.9, z + 0.4).length() + noise.get_noise_2d(x, z) * 2.6
		if _rng.randf() > smoothstep(1.3, 4.2, worn) + 0.03:
			continue
		var tall := _rng.randf_range(0.05, 0.12) * (0.7 + smoothstep(2.0, 5.0, worn) * 0.9)
		var turn := Basis(Vector3.UP, _rng.randf() * TAU) * Basis(Vector3.RIGHT, _rng.randf_range(-0.25, 0.5))
		if _rng.randf() > 1.1 - far:
			continue
		spots.append(Transform3D(turn.scaled_local(Vector3(0.0055 + far * 0.010, tall, tall)), Vector3(x, GROUND, z)))
	var node := _batch(blade.commit(), spots, _shader("../art_style2/grass2.gdshader", {}))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _real_air(environment: Environment, color: Color, begin: float, end: float) -> void:
	environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_light_color = color
	environment.fog_depth_begin = begin
	environment.fog_depth_end = end
	# Shading in corners is added after the lens blur, where it speckles distant leaves.
	environment.ssao_enabled = false
	environment.glow_enabled = true
	environment.glow_intensity = 0.5


func _day() -> void:
	_real_site()
	var sky := _shader(
		"sky.gdshader",
		{"top": Color("4f7db3"), "horizon": Color("dfe3da"), "low": Color("7d7a62"), "clouds": 1.0}
	)
	var environment := _world(sky, 1.0)
	environment.ambient_light_energy = 0.75
	_real_air(environment, Color("ccd2cb"), 13.0, 90.0)
	environment.fog_sky_affect = 0.0
	environment.tonemap_exposure = 1.15
	_sun(Vector3(-23, 66, 0), Color("ffd6a2"), 3.0, 1.4)


func _night() -> void:
	_real_site()
	var sky := _shader("sky.gdshader", {"top": Color("060b18"), "horizon": Color("1b2a44"), "low": Color("0a0f16")})
	var environment := _world(sky, 1.0)
	environment.ambient_light_energy = 1.1
	_real_air(environment, Color("16233a"), 7.0, 60.0)
	environment.fog_sky_affect = 0.0
	environment.tonemap_exposure = 1.15
	environment.glow_intensity = 0.35
	environment.glow_hdr_threshold = 1.6
	_sun(Vector3(-35, 150, 0), Color("7f9fd8"), 0.55, 2.0)
	_lamp(Vector3(2.35, GROUND, 2.3), Vector3(0.0, 1.3, -0.4))
	var bulb := StandardMaterial3D.new()
	bulb.emission_enabled = true
	bulb.emission = Color("ffc37a")
	bulb.emission_energy_multiplier = 9.0
	var cord := _paint(Color("161616"), 0.0, 0.0, 0.8)
	for spot: Vector3 in [Vector3(-0.6, 1.86, -0.75), Vector3(0.55, 1.80, -1.25)]:
		_limb(spot + Vector3(0, 0.05, 0), spot + Vector3(0, 0.42, 0), 0.006, 0.006, cord, self)
		_limb(spot + Vector3(0, 0.04, 0), spot + Vector3(0, 0.09, 0), 0.02, 0.018, cord, self)
		_ball(0.034, spot, bulb, self)
		get_child(get_child_count() - 1).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var glow := OmniLight3D.new()
		glow.position = spot
		glow.light_color = Color("ffb668")
		glow.light_energy = 1.5
		glow.omni_range = 9.0
		glow.omni_attenuation = 1.3
		glow.shadow_enabled = true
		glow.shadow_blur = 1.5
		add_child(glow)


## A work light on a stand, off to the right, aimed at the wall.
func _lamp(at: Vector3, target: Vector3) -> void:
	var spot := SpotLight3D.new()
	add_child(spot)
	spot.look_at_from_position(at + Vector3(0, 2.1, 0), target)
	spot.light_color = Color("fff0d6")
	spot.light_energy = 8.0
	spot.spot_range = 16.0
	spot.spot_angle = 48.0
	spot.spot_attenuation = 1.1
	spot.shadow_enabled = true
	spot.shadow_blur = 1.2


# Blueprint


func _blueprint() -> void:
	var environment := _world(null, 1.0)
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = BLUE
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("c3d3ee")
	environment.ambient_light_energy = 0.55
	environment.ssao_enabled = false
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_light_color = BLUE
	environment.fog_depth_begin = 9.0
	environment.fog_depth_end = 15.0
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_ULTRA)
	RenderingServer.directional_shadow_atlas_set_size(4096, false)
	_sun(Vector3(-44, 42, 0), Color("fff0da"), 1.15, 2.5)
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(60, 60)
	_put(sheet, _at(0, GROUND, 0), _shader("../art_style2/sheet.gdshader", {"blue": BLUE.lightened(0.05)}))
	# Sizes come from the wall's own plan: 96 in long, 97 1/8 in tall, 48 in opening.
	var left := -48.0 * INCH
	var z := 0.14
	_dimension(Vector3(left, GROUND + 0.01, 0.95), Vector3(-left, GROUND + 0.01, 0.95), "8'-0\"", Vector3(0, 0.0, 0.17), Vector3(-PI / 2.0, 0, 0))
	_dimension(Vector3(left - 0.26, 0, z), Vector3(left - 0.26, 97.125 * INCH, z), "8'-1 1/8\"", Vector3(-0.11, 0, 0), Vector3(0, 0, PI / 2.0))
	_dimension(Vector3(-24 * INCH, 1.50, 0.16), Vector3(24 * INCH, 1.50, 0.16), "4'-0\"", Vector3(-0.30, 0.13, 0))
	_line(Vector3(0.60, 2.33, 0.09), Vector3(1.50, 2.03, 0.14))
	_words("HEADER\ntwo 2x6s", Vector3(1.86, 1.93, 0.14), 0.16)
	_line(Vector3(25.0 * INCH, 0.52, 0.08), Vector3(1.50, 0.78, 0.14))
	_words("JACK STUD\nholds up\nthe header", Vector3(1.90, 0.78, 0.14), 0.145)
	_tree("oak1", Vector3(-3.3, GROUND, -4.2), 4.0, Color("5f8cc0"))
	_tree("ash1", Vector3(3.0, GROUND, -5.0), 4.6, Color("5f8cc0"))


# Ink and watercolor


func _ink() -> void:
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
	RenderingServer.directional_shadow_atlas_set_size(8192, false)
	var environment := _world(_shader("../art_style2/washsky.gdshader", {}), 0.0)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	environment.ssao_enabled = false
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_light_color = Color(0.98, 0.98, 0.98)
	environment.fog_depth_begin = 11.0
	environment.fog_depth_end = 30.0
	environment.fog_sky_affect = 0.0
	_sun(Vector3(-44, 40, 0), Color("fff3df"), 0.50, 1.2)
	var lawn := PlaneMesh.new()
	lawn.size = Vector2(200, 200)
	_put(lawn, _at(0, GROUND, 0), _shader("../art_style2/wash.gdshader", {"color": Color("a9bf74"), "alpha_fade": 4.2}))
	_tree("oak1", Vector3(-3.1, GROUND, -4.4), 4.6, Color("8fa85c"))
	_tree("ash1", Vector3(2.9, GROUND, -5.2), 5.0, Color("7f9f62"))
	_tree("oak2", Vector3(0.1, GROUND, -8.5), 5.6, Color("a3b36a"))
	_tree("bush1", Vector3(2.5, GROUND - 0.05, -2.9), 0.9, Color("9aa85a"))
	_tree("bush1", Vector3(-2.6, GROUND - 0.05, -2.6), 0.8, Color("b58a4a"))
	for spot: Array in [[-1.95, -0.9, 0.5, "8b98ad"], [2.15, -0.9, -0.8, "b98d78"]]:
		var tone := StandardMaterial3D.new()
		tone.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		tone.albedo_color = Color(spot[3])
		_figure(Vector3(spot[0], GROUND, spot[1]), spot[2], tone)
