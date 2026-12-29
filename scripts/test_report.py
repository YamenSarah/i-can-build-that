#!/usr/bin/env python3
"""Decide whether a Godot test run really passed.

Usage: test_report.py LOG JUNIT_XML

Godot and its test add-ons can exit 0 although a script failed to load or no
test ran, so this reads the log and the report and trusts neither alone.
"""
import re
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

BAD = re.compile(r"SCRIPT ERROR|Parse Error|Failed to load script", re.IGNORECASE)


def problems(log, report):
    found = [f"log: {line.strip()}" for line in log.splitlines() if BAD.search(line)]
    try:
        root = ET.fromstring(report)
    except ET.ParseError as e:
        return found + [f"report is not valid XML: {e}"]
    cases = list(root.iter("testcase"))
    if not cases:
        found.append("no test ran")
    for case in cases:
        if case.find("failure") is not None or case.find("error") is not None:
            found.append(f"failed: {case.get('classname', '')} {case.get('name', '')}".strip())
    return found


def main(argv):
    if len(argv) != 2:
        print(__doc__, file=sys.stderr)
        return 2
    try:
        log, report = (Path(a).read_text(encoding="utf-8", errors="replace") for a in argv)
    except OSError as e:
        print(f"tests: {e}", file=sys.stderr)
        return 1
    found = problems(log, report)
    for p in found:
        print(f"tests: {p}", file=sys.stderr)
    if not found:
        print("tests: ok")
    return 1 if found else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
