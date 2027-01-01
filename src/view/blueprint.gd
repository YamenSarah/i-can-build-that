class_name Blueprint
extends RefCounted
## The game's look: blue paper, chalk lines for what is only planned, and real material for
## what is built. Everything on site gets its pieces, lines and lettering from here.

const INCH := 0.0254
const PAPER := Color("123a6b")
const CHALK := Color(0.82, 0.92, 1.0)
## For things in the distance, such as trees.
const FAINT := Color("3a69a5")
const LETTERING := preload("res://assets/fonts/ArchitectsDaughter.ttf")
const SOLID := preload("res://shaders/lumber.gdshader")
const BATCHED := preload("res://shaders/lumber_batch.gdshader")
const FIGURE := preload("res://shaders/figure.gdshader")
const FLAKES := preload("res://assets/textures/osb.webp")
## How much of a piece turns from chalk into real wood in a second.
const BUILD_SPEED := 2.2


## Lumber of this size in meters. The grain runs along its longest side.
static func lumber(size: Vector3, seed: float, shader := SOLID) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter(&"size", size)
	material.set_shader_parameter(&"axis", size.max_axis_index())
	material.set_shader_parameter(&"seed", seed)
	return material


static func painted(size: Vector3, color: Color) -> ShaderMaterial:
	var material := lumber(size, 0.0)
	material.set_shader_parameter(&"paint", Color(color, 1.0))
	return material


## A box in inches, as a drawing or as the real thing.
static func piece(size: Vector3, at: Vector3, built := true) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size * INCH
	node.mesh = box
	node.position = at * INCH
	# Any steady number will do, as long as neighbors differ.
	var seed := fposmod(at.x * 0.37 + at.y * 0.11 + at.z * 0.73 + size.x * 0.05, 10.0)
	node.material_override = lumber(box.size, seed)
	show_built(node, 1.0 if built else 0.0)
	return node


## Turn a piece into the real thing, from 0 for a drawing to 1 for solid wood.
static func show_built(node: GeometryInstance3D, amount: float) -> void:
	(node.material_override as ShaderMaterial).set_shader_parameter(&"built", amount)
	node.cast_shadow = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if amount > 0.5
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)


static func ink(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	material.disable_fog = true
	return material


## Chalk lines through pairs of points, in meters.
static func lines(points: PackedVector3Array, thick := 0.006) -> MultiMeshInstance3D:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = BoxMesh.new()
	(batch.mesh as BoxMesh).material = ink(CHALK)
	batch.instance_count = points.size() / 2
	for index in batch.instance_count:
		var from := points[index * 2]
		var to := points[index * 2 + 1]
		var along := to - from
		var up := Vector3.UP if absf(along.normalized().y) < 0.9 else Vector3.RIGHT
		var turn := Basis.looking_at(along, up)
		turn = turn.scaled_local(Vector3(thick, thick, along.length()))
		batch.set_instance_transform(index, Transform3D(turn, (from + to) / 2.0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = batch
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


## Hand lettering this tall, in meters.
static func words(text: String, tall: float) -> Label3D:
	var label := Label3D.new()
	label.font = LETTERING
	label.text = text
	label.font_size = 96
	label.pixel_size = tall / 96.0
	label.modulate = CHALK
	label.outline_size = 0
	label.double_sided = true
	return label


## Feet and inches, the way a plan writes them.
static func feet(inches: float) -> String:
	var whole := int(inches)
	var eighths := roundi((inches - whole) * 8.0)
	var text := "%d'-%d" % [whole / 12, whole % 12]
	if eighths > 0:
		var shared := 1
		while eighths % (shared * 2) == 0:
			shared *= 2
		text += " %d/%d" % [eighths / shared, 8 / shared]
	return text + '"'
