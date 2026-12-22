#!/usr/bin/env python3
"""Tests for the rules of post_edit_invariants.sh that guard the oracles."""

__copyright__ = """
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
"""

# Each test sends the hook what Claude Code sends it after an edit, in a small
# repository that has the paths the hook looks at.
#
# Usage: python3 -B .claude/hooks/post_edit_invariants_test.py

import json
import subprocess
import tempfile
import unittest
from pathlib import Path

HOOK = Path(__file__).resolve().with_name("post_edit_invariants.sh")
LICENSE = "// Part of the Carbon Language project\n"
GOLDEN = "toolchain/check/testdata/x.carbon"
PROGRAM = "fork/conformance/programs/x.carbon"


class HookTest(unittest.TestCase):
    def setUp(self) -> None:
        place = tempfile.TemporaryDirectory()
        self.addCleanup(place.cleanup)
        self.root = Path(place.name).resolve()
        self.write("fork/rulebook.md", "")
        self.write("fork/conformance/runner.py", "")
        self.write(GOLDEN, "fn F();\n// CHECK:STDOUT: one\n")
        self.write(PROGRAM, "fn Run() {}\n")
        self.git("init", "-q")
        self.commit()

    def git(self, *args: str) -> None:
        name = ["-c", "user.name=T", "-c", "user.email=t@example.com"]
        subprocess.run(["git", "-C", self.root, *name, *args], check=True)

    def commit(self) -> None:
        self.git("add", "-A")
        self.git("commit", "-q", "-m", "commit")

    def write(self, path: str, text: str) -> None:
        file = self.root / path
        file.parent.mkdir(parents=True, exist_ok=True)
        license = LICENSE if path.endswith(".carbon") else ""
        file.write_text(license + text, "utf-8")

    def hook(self, path: str, **tool_input: str) -> tuple[int, str]:
        tool_input["file_path"] = str(self.root / path)
        done = subprocess.run(
            ["bash", HOOK],
            input=json.dumps({"tool_input": tool_input}),
            capture_output=True,
            text=True,
        )
        return done.returncode, done.stderr

    def edit(self, path: str, old: str, new: str) -> tuple[int, str]:
        """Edit a file and return what the hook says to it."""
        file = self.root / path
        text = file.read_text("utf-8")
        self.assertEqual(text.count(old), 1)
        file.write_text(text.replace(old, new), "utf-8")
        return self.hook(path, old_string=old, new_string=new)

    def test_source_of_a_golden_can_be_edited(self) -> None:
        self.assertEqual(self.edit(GOLDEN, "fn F();", "fn G();"), (0, ""))
        # Also with an expected line around it that stays.
        stays = "\n// CHECK:STDOUT: one"
        edited = self.edit(GOLDEN, "fn G();" + stays, "fn H();" + stays)
        self.assertEqual(edited, (0, ""))

    def test_golden_can_be_edited_after_an_update(self) -> None:
        # `kit.py update` wrote other lines, which are not committed yet.
        self.write(GOLDEN, "fn G();\n// CHECK:STDOUT: two\n")
        self.assertEqual(self.edit(GOLDEN, "fn G();", "fn H();"), (0, ""))

    def test_expected_output_is_not_written_by_hand(self) -> None:
        for old, new in (
            ("// CHECK:STDOUT: one", "// CHECK:STDOUT: two"),
            ("// CHECK:STDOUT: one\n", ""),
            ("fn F();", "fn F();\n// CHECK:STDERR: new"),
        ):
            with self.subTest(old=old, new=new):
                status, message = self.edit(GOLDEN, old, new)
                self.assertEqual(status, 2)
                self.assertIn(f"kit.py update {GOLDEN}", message)
            self.git("checkout", "-q", "--", GOLDEN)

    def test_whole_file_is_compared_with_the_commit(self) -> None:
        self.write(GOLDEN, "fn G();\n// CHECK:STDOUT: one\n")
        self.assertEqual(self.hook(GOLDEN, content="")[0], 0)
        self.write(GOLDEN, "fn G();\n// CHECK:STDOUT: two\n")
        self.assertEqual(self.hook(GOLDEN, content="")[0], 2)

    def test_program_that_had_to_pass_is_not_excused(self) -> None:
        for excuse in ("// SKIP: later", "// KNOWN-FAIL: RUN-FAIL later"):
            with self.subTest(excuse=excuse):
                status, message = self.edit(
                    PROGRAM, "fn Run", f"{excuse}\nfn Run"
                )
                self.assertEqual(status, 2)
                self.assertIn("had to pass", message)
            self.git("checkout", "-q", "--", PROGRAM)

    def test_excuse_can_change_and_a_new_program_can_have_one(self) -> None:
        text = "// SKIP: later\nfn Run() {}\n"
        self.write(PROGRAM, text)
        self.commit()
        old, new = "// SKIP: later", "// KNOWN-FAIL: RUN-FAIL a defect"
        self.assertEqual(self.edit(PROGRAM, old, new), (0, ""))
        other = "fork/conformance/programs/new.carbon"
        self.write(other, text)
        self.assertEqual(self.hook(other, content=text), (0, ""))

    def test_other_repositories_are_left_alone(self) -> None:
        (self.root / "fork/rulebook.md").unlink()
        self.assertEqual(
            self.edit(GOLDEN, "// CHECK:STDOUT: one", "// CHECK:STDOUT: two"),
            (0, ""),
        )


if __name__ == "__main__":
    unittest.main()
