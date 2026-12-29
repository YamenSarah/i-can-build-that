import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent.parent))
import changelog  # noqa: E402
import features  # noqa: E402

GOOD = "### Added\n\n- **New crane.** It lifts beams.\n  More detail.\n"


class ChangelogTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        (self.root / "changelog.d").mkdir()
        (self.root / "changelog.d/README.md").write_text("how to")
        (self.root / "CHANGELOG.md").write_text("# Changelog\n\n## [Unreleased]\n")

    def add(self, name, text):
        (self.root / "changelog.d" / name).write_text(text)

    def test_good_fragment_passes(self):
        self.add("a.md", GOOD)
        self.assertEqual(changelog.check(self.root), [])

    def test_bad_fragments_fail(self):
        for text in ("", "- **No heading.**\n", "### Misc\n\n- **X.**\n",
                     "### Added\n\n- not bold\n", "### Added\n", "loose text\n"):
            with self.subTest(text=text):
                self.assertTrue(changelog.parse(text)[1])

    def test_release_merges_in_order_and_clears_fragments(self):
        self.add("a.md", "### Fixed\n\n- **Fix.**\n")
        self.add("b.md", GOOD)
        self.assertEqual(changelog.release(self.root, "0.1.0", "2027-01-02"), [])
        text = (self.root / "CHANGELOG.md").read_text()
        self.assertIn("## [Unreleased]\n\n## [0.1.0] - 2027-01-02", text)
        self.assertLess(text.index("### Added"), text.index("### Fixed"))
        self.assertIn("  More detail.", text)
        self.assertEqual(changelog.fragments(self.root), [])

    def test_release_refuses_bad_or_repeated_version(self):
        self.add("a.md", GOOD)
        self.assertTrue(changelog.release(self.root, "v1", "2027-01-02"))
        changelog.release(self.root, "0.1.0", "2027-01-02")
        self.add("a.md", GOOD)
        self.assertTrue(changelog.release(self.root, "0.1.0", "2027-01-03"))

    def test_base_requires_fragment_and_protects_log(self):
        def git(*a):
            subprocess.run(["git", "-C", str(self.root), "-c", "user.name=t", "-c", "user.email=t@example.com",
                            "-c", "commit.gpgsign=false", *a], check=True, capture_output=True)
        git("init", "-b", "staging")
        git("add", "."); git("commit", "-m", "base")
        git("checkout", "-b", "app/x")
        (self.root / "CHANGELOG.md").write_text("edited")
        git("commit", "-am", "edit")
        self.assertEqual(len(changelog.check(self.root, "staging")), 2)
        git("checkout", "staging", "--", "CHANGELOG.md")
        self.add("app-x.md", GOOD)
        git("add", "."); git("commit", "-m", "fix")
        self.assertEqual(changelog.check(self.root, "staging"), [])

    def test_base_allows_creating_the_log(self):
        def git(*a):
            subprocess.run(["git", "-C", str(self.root), "-c", "user.name=t", "-c", "user.email=t@example.com",
                            "-c", "commit.gpgsign=false", *a], check=True, capture_output=True)
        git("init", "-b", "staging")
        git("add", "changelog.d"); git("commit", "-m", "base")
        git("checkout", "-b", "tooling/x")
        self.add("tooling-x.md", GOOD)
        git("add", "."); git("commit", "-m", "start the log")
        self.assertEqual(changelog.check(self.root, "staging"), [])

    def start_branch(self):
        def git(*a):
            subprocess.run(["git", "-C", str(self.root), "-c", "user.name=t", "-c", "user.email=t@example.com",
                            "-c", "commit.gpgsign=false", *a], check=True, capture_output=True)
        git("init", "-b", "staging")
        git("add", "."); git("commit", "-m", "base")
        git("checkout", "-b", "docs/README")
        return git

    def test_fragment_in_a_subfolder_is_rejected(self):
        git = self.start_branch()
        (self.root / "changelog.d/docs").mkdir()
        self.add("docs/x.md", GOOD)
        git("add", "."); git("commit", "-m", "nested")
        found = changelog.check(self.root, "staging")
        self.assertTrue(any("docs/x.md" in m and "subfolder" in m for m in found), found)
        self.assertTrue(any("adds no fragment" in m for m in found), found)
        self.assertTrue(changelog.check(self.root))

    def test_fragment_name_may_end_in_readme(self):
        git = self.start_branch()
        self.add("docs-README.md", GOOD)
        git("add", "."); git("commit", "-m", "named after the branch")
        self.assertEqual(changelog.check(self.root, "staging"), [])


class FeaturesTest(unittest.TestCase):
    ok = {"id": "a-b", "area": "A", "name": "N", "status": "planned", "since": None, "desc": "D"}

    def bad(self, **change):
        return features.problems({"features": [{**self.ok, **change}]})

    def test_valid(self):
        self.assertEqual(self.bad(), [])
        self.assertEqual(self.bad(status="live", since="0.1.0"), [])

    def test_invalid(self):
        self.assertTrue(self.bad(status="done"))
        self.assertTrue(self.bad(status="live"))
        self.assertTrue(self.bad(id="Bad Id"))
        self.assertTrue(self.bad(extra=1))
        self.assertTrue(features.problems({"features": [self.ok, self.ok]}))
        self.assertTrue(features.problems([]))


if __name__ == "__main__":
    unittest.main()
