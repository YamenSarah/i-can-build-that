extends StageBuilt
## The base and the finished floor. It draws both until the base has its own.


func show_state(_state: BuildState) -> void:
	add_child(OfficeBase.new(OfficeSizes.WIDTH, OfficeSizes.DEPTH))
