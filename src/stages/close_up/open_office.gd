class_name OpenOffice
extends RefCounted
## The office as the earlier stages leave it, just before the walls close.

## Studs where the cable has a steel plate in front of it.
var plated_studs: Array[int] = []
var circuit_works := true
var faults: Array[OfficeFault] = []


## From what the earlier stages report. Anything they leave out counts as done right.
static func from_facts(bare_studs: Array, works: bool, leaks: Array) -> OpenOffice:
	var office := OpenOffice.new()
	var bare: Array[int] = []
	# Numbers come back from a saved game as decimals.
	for stud: Variant in bare_studs:
		bare.append(int(stud))
	for stud in RoomPlan.CABLE_STUDS:
		if not stud in bare:
			office.plated_studs.append(stud)
	office.circuit_works = works
	office.faults = OfficeFault.from_leaks(leaks)
	return office


## Used until the earlier stages hand over a real one. One plate has been forgotten.
static func stand_in() -> OpenOffice:
	return from_facts([2], true, [])


static func sound() -> OpenOffice:
	return from_facts([], true, [])


func faults_left() -> Array[OfficeFault]:
	return faults.filter(func(fault: OfficeFault) -> bool: return not fault.fixed)
