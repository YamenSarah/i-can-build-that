class_name CloseUpLevel
extends RefCounted
## Stage 8: insulate, seal, close the walls, then find out in January what got sealed in.
## Knows nothing about graphics, so tests can play the whole stage without a screen.

signal changed
signal happened(what: Happening)

enum Phase { INSULATE, SEAL, LAST_LOOK, PANEL, WINTER, DONE }
enum Tool { BATT, KNIFE, CAULK, REPAIR, DRILL, SAW }
enum Happening {
	UNROLLED, SPLIT, SEALED, REPAIRED, CREW, CLOSED, SCREWED, WINTER, CUT_OPEN, MOVED_ON, PASSED
}

var phase := Phase.INSULATE
var office: OpenOffice
var shell := OfficeShell.new()
var screws: PanelScrews
var last_screw := PanelScrews.Result.NOWHERE
## Bays cut back open, and every bay that ever was. Each leaves a patch.
var opened: Array[int] = []
var patches: Array[int] = []
## Every cut into a closed surface, wherever it was.
var cuts := 0
var mended_studs: Array[int] = []
var crew_done := false
var last_bay := -1
## What last January was like. Cutting and fixing do not change it until the next test.
var temperature := OfficeShell.WARM

## The strip the crew copies into plain bays, and into bays with the cable.
var _sample_plain := -1
var _sample_cable := -1


func _init(from: OpenOffice = null) -> void:
	office = from if from else OpenOffice.stand_in()
	screws = PanelScrews.new(office.plated_studs)


func tools() -> Array[Tool]:
	match phase:
		Phase.INSULATE:
			return [Tool.BATT, Tool.KNIFE]
		Phase.SEAL, Phase.LAST_LOOK:
			return [Tool.BATT, Tool.KNIFE, Tool.CAULK, Tool.REPAIR]
		Phase.PANEL:
			return [Tool.DRILL]
		Phase.WINTER:
			return [Tool.SAW, Tool.BATT, Tool.KNIFE, Tool.CAULK, Tool.REPAIR]
	return []


func is_closed() -> bool:
	return phase >= Phase.PANEL


## Whether the player can get at what is inside this bay.
func can_reach(bay: int) -> bool:
	if bay < 0 or bay >= RoomPlan.BAYS or phase in [Phase.PANEL, Phase.DONE]:
		return false
	return not is_closed() or bay in opened


## Unroll a strip from the top of a bay and cut it at this height.
func unroll(bay: int, height: float) -> bool:
	if not Tool.BATT in tools() or not can_reach(bay):
		return false
	shell.batts[bay].fill(height)
	_remember(bay)
	_after(Happening.UNROLLED)
	return true


## Slice along the cable, so the strip closes around it.
func split(bay: int) -> bool:
	if not Tool.KNIFE in tools() or not can_reach(bay):
		return false
	if not shell.batts[bay].crosses_cable_now() or shell.batts[bay].split:
		return false
	shell.batts[bay].split = true
	_remember(bay)
	_after(Happening.SPLIT)
	return true


func _can_call_crew() -> bool:
	return phase == Phase.INSULATE and not crew_done and _sample_plain >= 0 and _sample_cable >= 0


## The crew fills the empty bays by copying the player's last plain bay and last cable bay.
func _call_crew() -> bool:
	if not _can_call_crew():
		return false
	for batt in shell.batts:
		if not batt.filled:
			batt.copy_from(shell.batts[_sample_cable if batt.has_cable else _sample_plain])
	crew_done = true
	_after(Happening.CREW)
	return true


func seal(wall: AirGap.Wall, from: Vector2, to: Vector2) -> bool:
	if not Tool.CAULK in tools():
		return false
	var sealed_any := false
	for gap in shell.gaps:
		if gap.wall == wall and gap.seal(from, to):
			sealed_any = true
	if sealed_any:
		_after(Happening.SEALED)
	return sealed_any


## Studs where the cable is exposed or cut, and the player can see it.
func studs_to_repair() -> Array[int]:
	var found: Array[int] = []
	for stud in RoomPlan.CABLE_STUDS:
		if not stud in screws.plates and (can_reach(stud) or can_reach(stud - 1)):
			found.append(stud)
	return found


func faults_to_repair() -> Array[OfficeFault]:
	return office.faults.filter(
		func(fault: OfficeFault) -> bool: return not fault.fixed and _can_reach_fault(fault)
	)


## Stains the player can see but not get behind yet.
func stains() -> Array[OfficeFault]:
	if not is_closed():
		return []
	return office.faults.filter(
		func(fault: OfficeFault) -> bool: return not fault.fixed and not _can_reach_fault(fault)
	)


## Cover the cable with a steel plate, splicing in new cable first if a screw went through it.
func plate(stud: int) -> bool:
	if not Tool.REPAIR in tools() or not stud in studs_to_repair():
		return false
	screws.plates.append(stud)
	if stud in screws.cable_hits:
		screws.cable_hits.erase(stud)
		mended_studs.append(stud)
	_after(Happening.REPAIRED)
	return true


func repair_fault(fault: OfficeFault) -> bool:
	if not Tool.REPAIR in tools() or not fault in faults_to_repair():
		return false
	fault.fixed = true
	_after(Happening.REPAIRED)
	return true


func start_screw(at: Vector2) -> bool:
	return phase == Phase.PANEL and screws.start(at)


func finish_screw(seconds: float) -> PanelScrews.Result:
	if not screws.is_driving():
		return PanelScrews.Result.NOWHERE
	last_screw = screws.release(seconds)
	_after(Happening.SCREWED)
	return last_screw


## Cut the panel off one bay to see what is behind it.
func cut_open(bay: int) -> bool:
	if phase != Phase.WINTER or bay < 0 or bay >= RoomPlan.BAYS or bay in opened:
		return false
	opened.append(bay)
	cuts += 1
	last_bay = bay
	if not bay in patches:
		patches.append(bay)
	_after(Happening.CUT_OPEN)
	return true


## Cut in at a stain. On the back wall that opens the whole bay.
func cut_at_stain(fault: OfficeFault) -> bool:
	if phase != Phase.WINTER or not fault in stains():
		return false
	if fault.place == OfficeFault.Place.BACK:
		return cut_open(fault.bay())
	fault.opened = true
	cuts += 1
	_after(Happening.CUT_OPEN)
	return true


func has_power() -> bool:
	return office.circuit_works and screws.cable_hits.is_empty()


## Everything still wrong: cold bays, cracks, the cable and what earlier stages left behind.
func troubles() -> int:
	return (
		shell.cold_bays().size()
		+ shell.open_gaps().size()
		+ screws.cable_hits.size()
		+ int(not office.circuit_works)
		+ office.faults_left().size()
	)


## True when the player changed something since last January.
func needs_new_test() -> bool:
	var cut_in := func(fault: OfficeFault) -> bool: return fault.opened
	return (
		phase == Phase.WINTER
		and (not opened.is_empty() or temperature != shell.warmth() or office.faults.any(cut_in))
	)


func can_move_on() -> bool:
	match phase:
		Phase.INSULATE:
			return _can_call_crew() or crew_done
		Phase.PANEL:
			return screws.ready_for_crew() and not screws.is_driving()
		Phase.DONE:
			return false
	return true


func move_on() -> bool:
	if not can_move_on():
		return false
	match phase:
		Phase.INSULATE:
			if not crew_done:
				return _call_crew()
			phase = Phase.SEAL
		Phase.SEAL:
			phase = Phase.LAST_LOOK
		Phase.LAST_LOOK:
			phase = Phase.PANEL
			_after(Happening.CLOSED)
			return true
		Phase.PANEL:
			screws.crew_finishes()
			phase = Phase.WINTER
			temperature = shell.warmth()
			_after(Happening.WINTER)
			return true
		Phase.WINTER:
			if not needs_new_test():
				phase = Phase.DONE
				_after(Happening.PASSED)
				return true
			# Close what was cut, and let another January find what is left.
			opened.clear()
			for fault in office.faults:
				fault.opened = false
			temperature = shell.warmth()
			_after(Happening.WINTER)
			return true
	_after(Happening.MOVED_ON)
	return true


func _can_reach_fault(fault: OfficeFault) -> bool:
	if phase in [Phase.PANEL, Phase.DONE]:
		return false
	if fault.place == OfficeFault.Place.BACK:
		return can_reach(fault.bay())
	return not is_closed() or fault.opened


func _remember(bay: int) -> void:
	last_bay = bay
	if shell.batts[bay].has_cable:
		_sample_cable = bay
	else:
		_sample_plain = bay


func _after(what: Happening) -> void:
	happened.emit(what)
	changed.emit()
