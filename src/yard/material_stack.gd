class_name MaterialStack
extends Node3D
## A delivery of one material, waiting on the site with its name on it.

const INCH := LumberMesh.INCH
const WIDE := 34.0
## Which kind of pile each material makes. Anything else comes in a box.
const KINDS: Dictionary[StringName, String] = {
	&"gravel": "heap",
	&"skids": "timbers",
	&"joists": "boards",
	&"floor_sheets": "sheets",
	&"floor_foam": "foam",
	&"studs": "boards",
	&"header": "timbers",
	&"wall_panels": "sheets",
	&"rafters": "boards",
	&"roof_sheets": "sheets",
	&"shingles": "bundles",
	&"wall_boards": "drywall",
	&"batts": "foam",
	&"paint": "cans",
	&"planks": "boards",
	&"trim": "boards",
}

var count: MaterialCount


func _init(material: MaterialCount) -> void:
	count = material
	name = String(material.id)
	match KINDS.get(material.id, "box"):
		"heap":
			_bar(36.0, 20.0, 5.0, 2.5, Color("7c8794"))
			_bar(22.0, 6.0, 5.0, 7.5, Color("8a95a2"))
		"timbers":
			_pile(Vector3(WIDE, 5.5, 5.5), 2, 2)
		"boards":
			_pile(Vector3(WIDE, 1.5, 3.5), 5, 4)
		"sheets":
			_sheets(7, Color.TRANSPARENT)
		"drywall":
			_sheets(7, Color("d9dde0"))
		"foam":
			for layer in 3:
				_box(
					Vector3(WIDE - 4.0, 5.0, 20), Vector3(0, 2.5 + layer * 5.2, 0), Color("c987a0")
				)
		"bundles":
			for layer in 4:
				var shade := Color("4b5563").lightened(0.06 * (layer % 2))
				_box(Vector3(30, 3.6, 15), Vector3(layer % 2 * 1.5, 1.8 + layer * 3.7, 0), shade)
		"cans":
			for x: float in [-9.0, 9.0]:
				_bar(14.0, 14.0, 13.0, 6.5, ToolModel.STEEL, x)
				_bar(13.0, 13.0, 1.0, 13.4, ToolModel.CREAM, x)
		_:
			_box(Vector3(20, 11, 14), Vector3(0, 5.5, 0), Color("a9825a"))
			_box(Vector3(20.2, 2.2, 14.2), Vector3(0, 7.5, 0), ToolModel.TEAL)
	var sign_text := Blueprint.words(material.name, 0.13)
	sign_text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign_text.autowrap_mode = TextServer.AUTOWRAP_WORD
	sign_text.width = 620
	sign_text.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	sign_text.position.y = 24.0 * INCH
	add_child(sign_text)


func outline() -> AABB:
	return AABB(Vector3(-WIDE / 2.0, 0, -12) * INCH, Vector3(WIDE, 34, 24) * INCH)


func _pile(board: Vector3, rows: int, across: int) -> void:
	for row in rows:
		for index in across:
			var z := (index - (across - 1) / 2.0) * (board.z + 0.4)
			var x := fmod((row * 7 + index * 3) * 0.37, 1.6) - 0.8
			add_child(Blueprint.piece(board, Vector3(x, board.y * (row + 0.5), z)))


func _sheets(layers: int, color: Color) -> void:
	for layer in layers:
		var size := Vector3(WIDE, 1.1, 20)
		var at := Vector3(fmod(layer * 0.7, 1.2), 0.6 + layer * 1.25, 0)
		if color.a > 0.0:
			_box(size, at, color)
			continue
		var sheet := Blueprint.piece(size, at)
		var material := sheet.material_override as ShaderMaterial
		material.set_shader_parameter(&"flaky", 1.0)
		material.set_shader_parameter(&"flakes", Blueprint.FLAKES)
		add_child(sheet)


func _box(size: Vector3, at: Vector3, color: Color) -> void:
	var node := Blueprint.piece(size, at)
	node.material_override = Blueprint.painted(size * INCH, color)
	add_child(node)


func _bar(bottom: float, top: float, tall: float, y: float, color: Color, x := 0.0) -> void:
	var bar := CylinderMesh.new()
	bar.bottom_radius = bottom / 2.0 * INCH
	bar.top_radius = top / 2.0 * INCH
	bar.height = tall * INCH
	bar.radial_segments = 24
	var node := MeshInstance3D.new()
	node.mesh = bar
	node.position = Vector3(x, y, 0) * INCH
	node.material_override = Blueprint.painted(Vector3(bottom, tall, bottom) * INCH, color)
	add_child(node)
