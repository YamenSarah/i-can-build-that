#!/usr/bin/env python3
"""Change log fragments.

  changelog.py check [--base origin/staging]   validate fragments; with --base, also
                                               require one and protect CHANGELOG.md
  changelog.py release 0.1.0 [--date YYYY-MM-DD]  gather fragments into CHANGELOG.md
"""
import argparse
import datetime
import re
import subprocess
import sys
from pathlib import Path

ORDER = ("Added", "Changed", "Deprecated", "Removed", "Fixed", "Security")
MARK = "## [Unreleased]"


def fragments(root):
    return sorted(p for p in (root / "changelog.d").glob("*.md") if p.name != "README.md")


def parse(text):
    """Return ({heading: [entry, ...]}, [problem, ...])."""
    sections, found, head = {}, [], None
    for n, line in enumerate(text.splitlines(), 1):
        if line.startswith("### "):
            head = line[4:].strip()
            if head not in ORDER:
                found.append(f"line {n}: heading '{head}' is not one of {', '.join(ORDER)}")
            sections.setdefault(head, [])
        elif line.startswith("- "):
            if head is None:
                found.append(f"line {n}: entry sits above any heading")
                continue
            if not re.match(r"- \*\*[^*]+\*\*", line):
                found.append(f"line {n}: start the entry with a bold one-line summary")
            sections[head].append(line)
        elif line.startswith("  ") and line.strip() and head and sections[head]:
            sections[head][-1] += "\n" + line
        elif line.strip():
            found.append(f"line {n}: expected '### Heading', '- **Summary.**' or an indented line")
    found += [f"'{h}' has no entries" for h, e in sections.items() if not e]
    if not sections:
        found.append("no entries")
    return sections, found


def git(root, *args):
    return subprocess.run(["git", "-C", str(root), *args], check=True,
                          capture_output=True, text=True).stdout


def check(root, base=None):
    # Releases gather only the top level of changelog.d/, so a nested file would be lost.
    found = [f"{p.relative_to(root).as_posix()}: move it out of the subfolder, into changelog.d/"
             for p in sorted((root / "changelog.d").glob("*/**/*.md"))]
    for p in fragments(root):
        found += [f"{p.name}: {m}" for m in parse(p.read_text(encoding="utf-8"))[1]]
    if base:
        try:
            git(root, "rev-parse", "--verify", f"{base}^{{commit}}")
        except subprocess.CalledProcessError:
            return found + [f"cannot find '{base}'; run 'git fetch origin' and try again"]
        spec = f"{base}...HEAD"
        changed = git(root, "diff", "--name-only", "--diff-filter=a", spec).split("\n")
        added = git(root, "diff", "--name-only", "--diff-filter=A", spec, "--", "changelog.d").split("\n")
        if not any(p.relative_to(root).as_posix() in added for p in fragments(root)):
            found.append("this branch adds no fragment in changelog.d/")
        if "CHANGELOG.md" in changed:
            found.append("CHANGELOG.md is only edited by the release command")
    return found


def release(root, version, date):
    if not re.fullmatch(r"\d+\.\d+\.\d+", version):
        return [f"'{version}' is not a version such as 0.1.0"]
    files = fragments(root)
    if not files:
        return ["no fragments to release"]
    found = check(root)
    log = root / "CHANGELOG.md"
    text = log.read_text(encoding="utf-8")
    if MARK not in text:
        found.append(f"CHANGELOG.md has no '{MARK}' heading")
    if f"## [{version}]" in text:
        found.append(f"{version} is already released")
    if found:
        return found
    merged = {h: [] for h in ORDER}
    for p in files:
        for h, entries in parse(p.read_text(encoding="utf-8"))[0].items():
            merged[h] += entries
    body = "\n\n".join(f"### {h}\n\n" + "\n".join(e) for h, e in merged.items() if e)
    log.write_text(text.replace(MARK, f"{MARK}\n\n## [{version}] - {date}\n\n{body}", 1), encoding="utf-8")
    for p in files:
        p.unlink()
    return []


def main(argv):
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", type=Path, default=Path(__file__).parent.parent)
    sub = ap.add_subparsers(dest="cmd", required=True)
    c = sub.add_parser("check")
    c.add_argument("--base")
    r = sub.add_parser("release")
    r.add_argument("version")
    r.add_argument("--date", default=datetime.date.today().isoformat())
    a = ap.parse_args(argv)
    found = check(a.root, a.base) if a.cmd == "check" else release(a.root, a.version, a.date)
    for p in found:
        print(f"changelog: {p}", file=sys.stderr)
    if not found:
        print(f"changelog: {a.cmd} ok")
    return 1 if found else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
