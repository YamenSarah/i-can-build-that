class_name NeighborhoodView
extends Node3D
## Three neighbors' offices, all framed by the crew from the same wall.
## Every one shows the same WallSite, so one mistake turns up three times.

const OFFICES := 3
const SPACING := 5.0
const FIRST_AT := Vector3(6.2, 0.0, 0.0)
const DEPTH := 120.0
const BACK_HEIGHT := 78.0
## Seconds between one office and the next, so the crew seem to work down the row.
const STAGGER := 0.22

var walls: Array[WallView] = []

var _crew: Array[PersonView] = []


func _init(site: WallSite) -> void:
	name = "Neighborhood"
	position = FIRST_AT
	var shirts: Array[Color] = [
		Color(0.88, 0.45, 0.20), Color(0.25, 0.55, 0.60), Color(0.75, 0.62, 0.22)
	]
	for index in OFFICES:
		var office := Node3D.new()
		office.position.x = SPACING * index
		add_child(office)
		var base := OfficeBase.new(site.plan.width, DEPTH)
		office.add_child(base)
		var back := BackWall.new(site.plan.width, DEPTH, BACK_HEIGHT)
		office.add_child(back)
		var wall := WallView.new(site, RoofView.new(site.plan, DEPTH, BACK_HEIGHT, true))
		wall.roof.built_changed.connect(back.show_built)
		office.add_child(wall)
		walls.append(wall)
		var person := PersonView.new(shirts[index], Color(0.98, 0.80, 0.16))
		person.stand_at(Vector3(-1.95, -0.26, -0.7), 1.1)
		office.add_child(person)
		_crew.append(person)


func first() -> WallView:
	return walls[0]


## The crew copy the first wall down the row, one after another.
func sync() -> void:
	first().sync()
	_crew[0].hop()
	for index in range(1, OFFICES):
		get_tree().create_timer(STAGGER * index).timeout.connect(_copy_to.bind(index))


func set_weight_view(on: bool) -> void:
	for wall in walls:
		wall.set_weight_view(on)


func react(broken: bool) -> void:
	for person in _crew:
		if broken:
			person.jump_back()
		else:
			person.return_to_work()


func _copy_to(index: int) -> void:
	walls[index].sync()
	_crew[index].hop()
