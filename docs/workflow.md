# Workflow

## Branches and releases

- `main` is what has been released. `staging` is where work comes together. Work branches are `<area>/<topic>`, cut from `staging`. A branch name that a tool assigns, such as `claude/...`, is fine too.
- Pull requests go into `staging`. A release is a `release/<version>` pull request into `staging`, then `staging` into `main`.
- **Merging into `staging` (D-010):** agents may merge their own pull request once the checks pass on the latest commit and a code review has been run and its findings handled.
- **Releases to `main` need Yamen**, each time.

## Areas

One agent works in an area at a time. If a change must cross into another area, keep it small and say so in the pull request.

| Area | Owns | Covers |
| --- | --- | --- |
| `rules` | `src/model/`, `src/level/`, `tests/rules/` | How weight travels, the plan, the level's rules and its words |
| A stage, such as `walls` | `src/stages/<id>/` and its tests | One stage of the build, rules and 3D together. See `stages.md` |
| `world` | `src/view/`, `src/ui/`, `src/game/`, `src/menu/`, `src/onboarding/`, `scenes/`, `shaders/`, `assets/`, `tests/scenes/`, `tests/playthrough/` | Everything seen and touched |
| `content` | `shared/` | The features list, and game data later |
| `tooling` | `scripts/`, `tools/`, `.github/`, `docs/`, `changelog.d/`, `addons/`, and files at the top level, including `project.godot` | Checks, CI, conventions, engine settings |

Every branch adds its own note in `changelog.d/` and moves its own feature's status in `shared/`.

## Scenes

- Say in the pull request which scenes you changed. Two branches should not edit the same scene at once.
- Keep scenes small, and build large ones from instanced smaller scenes.
- Do not merge a conflicted scene by hand unless the conflict is a line or two. Take one side whole, then redo the other change in the editor.
- After any scene merge, open the scene and run the checks before committing.
- Move and rename files inside the Godot editor, so references and `.uid` files follow.

## Definition of done

1. `scripts/check.sh` passes, and CI passes on the latest commit.
2. A change log note is in `changelog.d/`.
3. `shared/features.json` shows the feature's true status.
4. Tests sit at the right level, as `docs/testing.md` describes.
5. A code review has been run and its findings handled.
6. The pull request template is filled in, with screenshots for anything visible.

## Features list

`shared/features.json` is the master copy. `desc` is written for players; `note` is internal. Whoever does the work moves the status:

`exploring` → `planned` → `building` → `review` → `staging` → `live`, and `retired` when removed.

`exploring` means Yamen has not approved it. `since` is the version a feature first shipped in, or is due to ship in while on staging. `python3 scripts/features.py --table` prints the table for the hub.
