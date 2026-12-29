class_name SiteView
extends Node3D
## The backyard: gravel pad, skids, floor and the back wall the rafters rest on.

const INCH := LumberMesh.INCH


func _init() -> void:
	name = "Site"
	var depth := RoofView.DEPTH
	var middle := -depth / 2.0
	var wood := Color(0.74, 0.58, 0.39)
	# Floor and skids sit just below the wall's zero line.
	_box(Vector3(100, 0.75, depth + 8.0), Vector3(0, -0.4, middle), Color(0.79, 0.66, 0.46))
	_box(Vector3(100, 5.5, 1.5), Vector3(0, -3.5, 3.2), wood)
	_box(Vector3(100, 5.5, 1.5), Vector3(0, -3.5, -depth - 3.2), wood)
	for x: float in [-49.2, 49.2]:
		_box(Vector3(1.5, 5.5, depth + 5.0), Vector3(x, -3.5, middle), wood)
	for x: float in [-36.0, 0.0, 36.0]:
		_box(Vector3(5.5, 3.5, depth + 14.0), Vector3(x, -8.0, middle), Color(0.45, 0.42, 0.30))
	_box(Vector3(136, 4, depth + 44.0), Vector3(0, -11.7, middle), Color(0.60, 0.59, 0.56))
	_box(Vector3(3000, 2, 3000), Vector3(0, -11.5, 0), Color(0.30, 0.42, 0.22))
	_back_wall(depth, Color(0.70, 0.56, 0.39))
	_tree(Vector3(-210, -10, -210), 1.2)
	_tree(Vector3(170, -10, -260), 1.5)
	_tree(Vector3(270, -10, -170), 1.0)
	_tree(Vector3(-330, -10, -300), 1.6)
	_tree(Vector3(20, -10, -380), 1.4)
	_lights()


func _back_wall(depth: float, color: Color) -> void:
	var top := RoofView.BACK_HEIGHT
	var z := -depth
	_box(Vector3(96, 1.5, 3.5), Vector3(0, 0.75, z), color)
	_box(Vector3(96, 3.0, 3.5), Vector3(0, top - 1.5, z), color)
	for x: float in [-47.25, -32, -16, 0, 16, 32, 47.25]:
		_box(Vector3(1.5, top - 4.5, 3.5), Vector3(x, (top - 1.5) / 2.0, z), color)


func _tree(at: Vector3, size: float) -> void:
	_box(Vector3(10, 60, 10) * size, at + Vector3(0, 30, 0) * size, Color(0.40, 0.31, 0.23))
	for index in 3:
		var node := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = (52.0 - index * 11.0) * size * INCH
		cone.height = 72.0 * size * INCH
		cone.radial_segments = 7
		cone.rings = 0
		node.mesh = cone
		node.position = (at + Vector3(0, 78.0 + index * 38.0, 0) * size) * INCH
		node.rotation.y = index * 0.6
		node.material_override = _paint(Color(0.24, 0.42, 0.27).lightened(index * 0.05))
		add_child(node)


func _paint(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	return material


func _box(size: Vector3, at: Vector3, color: Color) -> void:
	var node := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size * INCH
	node.mesh = box
	node.position = at * INCH
	node.material_override = _paint(color)
	add_child(node)


func _lights() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 32, 0)
	sun.light_color = Color(1.0, 0.95, 0.86)
	sun.light_energy = 0.8
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 14.0
	add_child(sun)
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.36, 0.58, 0.82)
	sky_material.sky_horizon_color = Color(0.80, 0.88, 0.92)
	sky_material.ground_horizon_color = Color(0.72, 0.80, 0.74)
	sky_material.ground_bottom_color = Color(0.42, 0.55, 0.34)
	var sky := Sky.new()
	sky.sky_material = sky_material
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.45
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
