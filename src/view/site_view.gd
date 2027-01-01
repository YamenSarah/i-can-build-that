class_name SiteView
extends Node3D
## The sheet of blueprint paper the game happens on, with its light and a few sketched trees.

const INCH := LumberMesh.INCH
const SHEET := preload("res://shaders/sheet.gdshader")
const GRAIN := preload("res://shaders/paper.gdshader")

var office := OfficeBase.new(96.0, 84.0, 78.0)


func _init() -> void:
	name = "Site"
	add_child(office)
	_lay_sheet()
	_tree(1, Vector3(-190, 0, -230), 4.6)
	_tree(2, Vector3(120, 0, -290), 5.2)
	_tree(5, Vector3(560, 0, -290), 4.8)
	_tree(3, Vector3(-290, 0, 60), 4.6)
	_lights()
	_paper_grain()


func _tree(number: int, at: Vector3, tall: float) -> void:
	var tree := SketchTree.new(number, tall)
	tree.position = Vector3(at.x, Dimensions.GROUND, at.z) * INCH
	add_child(tree)


func _lay_sheet() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(120, 120)
	var material := ShaderMaterial.new()
	material.shader = SHEET
	material.set_shader_parameter(&"paper", Blueprint.PAPER.lightened(0.05))
	var sheet := MeshInstance3D.new()
	sheet.mesh = plane
	sheet.material_override = material
	sheet.position.y = (Dimensions.GROUND - 0.2) * INCH
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sheet)


## The grain of the paper, under the buttons and over everything else.
func _paper_grain() -> void:
	var pulp := FastNoiseLite.new()
	pulp.frequency = 0.16
	pulp.fractal_octaves = 3
	var grain := NoiseTexture2D.new()
	grain.width = 256
	grain.height = 256
	grain.seamless = true
	grain.noise = pulp
	var material := ShaderMaterial.new()
	material.shader = GRAIN
	material.set_shader_parameter(&"grain", grain)
	var cover := ColorRect.new()
	cover.material = material
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	var layer := CanvasLayer.new()
	layer.layer = 0
	layer.add_child(cover)
	add_child(layer)


func _lights() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-44, 42, 0)
	sun.light_color = Color("fff0da")
	sun.light_energy = 1.0
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 14.0
	add_child(sun)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Blueprint.PAPER
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("c3d3ee")
	environment.ambient_light_energy = 0.55
	# The sheet fades into the page, so it never ends at a horizon.
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_light_color = Blueprint.PAPER
	environment.fog_depth_begin = 8.0
	environment.fog_depth_end = 24.0
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
