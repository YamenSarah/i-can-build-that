extends StageBuilt
## The office closed in: painted walls, windows, a door and a shingled roof.


func show_state(_state: BuildState) -> void:
	var cladding := Cladding.new()
	cladding.paint()
	add_child(cladding)
	var window := WindowUnit.new(WallPlan.front())
	window.place = WindowUnit.Place.IN_WALL
	add_child(window)
	window.snap()
	for unit in Cladding.side_units():
		add_child(unit)
	# Leaks stay hidden here. They show up as stains once the walls are closed.
	var roof := ShingleRoof.new()
	roof.lay(0, ShingleRoof.Cut.SIX_OFF)
	roof.lay(1, ShingleRoof.Cut.WHOLE)
	roof.lay(2, ShingleRoof.Cut.HALF)
	roof.crew_done = true
	var shingles := ShingleView.new(roof)
	add_child(shingles)
	shingles.sync()
