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


CHECK = "toolchain/check/testdata/a.carbon"


class DescribeTest(unittest.TestCase):
    def test_code(self) -> None:
        old = "// CHECK:STDOUT: a\nfn F();\n"
        new = "// CHECK:STDOUT: b\n// CHECK:STDOUT: c\nfn F();\n"
        self.assertEqual(check.describe(CHECK, old, new), "code")

    def test_position(self) -> None:
        message = "// CHECK:STDERR:  ╭─┤ x.carbon:[[@LINE+{}]]:1\n"
        source = "fn F();\nfn G();\n"
        old = message.format(1) + source
        # The same line, with more output in between.
        same = message.format(2) + "// CHECK:STDOUT: a\n" + source
        self.assertEqual(check.describe(CHECK, old, same), "code")
        for new in (
            message.format(2) + source,
            old.replace("x.carbon", "y.carbon"),
        ):
            self.assertRegex(check.describe(CHECK, old, new), " text$")

    def test_output(self) -> None:
        # The errors of the language server are on standard output.
        old = '// CHECK:STDOUT: "message": "bad",\nfn F();\n'
        new = "// CHECK:STDOUT: \nfn F();\n"
        self.assertEqual(check.describe(CHECK, old, new), "code")
        server = "toolchain/language_server/testdata/a.carbon"
        self.assertRegex(check.describe(server, old, new), " text$")

    def test_reworded(self) -> None:
        old = f"{ERROR}\nfn F();\n"
        kind = check.describe(CHECK, old, old.replace("no", "orphan"))
        self.assertRegex(kind, "^[0-9a-f]{12} text$")
        self.assertNotEqual(
            kind, check.describe(CHECK, old, old.replace("no", "o"))
        )

    def test_errors(self) -> None:
        other = ERROR.replace("ImplIsOrphan", "SemanticsTodo")
        self.assertRegex(
            check.describe(
                CHECK, f"{other}\nfn F();\n", f"{ERROR}\n{ERROR}\nfn F();\n"
            ),
            r" errors \+ImplIsOrphan\*2 -SemanticsTodo\*1$",
        )

    def test_extra_error_on_another_line(self) -> None:
        # The counts are equal, and the hash is not.
        old = "fn F();\nfn G();\n"
        first = check.describe(CHECK, old, f"{ERROR}\n{old}")
        second = check.describe(CHECK, old, f"fn F();\n{ERROR}\nfn G();\n")
        self.assertEqual(first.split()[1:], second.split()[1:])
        self.assertNotEqual(first, second)

    def test_error_moves_to_an_equal_line_of_another_file(self) -> None:
        # The messages are longer than the source between the two places, so a
        # diff would show the source as moved and the messages as unchanged.
        block = f"{ERROR}\n" + "// CHECK:STDERR: x\n" * 9
        split = "fn F();\n// --- b.carbon\nfn F();\n"
        self.assertRegex(
            check.describe(
                CHECK, block + split, split[:-8] + block + split[-8:]
            ),
            r" errors \+ImplIsOrphan\*1 -ImplIsOrphan\*1$",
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

    def test_file_that_is_not_updated(self) -> None:
        # Copied from the output of an update.
        line = (
            "  - `toolchain/driver/testdata/fail_output_is_directory.carbon` "
            "is NOAUTOUPDATE and its output doesn't match expectations."
        )
        with self.assertRaisesRegex(SystemExit, "fail_output_is_directory"):
            self.run_command(f"print({line!r})")


class RecordTest(unittest.TestCase):
    def test_same(self) -> None:
        record = check.parse(
            "# c\na.carbon code\nb.carbon 1a errors +X*1 # why\n"
        )
        found = {"a.carbon": "code", "b.carbon": "1a errors +X*1"}
        self.assertEqual(check.compare(record, found), [])
        self.assertEqual(check.parse(check.render(record, found)), record)

    def test_new_gone_and_changed(self) -> None:
        record = check.parse("a.carbon code\nb.carbon 1a errors +X*1 # why\n")
        found = {"b.carbon": "1a errors +X*2", "c.carbon": "1a text"}
        self.assertEqual(len(check.compare(record, found)), 3)

    def test_reason_is_needed(self) -> None:
        found = {"b.carbon": "1a errors +X*2"}
        old = check.parse("b.carbon 1a errors +X*1 # why\n")
        text = check.render(old, found)
        self.assertIn("1a errors +X*2 # TODO", text)
        self.assertEqual(len(check.compare(check.parse(text), found)), 1)


if __name__ == "__main__":
    unittest.main()
