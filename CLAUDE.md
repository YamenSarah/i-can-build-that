# I Can Build That

A fun and educational home-building game for curious adults, would-be DIYers and teens. Players build from finished plans and find out why each piece is there. Built in Godot 4.8, tested on PC and iOS.

## Start here

- [Project hub](https://claude.ai/artifact/PFtq1Gy2KmyEkeAPTQpUZj): documents, decision log, open decisions, features
- `docs/workflow.md`: branches, areas, scenes, definition of done
- `docs/stages.md`: how to write a stage, and the shared buttons and words
- `docs/testing.md`: what to test and how
- `README.md`: how to play, and how the code is put together

Read the decision log before proposing a change of direction. If a choice is Yamen's and is not logged there, ask; do not settle it in code.

## Commands

- `scripts/check.sh`: run before every review. CI runs the same. Needs Godot 4.8 and `pip install gdtoolkit==4.8.0`; set `GODOT_BIN` if Godot is not on your PATH as `godot`.
- `tools/test.sh rules`: just the rule tests, while you work.
- `scripts/screenshot.sh res://scenes/build.tscn <name>`: saves a picture of a scene in `reports/`.
- `godot --path . --fixed-fps 60 -s res://tools/shots.gd -- <folder>`: plays the window wall and saves a picture of each step.
- `python3 scripts/changelog.py release <version>`: release only.

## Rules that are easy to break

- **Keep rules free of graphics.** `src/model`, `src/level` and the rules classes in `src/stages` never use nodes, so rule tests stay fast.
- **Strength and roof numbers are teaching values.** No builder has reviewed them. Do not present them as engineering.
- **The look is a living blueprint (D-012).** What is not built is chalk lines on blue, and turns into real material when built. Get pieces, lines and lettering from `src/view/blueprint.gd`, and never draw something as real before it is built. Orange is kept for weight and the main button.
- **Design for touch** as well as mouse. *(Proposed, not confirmed by Yamen.)*
- **Building parts are made in code at exact sizes**, in inches. *(Proposed.)*
- **Higgsfield uses Yamen's credits.** Ask before spending them.
- **Commit `.uid` and `.import` files; never commit `.godot/`.** If you move a script outside the Godot editor, move its `.uid` file too.
- **One branch per scene at a time.** Scene files merge badly.
- **Never edit `addons/`** except to update an add-on.

## Every change

Add a note in `changelog.d/`, update `shared/features.json` if a status changed, and meet the definition of done in `docs/workflow.md`. Never edit `CHANGELOG.md` by hand.
