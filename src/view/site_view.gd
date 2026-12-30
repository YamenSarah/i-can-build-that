class_name SiteView
extends Node3D
## The backyard: gravel pad, skids, floor and the back wall the rafters rest on.

const INCH := LumberMesh.INCH


func _init() -> void:
	name = "Site"
	_box(Vector3(4000, 2, 4000), Vector3(0, -11.5, 0), Color(0.30, 0.42, 0.22))
	add_child(OfficeBase.new(96.0, 84.0, 78.0))
	_tree(Vector3(-210, -10, -210), 1.2)
	_tree(Vector3(170, -10, -260), 1.5)
	_tree(Vector3(270, -10, -330), 1.0)
	_tree(Vector3(-330, -10, -300), 1.6)
	_tree(Vector3(20, -10, -380), 1.4)
	_tree(Vector3(520, -10, -340), 1.5)
	_tree(Vector3(760, -10, -300), 1.2)
	_lights()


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
