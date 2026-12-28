#!/usr/bin/env -S uv run --script
"""Tests check_causes.py on small repositories."""

__copyright__ = """
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
"""

# /// script
# requires-python = ">=3.12"
# dependencies = []
# ///

import subprocess
import tempfile
import unittest
from pathlib import Path

import check_causes

CAUSES = """
[ownership]
what = "a choice does not own its payload"
where = "custom_witness.cpp"
needs = []
programs = ["own.carbon", "own2.carbon"]

[result]
what = "a Result can't hold a class"
where = "type.cpp"
needs = ["ownership"]
programs = ["res.carbon"]

[question]
what = "? works only for simple results"
where = "thunk.cpp"
needs = ["result"]
programs = ["que.carbon"]
"""
COMPILER = "toolchain/check/a.cpp"


def program(fails: bool = True) -> str:
    lines = ["// CONFORMANCE-BULLET: x"]
    if fails:
        lines.append("// KNOWN-FAIL: RUN-FAIL y")
    return "\n".join([*lines, "", "fn Run() {}", ""])


class CausesTest(unittest.TestCase):
    def setUp(self) -> None:
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.repo = Path(tmp.name)
        self.git("init", "-q")
        self.base = self.commit(
            "base",
            {
                check_causes.LIST: CAUSES,
                COMPILER: "0",
                self.path("own"): program(),
                self.path("own2"): program(),
                self.path("res"): program(),
                self.path("que"): program(),
                self.path("one"): program(),
            },
        )

    def path(self, name: str) -> str:
        return f"{check_causes.PROGRAMS}{name}.carbon"

    def git(self, *args: str) -> str:
        identity = ["-c", "user.name=a", "-c", "user.email=a@example.com"]
        return subprocess.run(
            ["git", "-C", str(self.repo), *identity, *args],
            check=True,
            capture_output=True,
            text=True,
        ).stdout.strip()

    def commit(self, message: str, files: dict[str, str]) -> str:
        for name, text in files.items():
            path = self.repo / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(text, "utf-8")
        self.git("add", "-A")
        self.git("commit", "-q", "--no-gpg-sign", "-m", message)
        return self.git("rev-parse", "HEAD")

    def errors(self, message: str, files: dict[str, str]) -> str:
        head = self.commit(message, files)
        found = check_causes.check_change(self.repo, self.base, head)
        return "\n".join(found)

    def fixed(self, name: str) -> dict[str, str]:
        return {COMPILER: "1", self.path(name): program(fails=False)}

    def test_fix_of_a_cause_without_needs(self) -> None:
        self.assertEqual(self.errors("a", self.fixed("own")), "")

    def test_open_need_blocks(self) -> None:
        found = self.errors("a", self.fixed("res"))
        self.assertIn("result, which needs ownership", found)
        self.assertIn("still open: 2 known failures", found)

    def test_indirect_need_blocks(self) -> None:
        found = self.errors("a", self.fixed("que"))
        self.assertIn("question, which needs result", found)
        self.assertIn("question, which needs ownership", found)

    def test_need_that_the_change_closes_does_not_block(self) -> None:
        change = self.fixed("res")
        change[self.path("own")] = program(fails=False)
        change[self.path("own2")] = program(fails=False)
        self.assertEqual(self.errors("a", change), "")

    def test_need_cannot_be_closed_in_the_list(self) -> None:
        change = self.fixed("res")
        change[check_causes.LIST] = CAUSES.replace(
            'programs = ["own.carbon", "own2.carbon"]', "programs = []"
        )
        found = self.errors("a", change)
        self.assertIn("own.carbon still fails, so it keeps its cause", found)

    def test_another_cause_for_a_program_that_fails(self) -> None:
        change = {
            check_causes.LIST: CAUSES.replace(', "own2.carbon"', "")
            + '[isolated]\nprograms = ["own2.carbon"]\n'
        }
        self.assertEqual(self.errors("a", change), "")
        found = self.errors("b", {COMPILER: "1"})
        self.assertIn("own2.carbon still fails, so it keeps its cause", found)

    def test_program_with_two_causes(self) -> None:
        change = {
            check_causes.LIST: CAUSES
            + '[isolated]\nprograms = ["own.carbon"]\n'
        }
        with self.assertRaisesRegex(
            check_causes.CheckError, "own.carbon is in"
        ):
            self.errors("a", change)

    def test_step_that_leaves_as_much_as_it_repairs(self) -> None:
        change = self.fixed("own")
        change[self.path("rest")] = program()
        change[check_causes.LIST] = CAUSES.replace(
            '"own.carbon"', '"own.carbon", "rest.carbon"'
        )
        found = self.errors("a", change)
        self.assertIn("repairs 1 known failures of ownership and adds 1", found)
        change[self.path("own2")] = program(fails=False)
        self.assertEqual(self.errors("b", change), "")

    def test_leftover_of_another_cause(self) -> None:
        change = self.fixed("own")
        change[self.path("rest")] = program()
        change[check_causes.LIST] = CAUSES + (
            '[isolated]\nprograms = ["rest.carbon"]\n'
        )
        self.assertEqual(self.errors("a", change), "")

    def test_isolated_program(self) -> None:
        self.assertEqual(self.errors("a", self.fixed("one")), "")

    def test_change_that_repairs_no_known_failure(self) -> None:
        golden = {COMPILER: "1", "toolchain/check/testdata/b.carbon": "1"}
        self.assertEqual(self.errors("a", golden), "")

    def test_batch_is_checked_as_a_whole(self) -> None:
        self.git("checkout", "-q", "-b", "side")
        self.commit("a", self.fixed("res"))
        self.git("checkout", "-q", "-b", "dev/batch-a", self.base)
        self.git("merge", "-q", "--no-ff", "--no-gpg-sign", "-m", "m", "side")
        found = self.errors("empty", {"a": "1"})
        self.assertIn("result, which needs ownership", found)

    def test_tests_alone_can_record_failures(self) -> None:
        change = {
            check_causes.LIST: CAUSES
            + '[isolated]\nprograms = ["new.carbon"]\n',
            self.path("new"): program(),
            "toolchain/check/a_test.cpp": "1",
            "toolchain/check/testdata/b.carbon": "1",
        }
        self.assertEqual(self.errors("a", change), "")

    def test_new_known_failure_that_the_list_does_not_name(self) -> None:
        found = self.errors("a", {self.path("p"): program()})
        self.assertIn("p.carbon is a new known failure. Name it", found)

    def test_listed_program_that_does_not_exist(self) -> None:
        typo = CAUSES.replace("own2", "typo")
        found = self.errors("a", {check_causes.LIST: typo})
        self.assertIn("there is no program", found)

    def test_list_with_a_cycle(self) -> None:
        cycle = CAUSES.replace("needs = []", 'needs = ["question"]')
        found = self.errors("a", {check_causes.LIST: cycle})
        self.assertIn("ownership needs itself", found)

    def test_list_with_an_unknown_need_or_a_missing_field(self) -> None:
        unknown = CAUSES.replace('["result"]', '["typo"]')
        found = self.errors("a", {check_causes.LIST: unknown})
        self.assertIn("question needs the unknown typo", found)
        missing = CAUSES.replace('where = "type.cpp"\n', "")
        found = self.errors("a", {check_causes.LIST: missing})
        self.assertIn("result needs needs, programs, what, where", found)


if __name__ == "__main__":
    unittest.main()
