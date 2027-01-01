class_name OfficeModel
extends Node3D
## The whole backyard office, small and simple, for the menu. Each stage's work is a chalk
## drawing until the player has built that stage, and then it is real.
## Each stage is drawn as a few batches, because a phone slows down with hundreds of pieces.

const INCH := Blueprint.INCH
const STAGES := 9
const WIDE := 96.0
const DEEP := 84.0
const FRONT := 97.125
const BACK := 78.0
const OVERHANG := 10.0
const GROUND := Dimensions.GROUND
const SIDE_X := 46.25
## How high siding and panels start, just over the floor framing.
const SKIRT := -6.0
const DOOR := Rect2(-58.0, 1.5, 34.0, 73.0)
const SIDE_WINDOW := Rect2(-57.0, 35.5, 30.0, 34.0)
const FRONT_WINDOW := Rect2(-24.0, 40.625, 48.0, 48.0)
## The drawing shows these from the start. The rest would cover them up, so it waits its turn.
const DRAWN_FIRST: Array[int] = [1, 2, 3, 5]

const GRAVEL := Color("7f8790")
const BOARD := Color("c79f68")
const SIDING := Color("8b9f97")
const SHINGLE := Color("46505e")
const TEAL := Color("2f7f86")
const TRIM := Color("dcdbd4")
const WIRE := Color("e9d44c")
const WARM := Color("ffe3a8")
const WALLBOARD := Color("eef0ec")

## Stages finished, by number from 1.
var done: Array[int] = []
## The stage being looked at, which shows as a bright drawing. 0 is none.
var chosen := 0

var _stages: Array[Node3D] = []
## Stage, grain direction and paint, to the boxes that share them.
var _boxes: Dictionary[Array, Array] = {}
var _amounts: Array[float] = []
var _lamp := OmniLight3D.new()
var _time := 0.0


func _init() -> void:
	name = "OfficeModel"
	for stage in STAGES + 1:
		var node := Node3D.new()
		node.name = "Stage%d" % stage
		add_child(node)
		_stages.append(node)
		_amounts.append(0.0)
	_base()
	_floor()
	_walls()
	_bracing()
	_roof()
	_weatherproofing()
	_power()
	_close_up()
	_finish()
	for key: Array in _boxes:
		_batch(key, _boxes[key])
	_boxes.clear()
	_lamp.position = Vector3(0, 66, -40) * INCH
	_lamp.light_color = WARM
	_lamp.omni_range = 2.6
	_lamp.light_energy = 0.0
	add_child(_lamp)
	snap()


## Show these stages as built, and this one as the one to build next.
func show_stages(finished: Array[int], looking_at := 0) -> void:
	done = finished.duplicate()
	chosen = looking_at


## Skip the building and show how it ends up.
func snap() -> void:
	for stage in range(1, STAGES + 1):
		_show(stage, 1.0 if stage in done else 0.0)


func built_amount(stage: int) -> float:
	return _amounts[stage]


func is_drawn(stage: int) -> bool:
	return _stages[stage].visible


func _process(delta: float) -> void:
	_time += delta
	for stage in range(1, STAGES + 1):
		var target := 1.0 if stage in done else 0.0
		if _amounts[stage] != target:
			# Build from the ground up, and rub out from the top down.
			if target > 0.0 and not _below_are_ready(stage):
				continue
			_show(stage, move_toward(_amounts[stage], target, delta * 2.6))
		else:
			_show(stage, target)


func _below_are_ready(stage: int) -> bool:
	for lower in done:
		if lower < stage and _amounts[lower] < 0.6:
			return false
	return true


func _show(stage: int, amount: float) -> void:
	_amounts[stage] = amount
	var node := _stages[stage]
	node.visible = amount > 0.0 or stage == chosen or stage in DRAWN_FIRST
	var beckon := 0.09 + 0.05 * sin(_time * 3.0) if stage == chosen and amount == 0.0 else 0.0
	for child in node.get_children():
		if child is MeshInstance3D and (child as MeshInstance3D).material_override == null:
			# Glass.
			child.visible = amount >= 1.0
			continue
		Blueprint.show_built(child, amount)
		((child as GeometryInstance3D).material_override as ShaderMaterial).set_shader_parameter(
			&"beckon", beckon
		)
	if stage == 7:
		_lamp.light_energy = 1.6 if amount >= 1.0 else 0.0


## Roof height at this distance behind the front wall.
static func _slope_at(z: float) -> float:
	return lerpf(FRONT, BACK, -z / DEEP)


func _add(
	stage: int, size: Vector3, at: Vector3, paint := Color.TRANSPARENT, turn := Basis.IDENTITY
) -> void:
	var key := [stage, size.max_axis_index(), paint]
	if not _boxes.has(key):
		_boxes[key] = []
	_boxes[key].append(Transform3D(turn.scaled_local(size), at * INCH))


## All the boxes of one stage and paint. The shader reads each one's size from its transform.
func _batch(key: Array, boxes: Array) -> void:
	var unit := BoxMesh.new()
	unit.size = Vector3.ONE * INCH
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = unit
	batch.instance_count = boxes.size()
	for index in boxes.size():
		batch.set_instance_transform(index, boxes[index])
	var node := MultiMeshInstance3D.new()
	node.multimesh = batch
	var material := Blueprint.lumber(unit.size, float(key[0]), Blueprint.BATCHED)
	material.set_shader_parameter(&"axis", key[1])
	material.set_shader_parameter(&"paint", key[2])
	node.material_override = material
	_stages[key[0]].add_child(node)


func _base() -> void:
	_add(1, Vector3(WIDE + 36.0, 1.2, DEEP + 40.0), Vector3(0, GROUND + 0.5, -DEEP / 2.0), GRAVEL)
	for x: float in [-36.0, 0.0, 36.0]:
		_add(1, Vector3(5.5, 3.5, DEEP + 14.0), Vector3(x, -7.6, -DEEP / 2.0))


func _floor() -> void:
	var panel := Blueprint.piece(
		Vector3(WIDE + 4.0, 0.75, DEEP + 8.0), Vector3(0, -0.4, -DEEP / 2.0), false
	)
	var material := panel.material_override as ShaderMaterial
	material.set_shader_parameter(&"flaky", 1.0)
	material.set_shader_parameter(&"flakes", Blueprint.FLAKES)
	_stages[2].add_child(panel)
	for z: float in [3.2, -DEEP - 3.2]:
		_add(2, Vector3(WIDE + 4.0, 5.0, 1.5), Vector3(0, -3.3, z))
	for index in 7:
		_add(
			2, Vector3(1.5, 5.0, DEEP + 5.0), Vector3(lerpf(-49.2, 49.2, index / 6.0), -3.3, -42.0)
		)


func _walls() -> void:
	# The front wall is the very one from the window wall, header and all.
	var plan := WallPlan.front()
	var header := plan.beam_of(WallPlan.BeamSize.TWO_2X6)
	var parts := plan.starting_parts()
	parts.append(header)
	for id in plan.plan_studs + ([&"jack_left", &"jack_right"] as Array[StringName]):
		parts.append(plan.vertical(id, header))
	for part in parts:
		var middle := part.middle()
		_add(
			3,
			Vector3(part.rect.size.x, part.rect.size.y, part.depth),
			Vector3(middle.x - WIDE / 2.0, middle.y, 0)
		)
	_plates(Vector3(WIDE, 1.5, 3.5), BACK, -DEEP)
	for index in 7:
		var x := lerpf(-47.25, 47.25, index / 6.0)
		_add(3, Vector3(1.5, BACK - 4.5, 3.5), Vector3(x, (BACK - 4.5) / 2.0 + 1.5, -DEEP))
	for side: float in [-1.0, 1.0]:
		_side_wall(side * SIDE_X, SIDE_WINDOW if side < 0.0 else DOOR)


func _plates(size: Vector3, top: float, z: float, x := 0.0) -> void:
	_add(3, size, Vector3(x, 0.75, z))
	_add(3, size + Vector3(0, 1.5, 0), Vector3(x, top - 1.5, z))


func _side_wall(x: float, opening: Rect2) -> void:
	_plates(Vector3(3.5, 1.5, 80.0), BACK, -42.0, x)
	var left := opening.position.x
	var right := opening.end.x
	for z: float in [-81.0, -68.0, left - 2.25, right + 2.25, -14.0, -3.0]:
		_add(3, Vector3(3.5, BACK - 4.5, 1.5), Vector3(x, (BACK - 4.5) / 2.0 + 1.5, z))
	for z: float in [left - 0.75, right + 0.75]:
		_add(3, Vector3(3.5, opening.end.y - 1.5, 1.5), Vector3(x, opening.end.y / 2.0 + 0.75, z))
	var middle := opening.get_center().x
	var header := BACK - 3.0 - opening.end.y
	_add(
		3, Vector3(3.5, header, opening.size.x + 3.0), Vector3(x, BACK - 3.0 - header / 2.0, middle)
	)
	if opening.position.y > 2.0:
		var sill := opening.position.y
		_add(3, Vector3(3.5, 1.5, opening.size.x), Vector3(x, sill - 0.75, middle))
		_add(3, Vector3(3.5, sill - 3.0, 1.5), Vector3(x, sill / 2.0, middle))
	# Short studs fill the slope between the side wall and the roof.
	for index in 5:
		var z := -8.0 - index * 14.0
		var tall := _slope_at(z) - BACK
		_add(3, Vector3(3.5, tall, 1.5), Vector3(x, BACK + tall / 2.0, z))


func _bracing() -> void:
	_clad(4, 0.5, 24.0, 2.1, BOARD)


func _weatherproofing() -> void:
	_clad(6, 0.7, 6.0, 2.8, SIDING)
	var slope := _roof_turn()
	var long := _roof_length()
	var rows := 12
	for index in rows:
		var along := (index + 0.5) * long / rows - OVERHANG
		# Each row laps over the one below it.
		var turn := slope * Basis(Vector3.RIGHT, -0.06)
		var at := _on_roof(along, 7.1)
		_add(6, Vector3(WIDE + 15.0, 0.6, long / rows + 1.5), at, SHINGLE, turn)
	for side: float in [-1.0, 1.0]:
		for z: float in [2.4, -DEEP - 2.4]:
			var tall := (FRONT if z > 0.0 else BACK) - SKIRT
			var corner := Vector3(side * (SIDE_X + 2.0), SKIRT + tall / 2.0, z)
			_add(6, Vector3(3.6, tall, 3.6), corner, TRIM)
	_window(FRONT_WINDOW, Vector3(0, 0, 3.0), Basis.IDENTITY)
	_window(SIDE_WINDOW, Vector3(-SIDE_X - 3.2, 0, 0), Basis(Vector3.UP, -PI / 2.0))
	_door()


## Cover the outside of every wall with upright boards this wide, leaving the openings.
func _clad(stage: int, thick: float, wide: float, out: float, paint: Color) -> void:
	var count := int(WIDE / wide)
	for index in count:
		var x := (index + 0.5) * wide - WIDE / 2.0
		_strip(stage, Vector3(x, 0, out), Vector2(wide, thick), FRONT, FRONT_WINDOW, x, paint)
		var back := Vector3(x, 0, -DEEP - out)
		_strip(stage, back, Vector2(wide, thick), BACK, Rect2(), x, paint)
	var narrow := minf(wide, 8.0)
	count = roundi((DEEP + 4.0) / narrow)
	for index in count:
		var z := 2.0 - (index + 0.5) * (DEEP + 4.0) / count
		for side: float in [-1.0, 1.0]:
			var at := Vector3(side * (SIDE_X + out), 0, z)
			var opening := SIDE_WINDOW if side < 0.0 else DOOR
			var size := Vector2(thick, (DEEP + 4.0) / count)
			_strip(stage, at, size, _slope_at(z) - 0.5, opening, z, paint)


## One upright board, in two parts where an opening interrupts it.
func _strip(
	stage: int, at: Vector3, size: Vector2, top: float, hole: Rect2, along: float, paint: Color
) -> void:
	var spans: Array[Vector2] = [Vector2(SKIRT, top)]
	if along > hole.position.x and along < hole.end.x:
		spans = [Vector2(hole.end.y, top)]
		if hole.position.y > 2.0:
			spans.append(Vector2(SKIRT, hole.position.y))
	for span in spans:
		var middle := Vector3(at.x, (span.x + span.y) / 2.0, at.z)
		_add(stage, Vector3(size.x - 0.15, span.y - span.x, size.y - 0.15), middle, paint)


func _roof_turn() -> Basis:
	return Basis(Vector3.RIGHT, -atan((FRONT - BACK) / DEEP))


func _roof_length() -> float:
	return Vector2(DEEP, FRONT - BACK).length() + OVERHANG * 2.0


## A spot this far up from the back wall and this far over the plates, both along the slope.
func _on_roof(along: float, above: float, x := 0.0) -> Vector3:
	var turn := _roof_turn()
	return Vector3(x, BACK, -DEEP) + turn * Vector3(0, above, along)


func _roof() -> void:
	var turn := _roof_turn()
	var middle := _roof_length() / 2.0 - OVERHANG
	for x in WallPlan.front().rafter_spots:
		var at := _on_roof(middle, 2.75, x - WIDE / 2.0)
		_add(5, Vector3(1.5, 5.5, _roof_length()), at, Color.TRANSPARENT, turn)
	for index in 9:
		var along := (index + 0.5) * _roof_length() / 9.0 - OVERHANG
		var at := _on_roof(along, 5.9)
		_add(5, Vector3(WIDE + 12.0, 0.75, 5.5), at, Color.TRANSPARENT, turn)


func _window(hole: Rect2, out: Vector3, turn: Basis) -> void:
	var middle := hole.get_center()
	var place := Transform3D(turn, out)
	# A side wall is measured along its depth, the front one along its width.
	var base := Vector3(middle.x, middle.y, 0) if turn == Basis.IDENTITY else Vector3.ZERO
	if turn != Basis.IDENTITY:
		place.origin += Vector3(0, middle.y, middle.x)
	var half := hole.size / 2.0
	for side: float in [-1.0, 1.0]:
		var bar := Vector3(hole.size.x + 5.0, 3.0, 2.2)
		_add(6, bar, place * (base + Vector3(0, side * half.y, 0.4)), TRIM, turn)
		var post := Vector3(3.0, hole.size.y - 3.0, 2.2)
		_add(6, post, place * (base + Vector3(side * half.x, 0, 0.4)), TRIM, turn)
	_add(6, Vector3(1.2, hole.size.y - 3.0, 1.4), place * base, TRIM, turn)
	var pane := MeshInstance3D.new()
	var sheet := BoxMesh.new()
	sheet.size = Vector3(hole.size.x - 2.0, hole.size.y - 2.0, 0.3) * INCH
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.6, 0.8, 1.0, 0.2)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.08
	sheet.material = glass
	pane.mesh = sheet
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pane.transform = Transform3D(turn, (place * base) * INCH)
	_stages[6].add_child(pane)


func _door() -> void:
	var x := SIDE_X + 2.6
	var middle := DOOR.get_center()
	var tall := DOOR.size.y
	_add(6, Vector3(1.6, tall - 1.0, DOOR.size.x - 1.0), Vector3(x, middle.y, middle.x), TEAL)
	for y: float in [middle.y - 18.0, middle.y + 16.0]:
		var panel := Vector3(0.6, 26.0, DOOR.size.x - 11.0)
		_add(6, panel, Vector3(x + 1.0, y, middle.x), TEAL.lightened(0.12))
	for side: float in [-1.0, 1.0]:
		var z := middle.x + side * (DOOR.size.x / 2.0 + 1.0)
		_add(6, Vector3(2.2, tall + 3.0, 3.0), Vector3(x + 0.6, middle.y, z), TRIM)
	_add(6, Vector3(2.2, 3.0, DOOR.size.x + 5.0), Vector3(x + 0.6, DOOR.end.y, middle.x), TRIM)
	_add(6, Vector3(1.6, 1.6, 1.6), Vector3(x + 2.0, 36.0, DOOR.position.x + 5.0), SHINGLE)


func _power() -> void:
	# A lamp beside the door and one inside, with the cable that feeds them.
	var x := SIDE_X + 4.6
	_add(7, Vector3(2.0, 7.0, 4.5), Vector3(x, 68.0, DOOR.end.x + 9.0), SHINGLE)
	_add(7, Vector3(3.0, 4.0, 3.0), Vector3(x + 1.6, 67.0, DOOR.end.x + 9.0), WARM)
	_add(7, Vector3(0.7, 0.7, 66.0), Vector3(-43.0, 47.0, -42.0), WIRE)
	_add(7, Vector3(0.7, 33.0, 0.7), Vector3(-43.0, 31.0, -9.0), WIRE)
	_add(7, Vector3(88.0, 0.7, 0.7), Vector3(0, 74.0, -80.5), WIRE)
	_add(7, Vector3(16.0, 1.6, 5.0), Vector3(0, 76.0, -42.0), WARM)


func _close_up() -> void:
	# Seen through the windows: wallboard inside.
	_add(
		8,
		Vector3(WIDE - 7.5, BACK - 3.0, 0.5),
		Vector3(0, BACK / 2.0 + 1.0, -DEEP + 2.6),
		WALLBOARD
	)
	for side: float in [-1.0, 1.0]:
		var hole := SIDE_WINDOW if side < 0.0 else DOOR
		var x := side * (SIDE_X - 2.3)
		for span: Vector2 in [Vector2(-81.0, hole.position.x), Vector2(hole.end.x, -2.0)]:
			var size := Vector3(0.5, BACK - 3.0, span.y - span.x)
			_add(8, size, Vector3(x, BACK / 2.0 + 1.0, (span.x + span.y) / 2.0), WALLBOARD)
		if hole.position.y > 2.0:
			var under := Vector3(0.5, hole.position.y, hole.size.x)
			_add(8, under, Vector3(x, hole.position.y / 2.0, hole.get_center().x), WALLBOARD)


func _finish() -> void:
	# A desk and screen at the front window, a shelf of books, a step, and plants outside.
	_add(9, Vector3(50.0, 1.5, 22.0), Vector3(0, 30.0, -66.0))
	for x: float in [-23.0, 23.0]:
		_add(9, Vector3(1.5, 29.0, 20.0), Vector3(x, 14.7, -66.0))
	_add(9, Vector3(24.0, 14.0, 1.0), Vector3(0, 42.0, -70.0), SHINGLE)
	_add(9, Vector3(4.0, 5.0, 3.0), Vector3(0, 33.0, -70.0), SHINGLE)
	_add(9, Vector3(44.0, 1.2, 8.0), Vector3(0, 60.0, -76.5))
	var books: Array[Color] = [TEAL, Color("a8322a"), TRIM, Color("3f5f9a"), TEAL.darkened(0.3)]
	for index in 10:
		var tall := 8.0 + fposmod(index * 2.3, 3.0)
		var at := Vector3(-17.0 + index * 2.6, 60.6 + tall / 2.0, -76.5)
		_add(9, Vector3(2.2, tall, 6.0), at, books[index % books.size()])
	var door := DOOR.get_center().x
	_add(9, Vector3(16.0, 3.0, 42.0), Vector3(SIDE_X + 13.0, -3.0, door))
	_add(9, Vector3(13.0, 3.0, 42.0), Vector3(SIDE_X + 26.0, -7.5, door))
	_add(9, Vector3(44.0, 7.0, 8.0), Vector3(0, 34.0, 8.0))
	for index in 9:
		var tall := 5.0 + fposmod(index * 3.7, 4.0)
		var at := Vector3(-18.0 + index * 4.5, 37.0 + tall / 2.0, 8.0)
		_add(9, Vector3(3.2, tall, 4.0), at, Color("4f8a4a").lightened(index % 3 * 0.1))
