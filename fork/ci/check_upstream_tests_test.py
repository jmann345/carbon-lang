#!/usr/bin/env python3
"""Tests for check_upstream_tests.py."""

__copyright__ = """
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
"""

import sys
import unittest
from unittest import mock

import check_upstream_tests as check

ERROR = "// CHECK:STDERR:  · ┗━━┫ error: no [ImplIsOrphan]"


class DescribeTest(unittest.TestCase):
    def test_code(self) -> None:
        diff = "--- a/x\n+++ b/x\n-// CHECK:STDOUT: a\n+// CHECK:STDOUT: b\n"
        self.assertEqual(check.describe(diff), "code")

    def test_moved_message_is_code(self) -> None:
        old = "// CHECK:STDERR:  ╭─┤ x.carbon:[[@LINE+3]]:1"
        diff = f"-{old}\n+{old.replace('+3', '+4')}\n"
        self.assertEqual(check.describe(diff), "code")

    def test_reworded(self) -> None:
        diff = f"-{ERROR}\n+{ERROR.replace('no', 'orphan')}\n"
        kind = check.describe(diff)
        self.assertRegex(kind, "^text [0-9a-f]{12}$")
        self.assertNotEqual(kind, check.describe(diff.replace("orphan", "o")))

    def test_errors(self) -> None:
        other = ERROR.replace("ImplIsOrphan", "SemanticsTodo")
        diff = f"+{ERROR}\n+{ERROR}\n-{other}\n"
        self.assertEqual(
            check.describe(diff), "errors +ImplIsOrphan*2 -SemanticsTodo*1"
        )

    def test_error_moves_to_another_line(self) -> None:
        diff = f"-{ERROR}\n fn F();\n // --- b.carbon\n+{ERROR}\n fn G();\n"
        self.assertEqual(
            check.describe(diff), "errors +ImplIsOrphan*1 -ImplIsOrphan*1"
        )


class MeasureTest(unittest.TestCase):
    def run_command(self, code: str) -> tuple[dict[str, str], list[str]]:
        calls = []

        def git(*args: str) -> str:
            calls.append(args[0])
            return ""

        with (
            mock.patch.object(check, "git", git),
            mock.patch.object(check, "testdata", lambda _: ["t"]),
            mock.patch("builtins.print"),
        ):
            try:
                return check.measure("c", [sys.executable, "-c", code]), calls
            finally:
                self.assertEqual(calls[-2:], ["rm", "checkout"])

    def test_crash(self) -> None:
        with self.assertRaisesRegex(SystemExit, "exit code 3"):
            self.run_command("import sys; sys.exit(3)")

    def test_unwritten(self) -> None:
        text = "`a/b.carbon` is NOAUTOUPDATE and its output doesn't match"
        found, _ = self.run_command(f"print({text!r})")
        self.assertEqual(found, {"a/b.carbon": "unwritten"})


class RecordTest(unittest.TestCase):
    def test_same(self) -> None:
        record = check.parse("# c\na.carbon code\nb.carbon errors +X*1 # why\n")
        found = {"a.carbon": "code", "b.carbon": "errors +X*1"}
        self.assertEqual(check.compare(record, found), [])
        self.assertEqual(check.parse(check.render(record, found)), record)

    def test_new_gone_and_changed(self) -> None:
        record = check.parse("a.carbon code\nb.carbon errors +X*1 # why\n")
        found = {"b.carbon": "errors +X*2", "c.carbon": "text 12"}
        self.assertEqual(len(check.compare(record, found)), 3)

    def test_reason_is_needed(self) -> None:
        found = {"b.carbon": "errors +X*2"}
        old = check.parse("b.carbon errors +X*1 # why\n")
        text = check.render(old, found)
        self.assertIn("errors +X*2 # TODO", text)
        self.assertEqual(len(check.compare(check.parse(text), found)), 1)


if __name__ == "__main__":
    unittest.main()
