extends StageBuilt
## Cable through the back wall, an outlet box, a switch and a light that is on.


func show_state(state: BuildState) -> void:
	var run := StudRun.new()
	var bare: Array = state.fact(&"power", "bare_studs", [])
	for stud in StudRun.STUDS:
		# Saved numbers come back as decimals.
		var is_bare := bare.any(func(number: float) -> bool: return int(number) == stud)
		run.drill(stud, 0.9 if is_bare else StudRun.DEPTH / 2.0)
	run.pulled = StudRun.LENGTH + StudRun.ENOUGH
	var wiring := WallWiring.new(run)
	add_child(wiring)
	wiring.show_cable(true)
	wiring.show_light(true)
	var loop := LightLoop.new()
	loop.switch_on = state.fact(&"power", "circuit_works", true)
	wiring.set_light(loop)
