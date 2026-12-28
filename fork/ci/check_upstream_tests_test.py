#!/usr/bin/env python3
"""Tests for check_upstream_tests.py."""

__copyright__ = """
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
"""

import unittest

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
        self.assertEqual(check.describe(diff), "text")

    def test_errors(self) -> None:
        other = ERROR.replace("ImplIsOrphan", "SemanticsTodo")
        diff = f"+{ERROR}\n+{ERROR}\n-{other}\n"
        self.assertEqual(
            check.describe(diff), "errors +ImplIsOrphan*2 -SemanticsTodo*1"
        )


class RecordTest(unittest.TestCase):
    def test_same(self) -> None:
        record = check.parse("# c\na.carbon code\nb.carbon errors +X*1 # why\n")
        found = {"a.carbon": "code", "b.carbon": "errors +X*1"}
        self.assertEqual(check.compare(record, found), [])
        self.assertEqual(check.parse(check.render(record, found)), record)

    def test_new_gone_and_changed(self) -> None:
        record = check.parse("a.carbon code\nb.carbon errors +X*1 # why\n")
        found = {"b.carbon": "errors +X*2", "c.carbon": "text"}
        self.assertEqual(len(check.compare(record, found)), 3)

    def test_reason_is_needed(self) -> None:
        found = {"b.carbon": "errors +X*2"}
        old = check.parse("b.carbon errors +X*1 # why\n")
        text = check.render(old, found)
        self.assertIn("errors +X*2 # TODO", text)
        self.assertEqual(len(check.compare(check.parse(text), found)), 1)


if __name__ == "__main__":
    unittest.main()
