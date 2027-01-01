# Writing a stage

The office is built in nine stages, listed in `src/game/stage_list.gd`. `BuildGame` (`scenes/build.tscn`) runs them one after another on the same site, with one camera, one set of buttons and one sound player. The game opens in `scenes/game.tscn`, which shows the menu, starts `BuildGame` and saves after each stage.

## Files

Everything for a stage goes in `src/stages/<id>/`. The ids are `base`, `floor`, `walls`, `bracing`, `roof`, `weather`, `power`, `close_up` and `finish`. Two file names matter, and the game finds them by itself:

| File | What it is |
| --- | --- |
| `stage.gd` | The playable stage. Extends `Stage`. Once it exists, the stage is in the game. |
| `built.gd` | The stage's finished work, for later stages to stand on. Extends `StageBuilt`, and draws in `show_state(state)`. |

Put rules in plain classes beside them, without nodes, and test those in `tests/rules/`. `stage.gd` only connects rules to what is seen. `src/stages/walls/` is a full example. Sizes come from `OfficeSizes`.

## A small stage

```gdscript
class_name BaseStage
extends Stage

var job := RakeJob.new()


func begin() -> void:
	camera.go_to(Vector3(0, 0.2, -1), 0.0, deg_to_rad(-22.0), 5.0)
	add_child(GravelView.new(job))
	_refresh()


func wants_stroke(_at: Vector2) -> bool:
	return not job.is_level()


func stroke_moved(at: Vector2) -> void:
	job.rake(camera.project_ray_normal(at))
	_refresh()


func next() -> void:
	finish({"tilt": job.tilt})


func _refresh() -> void:
	hud.set_message("Rake until the bubble is in the middle.")
	hud.set_tools([ToolChoice.make(&"rake", "Rake")], &"rake")
	hud.set_next("Finish the base" if job.is_level() else "")
```

## What a stage can use

`state`, `camera`, `hud`, `sounds` and `earlier` are ready when `begin()` runs. `earlier` holds what earlier stages built, one child per stage id, so a stage inside the room can hide the walls in its way. Use `_process` for time. Nothing is sent to a stage after it finishes.

| Override | When it runs |
| --- | --- |
| `tap(at)` | A tap on the site. `Picker.pick` finds what is there. |
| `press(at)` | A finger lands while `camera.held_still` is on. For quick, timed taps. |
| `wants_stroke(at)` | A finger lands. Say yes to take the drag or the hold, or no to let it turn the camera. |
| `stroke_started/moved/ended(at)` | Follows that finger. It starts at once, before any movement, and always ends. |
| `choose_tool(id)`, `test()`, `next()`, `rewind()`, `show_flow(on)`, `shortcut()` | The matching button |

| Call on `hud` | What it shows |
| --- | --- |
| `set_message(text)` | The line at the top |
| `set_goals(text)` | A short list under the stage's name |
| `set_tools(choices, chosen)` | The tool tray |
| `set_main(label)` | The one orange button, which calls `test()` |
| `set_next(label)` | The button that moves on, which calls `next()` |
| `set_rewind(shown, usable)` | Rewind |
| `set_flow(label, usable)` | The view of what moves through the building, such as "Weight view" or "Water view". Ask `hud.is_flow_on()` when you redraw. |
| `set_notes(notes, nothing_yet)` | Notebook entries, as `[title, text]` pairs |
| `set_shortcut(label)` | An extra notebook button, for testing |
| `wait_with(text)` | Only a message, while something plays out |

An empty label hides a button. Set everything again after each change; it is cheap. For other panels and buttons, use `UiKit`.

## Tools and materials

The chest and the stacks beside the office fill themselves from the stage's id. To change what is in them, edit `src/yard/tool_list.gd` (what each tool does in each stage) or `src/yard/material_list.gd` (the counts, worked out from `OfficeSizes`). When a tool in your tray is a real one, give its `ToolChoice` the id it has in `ToolList`, such as `&"hammer"`. Then picking it up from the chest chooses it in the tray. The stage is paused while the player is over there, so time things with `_process` or the stage's own tweens. `get_tree().create_timer()` keeps running. Keep the space around `Yard.AT` clear.

## Handing on the building

End with `finish({"tilt": 2.0})`. Later stages read it with `state.fact(&"base", "tilt", 0.0)`. Always give a default that stands for sound work, because any stage can be opened by itself. Facts are saved as JSON, so use only text, true or false, numbers, lists and dictionaries with text keys. Numbers come back from a save as decimals.

Before a stage begins, the game draws `built.gd` for every earlier stage. So a stage draws only its own parts, and everything a later stage should still see belongs in `built.gd`.

## Testing one

`StageSteps.open(self, &"walls")` in a test opens one stage the way the game does. Pass a `BuildState` to say what earlier stages left behind.
