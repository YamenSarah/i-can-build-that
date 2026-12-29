# Change log notes

Every branch adds one file here, named after its branch with slashes turned into dashes: branch `world/crane` adds `world-crane.md`. Separate files mean parallel branches never conflict.

```markdown
### Added

- **Cranes can lift steel beams.** Beams snap to the frame when they are close enough.
```

- Headings: Added, Changed, Deprecated, Removed, Fixed, Security. Use only the ones you need.
- Start each entry with a bold one-line summary a player could understand. Detail follows on the same line, or on lines indented two spaces.
- Internal work goes under Changed.
- Keep the files directly in this folder. A note in a subfolder is rejected, because a release would miss it.

To release, branch `release/<version>` from `staging` and run `python3 scripts/changelog.py release <version>`. It moves every note into `CHANGELOG.md` and deletes the files.
