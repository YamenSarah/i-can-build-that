#!/usr/bin/env python3
"""Validate shared/features.json. Usage: features.py [path] [--table]"""
import json
import re
import sys
from pathlib import Path

STATUSES = ("exploring", "planned", "building", "review", "staging", "live", "retired")
SHIPPED = ("staging", "live", "retired")
REQUIRED = ("id", "area", "name", "status", "since", "desc")
ALLOWED = set(REQUIRED) | {"note"}


def problems(data):
    found, seen = [], set()
    items = data.get("features") if isinstance(data, dict) else None
    if not isinstance(items, list):
        return ["top level must be {\"features\": [...]}"]
    for n, f in enumerate(items):
        if not isinstance(f, dict):
            found.append(f"entry {n}: must be an object")
            continue
        who = f.get("id") or f"entry {n}"
        found += [f"{who}: missing '{k}'" for k in REQUIRED if k not in f]
        found += [f"{who}: unknown field '{k}'" for k in sorted(set(f) - ALLOWED)]
        for k in ("id", "area", "name", "desc"):
            if k in f and not (isinstance(f[k], str) and f[k].strip()):
                found.append(f"{who}: '{k}' must be non-empty text")
        if isinstance(f.get("id"), str) and not re.fullmatch(r"[a-z0-9]+(-[a-z0-9]+)*", f["id"]):
            found.append(f"{who}: id must be lowercase words joined by dashes")
        if str(who) in seen:
            found.append(f"{who}: duplicate id")
        seen.add(str(who))
        status, since = f.get("status"), f.get("since")
        if "status" in f and status not in STATUSES:
            found.append(f"{who}: status '{status}' is not one of {', '.join(STATUSES)}")
        if status in SHIPPED and not re.fullmatch(r"\d+\.\d+\.\d+", str(since)):
            found.append(f"{who}: '{status}' needs 'since' set to a version such as 0.1.0")
    return found


def table(data):
    lines = ["| Area | Feature | What it does | Status |", "| --- | --- | --- | --- |"]
    for f in data["features"]:
        lines.append(f"| {f['area']} | {f['name']} | {f['desc']} | {f['status'].capitalize()} |")
    return "\n".join(lines)


def main(argv):
    args = [a for a in argv if not a.startswith("--")]
    path = Path(args[0]) if args else Path(__file__).parent.parent / "shared/features.json"
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError) as e:
        print(f"features: {e}", file=sys.stderr)
        return 1
    found = problems(data)
    for p in found:
        print(f"features: {p}", file=sys.stderr)
    if found:
        return 1
    print(table(data) if "--table" in argv else f"features: {len(data['features'])} entries ok")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
