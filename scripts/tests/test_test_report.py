import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent.parent))
import test_report  # noqa: E402

PASS = '<testsuites><testsuite><testcase name="a"/></testsuite></testsuites>'


class TestReportTest(unittest.TestCase):
    def test_pass(self):
        self.assertEqual(test_report.problems("All tests passed", PASS), [])

    def test_failure(self):
        report = '<testsuite><testcase name="a"><failure/></testcase></testsuite>'
        self.assertTrue(test_report.problems("", report))

    def test_no_tests_ran(self):
        self.assertEqual(test_report.problems("", "<testsuites/>"), ["no test ran"])

    def test_script_error_in_a_green_run(self):
        self.assertTrue(test_report.problems("SCRIPT ERROR: Parse Error: x", PASS))

    def test_broken_or_empty_report(self):
        self.assertTrue(test_report.problems("", ""))


if __name__ == "__main__":
    unittest.main()
