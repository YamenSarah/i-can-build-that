### Added

- **One command checks the whole project.** `scripts/check.sh` runs lint, format, the change log, the features list and every game test. GitHub runs the same script.
- **Broken scripts can no longer pass.** A new test loads every script, and the check reads Godot's log instead of trusting its exit code.
- **Working rules for the project.** `CLAUDE.md` and `docs/` cover branches, areas, tests and what counts as done, and link to the project hub.
- **A features list and change log notes.** Both are checked by script.
