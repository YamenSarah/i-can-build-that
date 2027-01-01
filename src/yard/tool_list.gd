class_name ToolList
extends RefCounted
## Every tool the office needs, and what each stage does with it. Adapted from real studio and
## shed builds; a working builder should check it.

## Name and general job, in the order the chest holds them. Long ones hang on the rack.
const TOOLS: Dictionary[StringName, Array] = {
	&"shovel": ["Shovel", "Moves gravel and soil."],
	&"rake": ["Rake", "Spreads gravel and drags high spots into low ones."],
	&"tamper": ["Hand tamper", "Packs gravel down so it can't settle later."],
	&"level": ["Level", "Its bubble sits in the middle when something is flat or upright."],
	&"ladder": ["Ladder", "Gets you to the roof. Keep three points of contact."],
	&"tape": ["Tape measure", "Measures. Measure twice, because you can only cut once."],
	&"square": ["Speed square", "Draws square lines and roof angles."],
	&"pencil": ["Pencil", "Marks the cut. A sharp line makes a good cut."],
	&"chalk_line": ["Chalk line", "Snaps a long straight line between two points."],
	&"hammer": ["Hammer", "Drives nails, and pulls out the bent ones."],
	&"nail_gun": ["Nail gun", "Fires a framing nail with one pull."],
	&"finish_nailer": ["Finish nailer", "Fires thin nails that barely show."],
	&"drill": ["Drill driver", "Drills holes and drives screws."],
	&"long_bit": ["Long drill bit", "Reaches through several studs in a row."],
	&"screwdriver": ["Screwdriver", "Tightens small screws without overdoing it."],
	&"circular_saw": ["Circular saw", "Cuts lumber and panels to length."],
	&"handsaw": ["Handsaw", "Finishes the corners a round blade can't reach."],
	&"drywall_saw": ["Drywall saw", "Cuts holes in wall panels for boxes."],
	&"utility_knife": ["Utility knife", "Cuts shingles, insulation and wall panels."],
	&"stapler": ["Stapler", "Tacks down roof underlayment and wrap."],
	&"wire_stripper": ["Wire stripper", "Takes the cover off a wire without nicking the copper."],
	&"tester": ["Voltage tester", "Lights up near live power. Use it before you touch a wire."],
	&"caulk_gun": ["Caulk gun", "Lays an even line of glue or sealant."],
	&"taping_knife": ["Taping knife", "Spreads joint compound flat over the seams."],
	&"roller": ["Paint roller", "Covers a wall quickly."],
	&"brush": ["Paint brush", "Cuts in the edges a roller can't reach."],
	&"tapping_block": ["Tapping block", "Lets you knock floor planks tight without chipping them."],
}

## What each tool does in each stage.
const USES: Dictionary[StringName, Dictionary] = {
	&"base":
	{
		&"shovel": "Spread the gravel over the pad.",
		&"rake": "Rake it until the bubble is in the middle.",
		&"tamper": "Pack it down, a layer at a time.",
		&"level": "Check the pad and the skids both ways.",
		&"tape": "Measure corner to corner. Equal diagonals mean the pad is square.",
	},
	&"floor":
	{
		&"hammer": "Nail the joists to the rim.",
		&"drill": "Screw the floor sheets to the joists.",
		&"square": "Mark where each joist goes.",
		&"caulk_gun": "Run a line of glue on every joist, so the floor won't squeak.",
		&"tape": "Set the joists 16 inches apart.",
		&"level": "Check the frame before the sheets go on.",
	},
	&"walls":
	{
		&"circular_saw": "Cut the jack studs and the header.",
		&"nail_gun": "Nail the plates to the studs once you've learned by hand.",
		&"pencil": "Mark each stud's place on the plates.",
		&"tape": "Measure the opening and the studs.",
		&"square": "Draw a square line for each cut.",
		&"hammer": "Drive the first nails by hand.",
		&"level": "Check that the wall stands straight up.",
	},
	&"bracing":
	{
		&"chalk_line": "Snap a line over each hidden stud, so no nail misses.",
		&"nail_gun": "Nail the panels: close together at the edges, wider in the middle.",
		&"circular_saw": "Cut the panels around the openings.",
		&"tape": "Measure the panels and the nail spacing.",
	},
	&"roof":
	{
		&"handsaw": "Finish the notch where the rafter sits on the wall.",
		&"ladder": "Get up to the plates and the roof.",
		&"circular_saw": "Cut the rafters, and start the notch.",
		&"square": "Lay out the roof's angle on the first rafter.",
		&"pencil": "Trace the first rafter onto all the others.",
		&"hammer": "Nail the metal clips.",
		&"nail_gun": "Nail down the roof sheets.",
	},
	&"weather":
	{
		&"utility_knife": "Cut the flashing and the shingles.",
		&"stapler": "Tack down the roof underlayment.",
		&"hammer": "Nail the shingles.",
		&"level": "Set the door and windows straight before you fasten them.",
		&"caulk_gun": "Seal behind the window's edge.",
		&"ladder": "Get up to the roof.",
	},
	&"power":
	{
		&"long_bit": "Drill through the middle of the studs.",
		&"wire_stripper": "Bare the ends of the wires.",
		&"tester": "Make sure the power is off before you touch anything.",
		&"screwdriver": "Connect the outlets and the switch.",
		&"drill": "Turn the long bit.",
		&"hammer": "Nail up the boxes and the metal plates.",
	},
	&"close_up":
	{
		&"drywall_saw": "Cut the holes for the outlets.",
		&"taping_knife": "Cover the seams and the screw heads.",
		&"drill": "Drive the screws until they dimple the paper.",
		&"utility_knife": "Cut the insulation to fit, and score the panels.",
		&"tape": "Measure each bay.",
	},
	&"finish":
	{
		&"roller": "Paint the walls.",
		&"brush": "Paint the corners and edges first.",
		&"tapping_block": "Knock each plank tight to the last.",
		&"finish_nailer": "Fix the trim.",
		&"tape": "Measure the trim.",
		&"utility_knife": "Trim the underlay.",
		&"caulk_gun": "Fill the gap between the trim and the wall.",
	},
}


static func all() -> Array[ToolInfo]:
	var found: Array[ToolInfo] = []
	for id in TOOLS:
		found.append(find(id))
	return found


static func find(id: StringName) -> ToolInfo:
	if not TOOLS.has(id):
		return null
	var info := ToolInfo.new()
	info.id = id
	info.name = TOOLS[id][0]
	info.job = TOOLS[id][1]
	for stage in USES:
		if USES[stage].has(id):
			info.stages.append(stage)
	info.first_stage = info.stages[0]
	return info


static func used_in(stage: StringName) -> Array[StringName]:
	var found: Array[StringName] = []
	found.assign(USES.get(stage, {}).keys())
	return found


static func use(id: StringName, stage: StringName) -> String:
	return USES.get(stage, {}).get(id, "")
