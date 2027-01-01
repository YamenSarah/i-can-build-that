# I Can Build That

A home-building game where you build from finished plans and find out why each piece is there. It is for curious adults, would-be DIYers and teens.

The first build is a small backyard office, in nine stages from bare ground to furniture. The game opens on a menu with your office behind it. A short **practice bench** teaches the moves, and then the stages begin. The first one made was the **window wall**, part of stage 3. You frame the wall from the plan, set the roof on it, watch it fail, and work out the fix.

## Play it

1. Install [Godot 4.8](https://godotengine.org/download) (the standard version).
2. Open `project.godot` in Godot and press F5.

| | Mouse | Touch |
|---|---|---|
| Build or pull a piece | Click | Tap |
| Look around | Drag | Drag |
| Zoom | Wheel | Pinch |

### In a browser

`tools/web_build.sh` builds the web version into `build/web`. It needs Godot's web export template. It has to be opened from a web server, not straight from the folder. Builds for feedback are published as a private Claude page.

## How it is put together

| Folder | What is there |
|---|---|
| `src/model` | How weight travels through wood. No graphics. |
| `src/level` | Plans and rules that stages share. No graphics. |
| `src/game` | Runs the stages in order and hands each one what the last left behind |
| `src/menu` | The main menu, saving, and moving between the menu and the stages |
| `src/onboarding` | The practice bench that new players start with |
| `src/stages` | One folder per stage: its rules, its words and its 3D. See [docs/stages.md](docs/stages.md). |
| `src/yard` | The tool chest and the material counts |
| `src/view`, `src/ui`, `shaders` | The 3D walls, people, camera, weight view, buttons and sound |
| `sounds` | Made from scratch by `tools/make_sounds.py`; edit that, not the files |
| `tests` | Rules, scenes and a full playthrough |
| `scripts`, `tools` | Checks, tests and screenshots |
| `shared`, `changelog.d` | The features list, and one note per change |

All sizes are real, in inches. The strength and roof numbers are simplified for teaching and are not engineering values. A working builder should review `src/level/wall_plan.gd` and `src/stages/walls/window_wall_text.gd`.

## Tests

```
tools/test.sh          # everything
tools/test.sh rules    # just the rules, in a second or two
```

Before a review, run `scripts/check.sh`. It adds lint, format and the project's own checks, and it is what GitHub runs. It needs `pip install gdtoolkit==4.8.0`. See [docs/testing.md](docs/testing.md) and [docs/workflow.md](docs/workflow.md).

On Windows, run these in Git Bash with `GODOT_BIN` set to your Godot program. GitHub runs all of it on every push.

The playthrough compares two small pictures with saved ones. After a deliberate visual change, run `UPDATE_BASELINES=1 tools/test.sh playthrough` and commit the new pictures.

Tests use [GdUnit4](https://github.com/godot-gdunit-labs/gdUnit4), included in `addons/gdUnit4` from commit `264f025` with its own tests removed. That is its development version, because the latest release (6.2.3) does not list Godot 4.8 yet.
