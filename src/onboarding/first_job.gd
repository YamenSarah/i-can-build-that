class_name FirstJob
extends Stage
## The first thing a new player does: build a workbench, load it, and take it apart.
## It is played like any other stage, but is not one of the office's nine.

const BENCH_AT := Vector3(0, Dimensions.GROUND * Blueprint.INCH, 0)
const OFFICE_AT := Vector3(4.9, 0.0, -4.4)

var job := BenchJob.new()
var bench := BenchView.new(job)
var skip_button: Button
## What the last button says, which depends on where it leads.
var ending := "Start the office"

var _last_yaw := 0.0


func begin() -> void:
	bench.position = BENCH_AT
	add_child(bench)
	# What the player is here for, still on paper.
	var office := OfficeModel.new()
	office.position = OFFICE_AT
	add_child(office)
	camera.focus = Vector3(0, 0.3, 0)
	camera.distance = 2.7
	camera.yaw = deg_to_rad(-24.0)
	camera.pitch = deg_to_rad(14.0)
	camera.orbit(Vector2.ZERO)
	_last_yaw = camera.yaw
	_add_skip()
	job.changed.connect(_on_changed)
	job.happened.connect(_on_happened)
	bench.toolbox_landed.connect(func() -> void: sounds.play(&"roof"))
	_refresh()


func _process(_delta: float) -> void:
	if job.step == BenchJob.Step.LOOK:
		job.look(camera.yaw - _last_yaw)
	_last_yaw = camera.yaw


func tap(at: Vector2) -> void:
	if job.can_pull():
		job.pull(bench.pick(camera, at, job.built))
	else:
		job.place(bench.pick(camera, at, job.spots()))


func test() -> void:
	job.set_toolbox()


func show_flow(on: bool) -> void:
	bench.set_weight_view(on)
	if on:
		job.show_weight()


func rewind() -> void:
	job.rewind()


func next() -> void:
	finish()


func _on_changed() -> void:
	bench.sync()
	_refresh()


func _on_happened(what: BenchJob.Happening) -> void:
	match what:
		BenchJob.Happening.LOOKED:
			sounds.play(&"right")
		BenchJob.Happening.PLACED:
			sounds.play(&"place")
		BenchJob.Happening.LOADED:
			bench.drop_toolbox()
		BenchJob.Happening.PULLED:
			sounds.play(&"pull")
		BenchJob.Happening.FELL:
			sounds.play(&"pull")
			sounds.play(&"creak")
		BenchJob.Happening.REWOUND:
			sounds.play(&"rewind")
			if job.step == BenchJob.Step.DONE:
				sounds.play(&"goal")


func _refresh() -> void:
	hud.set_message(BenchText.message(job))
	hud.set_main("Set the toolbox on it" if job.step == BenchJob.Step.LOAD else "")
	hud.set_flow("Weight view" if job.loaded else "")
	hud.set_rewind(job.step in [BenchJob.Step.PULL, BenchJob.Step.REWIND], job.can_rewind())
	hud.set_next(ending if job.step == BenchJob.Step.DONE else "")
	hud.set_notes([], "What you learn on the job gets written down here.")
	skip_button.visible = job.step != BenchJob.Step.DONE


## In the corner where the tools will be, because this job needs none.
func _add_skip() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var edges := MarginContainer.new()
	edges.set_anchors_preset(Control.PRESET_FULL_RECT)
	edges.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var margins := UiKit.safe_margins(get_viewport())
	for side: String in margins:
		edges.add_theme_constant_override("margin_" + side, int(margins[side]))
	layer.add_child(edges)
	skip_button = UiKit.button("Skip this", UiKit.DEEP)
	skip_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	skip_button.size_flags_vertical = Control.SIZE_SHRINK_END
	skip_button.pressed.connect(finish)
	edges.add_child(skip_button)
