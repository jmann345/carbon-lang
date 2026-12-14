#!/usr/bin/env python3
"""Tests for check_pr_policy.py."""

__copyright__ = """
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
"""

# Each test builds a small git repository with a `trunk` commit and a pull
# request on top of it and asks the check for its answer.
#
# Usage: python3 -B fork/ci/check_pr_policy_test.py

import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parent))

import check_pr_policy as policy  # noqa: E402

SCRIPT = Path(policy.__file__).resolve()


def lines(count: int, word: str = "line") -> str:
    """Return a file of `count` distinct lines."""
    return "".join(f"{word} {n}\n" for n in range(count))


class RepoTest(unittest.TestCase):
    def setUp(self) -> None:
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.tmp = Path(tmp.name)
        self.repo = self.tmp / "repo"
        self.repo.mkdir()
        self.git("init", "-q", "-b", "trunk")
        self.git("config", "user.email", "test@example.com")
        self.git("config", "user.name", "Test")
        self.base = self.commit(
            {"README.md": "base\n", "src/old.cpp": lines(300, "old")}
        )

    def git(self, *args: str) -> str:
        done = subprocess.run(
            ["git", "-C", str(self.repo), *args],
            capture_output=True,
            text=True,
            check=False,
        )
        self.assertEqual(done.returncode, 0, done.stderr)
        return done.stdout.strip()

    def commit(
        self, files: dict[str, str | bytes], parent: str | None = None
    ) -> str:
        if parent is not None:
            self.git("checkout", "-q", "--detach", parent)
        for rel, content in files.items():
            path = self.repo / rel
            path.parent.mkdir(parents=True, exist_ok=True)
            if isinstance(content, bytes):
                path.write_bytes(content)
            else:
                path.write_text(content, "utf-8")
        self.git("add", "-A")
        self.git("commit", "-q", "-m", "c")
        return self.git("rev-parse", "HEAD")

    def check(self, head: str, base: str | None = None) -> tuple[bool, str]:
        return policy.check(self.repo, base or self.base, head)


class KindTest(unittest.TestCase):
    def test_kinds(self) -> None:
        for path, want in (
            ("toolchain/check/import.cpp", "source"),
            ("fork/process.md", "source"),
            ("toolchain/check/testdata/a/b.carbon", "uncounted"),
            ("testdata/x.carbon", "uncounted"),
            # A file of that name is not a directory of that name.
            ("toolchain/testdata", "source"),
            ("toolchain/my_testdata/x.carbon", "source"),
            ("MODULE.bazel.lock", "uncounted"),
            ("sub/MODULE.bazel.lock", "source"),
            ("fork/conformance/out/scoreboard.json", "uncounted"),
            ("toolchain/check/import_test.cpp", "test"),
            ("fork/ci/check_pr_policy_test.py", "test"),
            ("fork/conformance/programs/a/b.carbon", "test"),
            ("fork/conformance/programs.md", "source"),
            ("toolchain/contest.cpp", "source"),
            ("toolchain/_test.cpp", "source"),
            ("toolchain/x_test", "source"),
        ):
            with self.subTest(path=path):
                self.assertEqual(policy.kind(path), want)


class SizeTest(RepoTest):
    def test_the_caps_are_these(self) -> None:
        self.assertEqual(policy.SOURCE_LINE_CAP, 400)
        self.assertEqual(policy.TEST_LINE_CAP, 1200)

    def test_at_the_source_cap_and_one_line_over(self) -> None:
        head = self.commit({"src/new.cpp": lines(400)})
        ok, message = self.check(head)
        self.assertTrue(ok, message)
        self.assertIn("size: OK (400 source lines (the cap is 400)", message)
        head = self.commit({"src/new.cpp": lines(401)}, parent=self.base)
        ok, message = self.check(head)
        self.assertFalse(ok)
        self.assertTrue(message.startswith("BLOCKED (size)"), message)
        self.assertIn("401 source lines (the cap is 400)", message)
        self.assertIn("split it", message)

    def test_at_the_test_cap_and_one_line_over(self) -> None:
        head = self.commit({"src/new_test.cpp": lines(1200)})
        self.assertTrue(self.check(head)[0])
        head = self.commit({"src/new_test.cpp": lines(1201)}, parent=self.base)
        ok, message = self.check(head)
        self.assertFalse(ok)
        self.assertIn("1201 test lines (the cap is 1200)", message)

    def test_the_two_caps_are_separate(self) -> None:
        head = self.commit(
            {"src/new.cpp": lines(400), "src/new_test.cpp": lines(1200)}
        )
        self.assertTrue(self.check(head)[0])
        # Test lines do not borrow from the source cap, nor the reverse.
        head = self.commit(
            {"src/new.cpp": lines(1), "src/new_test.cpp": lines(1201)},
            parent=self.base,
        )
        self.assertFalse(self.check(head)[0])
        head = self.commit(
            {"src/new.cpp": lines(401), "src/new_test.cpp": lines(1)},
            parent=self.base,
        )
        self.assertFalse(self.check(head)[0])

    def test_deleted_lines_count(self) -> None:
        # 201 lines replaced: 201 deleted and 201 added.
        changed = (
            lines(201, "new") + lines(300, "old")[len(lines(201, "old")) :]
        )
        head = self.commit({"src/old.cpp": changed})
        ok, message = self.check(head)
        self.assertFalse(ok)
        self.assertIn("402 source lines", message)

    def test_a_deleted_file_does_not_count(self) -> None:
        self.git("rm", "-q", "src/old.cpp")
        self.git("commit", "-q", "-m", "delete")
        head = self.git("rev-parse", "HEAD")
        ok, message = self.check(head)
        self.assertTrue(ok, message)
        self.assertIn("0 source lines", message)

    def test_a_moved_file_counts_as_new(self) -> None:
        self.git("mv", "src/old.cpp", "src/moved.cpp")
        self.git("commit", "-q", "-m", "move")
        head = self.git("rev-parse", "HEAD")
        self.assertIn("300 source lines", self.check(head)[1])

    def test_what_is_not_counted(self) -> None:
        head = self.commit(
            {
                "toolchain/check/testdata/big.carbon": lines(5000),
                "MODULE.bazel.lock": lines(5000),
                "fork/conformance/out/scoreboard.json": lines(5000),
                "image.bin": b"\x00\x01\x02" * 5000,
                "src/new.cpp": lines(7),
            }
        )
        ok, message = self.check(head)
        self.assertTrue(ok, message)
        self.assertIn("size: OK (7 source lines", message)
        self.assertIn("15000 lines not counted", message)

    def test_conformance_programs_are_test_lines(self) -> None:
        head = self.commit({"fork/conformance/programs/a.carbon": lines(1201)})
        ok, message = self.check(head)
        self.assertFalse(ok)
        self.assertIn("0 source lines", message)
        self.assertIn("1201 test lines", message)

    def test_the_message_names_the_largest_files(self) -> None:
        head = self.commit(
            {
                "src/a.cpp": lines(300),
                "src/b.cpp": lines(200),
                "docs/c.md": lines(10),
                "toolchain/testdata/t.carbon": lines(999),
            }
        )
        ok, message = self.check(head)
        self.assertFalse(ok)
        self.assertIn(
            "largest: src/a.cpp 300, src/b.cpp 200, docs/c.md 10\n", message
        )
        self.assertIn("not counted: 999 lines", message)
        self.assertIn("Nothing in this pull request can raise the cap", message)

    def test_a_name_git_would_quote(self) -> None:
        name = os.fsdecode(b'src/caf\xe9 "x".cpp')
        head = self.commit({name: lines(401)})
        ok, message = self.check(head)
        self.assertFalse(ok)
        self.assertIn("401 source lines", message)


class OwnChangesTest(RepoTest):
    def test_what_trunk_changed_is_not_counted(self) -> None:
        # `trunk` moved on after the branch was cut, and the branch did not
        # merge it: the diff is taken from the merge base.
        head = self.commit({"src/new.cpp": lines(10)})
        trunk = self.commit({"src/other.cpp": lines(900)}, parent=self.base)
        ok, message = self.check(head, base=trunk)
        self.assertTrue(ok, message)
        self.assertIn("10 source lines", message)

    def test_a_merge_of_trunk_adds_nothing(self) -> None:
        head = self.commit({"src/new.cpp": lines(10)})
        trunk = self.commit({"src/other.cpp": lines(900)}, parent=self.base)
        self.git("checkout", "-q", "--detach", head)
        self.git("merge", "-q", "--no-ff", "-m", "merge trunk", trunk)
        merged = self.git("rev-parse", "HEAD")
        ok, message = self.check(merged, base=trunk)
        self.assertTrue(ok, message)
        self.assertIn("10 source lines", message)
        self.assertNotIn("not counted by", message)
        self.assertNotIn("commit(s) that a merge", message)

    def test_commits_merged_from_elsewhere_are_not_the_pull_request_s(
        self,
    ) -> None:
        # An upstream sync: two upstream commits come in by a merge, and the
        # branch adds one commit of its own after it.
        self.git("checkout", "-q", "--orphan", "upstream")
        self.git("rm", "-q", "-r", "--cached", ".")
        upstream = self.commit({"up/a.cpp": lines(3000)})
        upstream = self.commit({"up/b.cpp": lines(3000)}, parent=upstream)
        self.git("checkout", "-q", "--detach", self.base)
        self.git(
            "merge",
            "-q",
            "--no-ff",
            "--allow-unrelated-histories",
            "-m",
            "merge upstream",
            upstream,
        )
        merge = self.git("rev-parse", "HEAD")
        ok, message = self.check(merge)
        self.assertTrue(ok, message)
        self.assertIn("0 source lines", message)
        self.assertIn("2 commit(s) that a merge from outside", message)
        head = self.commit({"src/fix.cpp": lines(401)}, parent=merge)
        ok, message = self.check(head)
        self.assertFalse(ok)
        self.assertIn("401 source lines", message)
        self.assertIn("2 commit(s) that a merge from outside", message)

    def test_a_diff_git_cannot_read_blocks(self) -> None:
        ok, message = self.check("no-such-commit")
        self.assertFalse(ok)
        self.assertTrue(message.startswith("BLOCKED (diff not read)"), message)
        with mock.patch.dict(os.environ, {"PATH": str(self.tmp / "empty")}):
            ok, message = self.check(self.base)
        self.assertFalse(ok)
        self.assertTrue(message.startswith("BLOCKED (diff not read)"), message)

    def test_an_empty_diff_passes(self) -> None:
        ok, message = self.check(self.base)
        self.assertTrue(ok, message)
        self.assertIn("0 source lines", message)


class CommandLineTest(RepoTest):
    def run_script(self, *args: str) -> subprocess.CompletedProcess[str]:
        return subprocess.run(
            [
                sys.executable,
                "-I",
                "-B",
                str(SCRIPT),
                "--repo",
                str(self.repo),
                *args,
            ],
            capture_output=True,
            text=True,
            check=False,
        )

    def test_exit_codes(self) -> None:
        small = self.commit({"src/new.cpp": lines(5)})
        done = self.run_script("--check", self.base, small)
        self.assertEqual(done.returncode, 0, done)
        self.assertIn("size: OK", done.stdout)
        big = self.commit({"src/new.cpp": lines(500)}, parent=self.base)
        done = self.run_script("--check", self.base, big)
        self.assertEqual(done.returncode, 1, done)
        self.assertIn("BLOCKED (size)", done.stdout)
        self.assertEqual(self.run_script().returncode, 2)


if __name__ == "__main__":
    unittest.main()
