# Test conventions

`scripts/check.sh` is the only entry point before a review, and CI runs the same script. Tests use GdUnit4.

## Pick the lowest level that shows the behaviour

| What you changed | Test | Where | Share |
| --- | --- | --- | --- |
| Weight, level rules, wording | Plain classes, no scene | `tests/rules/` | About 70% |
| Taps, drags, how nodes work together | The real scene, with simulated input | `tests/scenes/` | About 20% |
| A whole level | A scripted player, plus two small saved pictures | `tests/playthrough/` | About 10% |
| Layout, art, lighting | Screenshot, looked at by a person | `scripts/screenshot.sh` | |
| The features list and change log | Validation script | `scripts/tests/` | |
| Fun, clarity, frame rate, real touch | A person, on a PC and an iPhone at milestones | In the pull request | |

Test files are named `*_test.gd`.

## Rules

- **Keep rules out of nodes.** Put them in plain classes that a rule test can create without a scene.
- **Time and chance are passed in.** Rules take the time step and a seeded `RandomNumberGenerator`; they never read the clock or a global random source.
- **An exit code is not proof.** With no tests to run, GdUnit4 exits 0. `scripts/test_report.py` also reads the log and requires that at least one test ran. Do not bypass it.
- **An import is not proof either.** `tests/rules/scripts_load_test.gd` loads every script, so one that does not parse fails the check.
- **Pin versions.** Godot, GdUnit4 and gdtoolkit change together, in a pull request of their own.

## Formatting

`gdlint` covers every script; its settings are in `gdlintrc`. `gdformat` skips the files in `scripts/format-later.txt`, which were written before the check existed. When you change one of them, format it and delete its line. Add nothing to that list.

## Pictures

- Pictures from different renderers differ slightly, so always use the Compatibility renderer, as the game does.
- Attach before and after pictures to the pull request for anything visible.
- After a deliberate visual change, run `UPDATE_BASELINES=1 tools/test.sh playthrough`, look at the new pictures, then commit them.

## When a test fails

Fix the cause. Never skip, delete or loosen a test to get a pass, and never accept a new picture without looking at it.
