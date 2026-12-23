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

import json
import os
import subprocess
import sys
import tempfile
import unittest
from datetime import datetime, timedelta, timezone
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parent))

import check_pr_policy as policy  # noqa: E402

SCRIPT = Path(policy.__file__).resolve()


def lines(count: int, word: str = "line") -> str:
    """Return a file of `count` distinct lines."""
    return "".join(f"{word} {n}\n" for n in range(count))


NOW = datetime(2026, 12, 14, 12, 0, 0, tzinfo=timezone.utc)


def stamp(hours_ago: float, now: datetime = NOW) -> str:
    """Return the GitHub timestamp of that many hours before `now`."""
    return (now - timedelta(hours=hours_ago)).strftime("%Y-%m-%dT%H:%M:%SZ")


def facts(hours_old: float = 1, branch: str = "dev/x") -> policy.Facts:
    """Return the facts of a pull request of that age from that branch."""
    return policy.facts_from(
        {"created_at": stamp(hours_old), "head": {"ref": branch}}, NOW
    )


SYNC = "dev/upstream-sync-428a0800c"
GOLDEN = "toolchain/check/testdata/a.carbon"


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
            {"README.md": "base\n", "src/old.cpp": lines(500, "old")}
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

    def merge(self, into: str, other: str, *extra: str) -> str:
        self.git("checkout", "-q", "--detach", into)
        self.git("merge", "-q", "--no-ff", "-m", "merge", *extra, other)
        return self.git("rev-parse", "HEAD")

    def check(self, head: str, base: str | None = None) -> tuple[bool, str]:
        return policy.check(self.repo, base or self.base, head)


class KindTest(unittest.TestCase):
    def test_kinds(self) -> None:
        for path, want in (
            ("toolchain/check/import.cpp", "source"),
            ("fork/process.md", "source"),
            ("toolchain/check/testdata/a/b.carbon", "uncounted"),
            # Golden test data is under `toolchain/`; a directory of that
            # name anywhere else is counted.
            ("fork/ci/testdata/impl.cpp", "source"),
            ("testdata/x.carbon", "source"),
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
        self.assertIn(
            "size: OK (400 added source lines (the cap is 400)", message
        )
        head = self.commit({"src/new.cpp": lines(401)}, parent=self.base)
        ok, message = self.check(head)
        self.assertFalse(ok)
        self.assertTrue(message.startswith("BLOCKED (size)"), message)
        self.assertIn("401 added source lines (the cap is 400)", message)
        self.assertIn("split it", message)
        self.assertIn("starts with `dev/upstream-sync-`", message)
        self.assertNotRegex(message, "(?i)owner|waiver|escalation|label")

    def test_at_the_test_cap_and_one_line_over(self) -> None:
        head = self.commit({"src/new_test.cpp": lines(1200)})
        self.assertTrue(self.check(head)[0])
        head = self.commit({"src/new_test.cpp": lines(1201)}, parent=self.base)
        ok, message = self.check(head)
        self.assertFalse(ok)
        self.assertIn("1201 added test lines (the cap is 1200)", message)

    def test_the_two_caps_are_separate(self) -> None:
        head = self.commit(
            {"src/new.cpp": lines(400), "src/new_test.cpp": lines(1200)}
        )
        self.assertTrue(self.check(head)[0])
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

    def test_only_added_lines_count(self) -> None:
        # 450 lines deleted from a file that stays, and the same file
        # deleted whole: neither adds a line.
        head = self.commit({"src/old.cpp": lines(50, "old")})
        self.assertIn("0 added source lines", self.check(head)[1])
        self.git("checkout", "-q", "--detach", self.base)
        self.git("rm", "-q", "src/old.cpp")
        self.git("commit", "-q", "-m", "delete")
        head = self.git("rev-parse", "HEAD")
        self.assertIn("0 added source lines", self.check(head)[1])
        # 300 lines rewritten: 300 added.
        kept = lines(500, "old")[len(lines(300, "old")) :]
        head = self.commit(
            {"src/old.cpp": lines(300, "new") + kept}, parent=self.base
        )
        self.assertIn("300 added source lines", self.check(head)[1])

    def test_a_file_that_only_moved_adds_nothing(self) -> None:
        self.git("mv", "src/old.cpp", "src/moved.cpp")
        self.git("commit", "-q", "-m", "move")
        ok, message = self.check(self.git("rev-parse", "HEAD"))
        self.assertTrue(ok, message)
        self.assertIn("0 added source lines", message)
        # Moved and changed: the changed lines count, under the new name.
        self.git("checkout", "-q", "--detach", self.base)
        self.git("mv", "src/old.cpp", "src/moved.cpp")
        with (self.repo / "src/moved.cpp").open("a") as moved:
            moved.write(lines(30, "more"))
        self.git("commit", "-q", "-a", "-m", "move and change")
        head = self.git("rev-parse", "HEAD")
        self.assertEqual(
            policy.added_lines(self.repo, self.base, head),
            ({"src/moved.cpp": 30}, 0),
        )

    def test_what_is_not_counted(self) -> None:
        base = self.commit({".gitattributes": "*.bin binary\n"})
        head = self.commit(
            {
                "toolchain/check/testdata/big.carbon": lines(5000),
                "MODULE.bazel.lock": lines(5000),
                "fork/conformance/out/scoreboard.json": lines(5000),
                "image.bin": b"\x00\n" * 5000,
                "src/new.cpp": lines(7),
            }
        )
        ok, message = self.check(head, base=base)
        self.assertTrue(ok, message)
        self.assertIn("size: OK (7 added source lines", message)
        self.assertIn("15000 lines not counted; binary files: 1)", message)

    def test_a_nul_byte_does_not_hide_a_new_file(self) -> None:
        head = self.commit({"src/big.cpp": b"// \x00\n" + lines(4999).encode()})
        ok, message = self.check(head)
        self.assertFalse(ok)
        self.assertIn("5000 added source lines", message)
        self.assertIn("binary files: 0", message)

    def test_a_nul_byte_does_not_hide_what_a_file_gains(self) -> None:
        head = self.commit(
            {"src/old.cpp": b"// \x00\n" + lines(4500, "new").encode()}
        )
        ok, message = self.check(head)
        self.assertFalse(ok)
        self.assertIn("4501 added source lines", message)

    def test_a_diff_driver_in_the_base_does_not_hide_a_file(self) -> None:
        for line in ("*.cpp diff=cpp", "*.cpp diff=nosuch", "*.cpp !diff"):
            with self.subTest(attributes=line):
                base = self.commit(
                    {".gitattributes": line + "\n"}, parent=self.base
                )
                head = self.commit(
                    {"src/big.cpp": b"// \x00\n" + lines(4999).encode()},
                    parent=base,
                )
                ok, message = self.check(head, base=base)
                self.assertFalse(ok)
                self.assertTrue(
                    message.startswith("BLOCKED (diff not read)"), message
                )
                self.assertIn("binary by their content", message)
                self.assertIn("src/big.cpp", message)
                # Without the NUL byte the file is counted as it is.
                head = self.commit({"src/big.cpp": lines(5000)}, parent=base)
                self.assertIn(
                    "5000 added source lines", self.check(head, base=base)[1]
                )

    def test_a_file_moved_away_from_its_binary_name_blocks(self) -> None:
        base = self.commit(
            {".gitattributes": "*.bin binary\n", "data/a.bin": lines(30)},
            parent=self.base,
        )
        self.git("mv", "data/a.bin", "data/a.txt")
        self.git("commit", "-q", "-m", "c")
        ok, message = self.check(self.git("rev-parse", "HEAD"), base=base)
        self.assertFalse(ok)
        self.assertTrue(message.startswith("BLOCKED (diff not read)"), message)
        self.assertIn("data/a.txt", message)
        self.assertIn("moves it away from", message)

    def test_an_image_the_base_does_not_mark_is_counted_as_text(self) -> None:
        head = self.commit({"docs/shot.png": b"\x89PNG\n" + b"\x00\n" * 500})
        ok, message = self.check(head)
        self.assertFalse(ok)
        self.assertIn("501 added source lines", message)

    def test_a_testdata_directory_outside_the_compiler_is_counted(
        self,
    ) -> None:
        head = self.commit({"fork/ci/testdata/impl.cpp": lines(5000)})
        ok, message = self.check(head)
        self.assertFalse(ok)
        self.assertIn("5000 added source lines", message)

    def test_the_pull_request_s_attributes_do_not_hide_a_file(self) -> None:
        # The work tree holds the pull request's `.gitattributes`, as the
        # merge that CI checks out does.
        head = self.commit(
            {".gitattributes": "*.cpp -diff\n", "src/big.cpp": lines(5000)}
        )
        self.assertTrue((self.repo / ".gitattributes").exists())
        ok, message = self.check(head)
        self.assertFalse(ok)
        self.assertIn("5001 added source lines", message)

    def test_conformance_programs_are_test_lines(self) -> None:
        head = self.commit({"fork/conformance/programs/a.carbon": lines(1201)})
        ok, message = self.check(head)
        self.assertFalse(ok)
        self.assertIn("0 added source lines", message)
        self.assertIn("1201 added test lines", message)

    def test_the_message_names_the_largest_files(self) -> None:
        head = self.commit(
            {
                "src/a.cpp": lines(300),
                "src/b.cpp": lines(200),
                "docs/c.md": lines(10),
                "toolchain/x/testdata/t.carbon": lines(999),
            }
        )
        ok, message = self.check(head)
        self.assertFalse(ok)
        self.assertIn(
            "largest: src/a.cpp 300, src/b.cpp 200, docs/c.md 10\n", message
        )
        self.assertIn("not counted: 999 lines", message)

    def test_a_name_git_would_quote(self) -> None:
        name = os.fsdecode(b'src/\xfcber "x".cpp')
        head = self.commit({name: lines(401)})
        ok, message = self.check(head)
        self.assertFalse(ok)
        self.assertIn("401 added source lines", message)


class OneDiffTest(RepoTest):
    """Whatever the head holds that the base does not is counted, once."""

    def test_what_trunk_changed_is_not_counted(self) -> None:
        head = self.commit({"src/new.cpp": lines(10)})
        trunk = self.commit({"src/other.cpp": lines(900)}, parent=self.base)
        ok, message = self.check(head, base=trunk)
        self.assertTrue(ok, message)
        self.assertIn("10 added source lines", message)
        # Nor after the branch merges `trunk` in.
        merged = self.merge(head, trunk)
        self.assertIn(
            "10 added source lines", self.check(merged, base=trunk)[1]
        )

    def test_work_merged_from_a_side_branch_is_counted(self) -> None:
        work = self.commit({"toolchain/check/a.cpp": lines(3000)})
        work = self.commit({"toolchain/check/b.cpp": lines(2000)}, parent=work)
        head = self.merge(self.base, work)
        ok, message = self.check(head)
        self.assertFalse(ok)
        self.assertIn("5000 added source lines", message)

    def test_a_merged_sibling_branch_is_counted_with_the_own_lines(
        self,
    ) -> None:
        sibling = self.commit({"src/sibling.cpp": lines(900)})
        own = self.commit({"src/own.cpp": lines(10)}, parent=self.base)
        head = self.merge(own, sibling)
        self.assertIn("910 added source lines", self.check(head)[1])

    def test_lines_added_inside_a_merge_commit_are_counted(self) -> None:
        other = self.commit({"docs/other.md": lines(10)})
        self.git("checkout", "-q", "--detach", self.base)
        self.git("merge", "-q", "--no-ff", "--no-commit", other)
        (self.repo / "src/in_merge.cpp").write_text(lines(3000), "utf-8")
        self.git("add", "-A")
        self.git("commit", "-q", "-m", "merge, and more")
        ok, message = self.check(self.git("rev-parse", "HEAD"))
        self.assertFalse(ok)
        self.assertIn("3010 added source lines", message)

    def test_a_line_rewritten_by_three_commits_counts_once(self) -> None:
        head = self.base
        for word in ("first", "second", "third"):
            head = self.commit({"src/new.cpp": lines(150, word)}, parent=head)
        self.assertIn("150 added source lines", self.check(head)[1])

    def test_only_an_upstream_sync_has_no_size_cap(self) -> None:
        self.git("checkout", "-q", "--orphan", "upstream")
        self.git("rm", "-q", "-r", "--cached", ".")
        upstream = self.commit({"up/a.cpp": lines(3000)})
        head = self.merge(self.base, upstream, "--allow-unrelated-histories")
        ok, message = policy.check(
            self.repo, self.base, head, facts(branch=SYNC)
        )
        self.assertTrue(ok, message)
        self.assertRegex(
            message, r"^size: OK \(an upstream sync, .* added source lines"
        )
        for branch in (
            "dev/upstream-sync",
            "dev/upstream-syncs-1",
            "upstream-sync-1",
            "dev/x-dev/upstream-sync-1",
            "Dev/upstream-sync-1",
        ):
            with self.subTest(branch=branch):
                ok, message = policy.check(
                    self.repo, self.base, head, facts(branch=branch)
                )
                self.assertFalse(ok)
                self.assertTrue(message.startswith("BLOCKED (size)"), message)

    def batch(self) -> str:
        """Return the head of a batch of two merges, above the size cap."""
        golden = "fn F() {}\n// CHECK:STDOUT: old\n"
        one = self.commit(
            {"src/one.cpp": lines(300), GOLDEN: golden}, parent=self.base
        )
        two = self.commit({"src/two.cpp": lines(300)}, parent=self.base)
        return self.merge(self.merge(self.base, one), two)

    def check_batch(self, head: str = "HEAD") -> tuple[bool, str]:
        return policy.check(
            self.repo, self.base, head, facts(branch="dev/batch-1223a")
        )

    def assert_blocked(self, what: str) -> None:
        ok, message = self.check_batch()
        self.assertFalse(ok)
        self.assertTrue(message.startswith("BLOCKED (batch): commit"), message)
        self.assertIn(what, message)

    def test_a_batch_has_no_size_cap(self) -> None:
        golden = "fn F() {}\n" + "  // CHECK:STDOUT: new\n" * 900
        head = self.commit({GOLDEN: golden}, parent=self.batch())
        ok, message = self.check_batch()
        self.assertTrue(ok, message)
        self.assertTrue(message.startswith("batch: OK (2 merges"), message)
        ok, message = self.check(head)
        self.assertFalse(ok)
        self.assertTrue(message.startswith("BLOCKED (size)"), message)

    def test_a_batch_makes_no_change_of_its_own(self) -> None:
        batch = self.batch()
        for path, content in (
            ("src/one.cpp", lines(301)),
            ("src/one.cpp", lines(299)),
            ("src/new_test.cpp", "x\n"),
            ("src/blob.bin", b"\0\1"),
            # The code of a golden test.
            (GOLDEN, "fn F() { G(); }\n// CHECK:STDOUT: old\n"),
        ):
            with self.subTest(path=path):
                self.commit({path: content}, parent=batch)
                self.assert_blocked(path)
        # Without a merge, it is a change under the name of a batch.
        for start in (batch, self.base):
            with self.subTest(start=start):
                self.git("checkout", "-q", "--detach", start)
                self.git("rm", "-q", "src/old.cpp")
                self.git("commit", "-q", "-m", "delete")
                self.assert_blocked("src/old.cpp")

    def test_a_merge_of_a_batch_makes_no_change_of_its_own(self) -> None:
        self.batch()
        (self.repo / "src/one.cpp").write_text(lines(300, "other"), "utf-8")
        self.git("add", "-A")
        self.git("commit", "-q", "--amend", "-m", "merge, and more")
        self.assert_blocked("src/one.cpp")

    def test_a_batch_solves_no_conflict(self) -> None:
        old = "src/old.cpp"
        edit = self.commit({old: lines(9)}, parent=self.base)
        other = self.commit({old: lines(9, "other")}, parent=self.base)
        self.git("checkout", "-q", "--detach", self.base)
        self.git("rm", "-q", old)
        self.git("commit", "-q", "-m", "delete")
        delete = self.git("rev-parse", "HEAD")
        for first, second in ((edit, other), (delete, edit), (edit, delete)):
            for solution in (first, second):
                with self.subTest(first=first, solution=solution):
                    tree = f"{solution}^{{tree}}"
                    merged = self.git(
                        *("commit-tree", tree, "-m", "merge"),
                        *("-p", first, "-p", second),
                    )
                    self.git("checkout", "-q", "--detach", first)
                    ok, message = policy.batch_rule(self.repo, first, merged)
                    self.assertFalse(ok)
                    self.assertIn("solves a conflict", message)

    def test_a_run_by_hand_takes_the_name_of_the_local_branch(self) -> None:
        big = self.commit({"src/new.cpp": lines(500)})
        # A detached HEAD and a commit have no branch name.
        self.assertFalse(self.check("HEAD")[0])
        self.assertFalse(self.check(big)[0])
        self.git("checkout", "-q", "-b", "dev/big")
        self.assertFalse(self.check("HEAD")[0])
        self.git("checkout", "-q", "-b", SYNC)
        for head in ("HEAD", SYNC):
            ok, message = self.check(head)
            self.assertTrue(ok, message)
            self.assertIn("size: OK (an upstream sync", message)
        self.assertFalse(self.check(big)[0])
        # The name of the pull request's branch counts, not the local one.
        ok, _ = policy.check(self.repo, self.base, "HEAD", facts())
        self.assertFalse(ok)

    def test_a_sync_under_the_cap_is_like_any_other(self) -> None:
        head = self.commit({"src/new.cpp": lines(5)})
        ok, message = policy.check(
            self.repo, self.base, head, facts(branch=SYNC)
        )
        self.assertTrue(ok)
        self.assertTrue(message.startswith("size: OK (5 added"), message)

    def test_a_diff_git_cannot_read_blocks(self) -> None:
        ok, message = self.check("no-such-commit")
        self.assertFalse(ok)
        self.assertTrue(message.startswith("BLOCKED (diff not read)"), message)
        self.assertRegex(message, "git said: .*no-such-commit")
        with mock.patch.dict(os.environ, {"PATH": str(self.tmp / "empty")}):
            ok, message = self.check(self.base)
        self.assertFalse(ok)
        self.assertTrue(message.startswith("BLOCKED (diff not read)"), message)

    def test_an_empty_diff_passes(self) -> None:
        ok, message = self.check(self.base)
        self.assertTrue(ok, message)
        self.assertIn("0 added source lines", message)


class RefreshTest(RepoTest):
    """The base tracks a scoreboard of 2026-12-01 in which `a` passes."""

    def setUp(self) -> None:
        super().setUp()
        self.base = self.commit(self.scoreboard("2026-12-01T00:00:00+00:00"))
        self.early = "2026-12-13T23:59:59+00:00"

    def scoreboard(
        self, generated: str, **status: str
    ) -> dict[str, str | bytes]:
        rows = [
            {"path": path, "status": value}
            for path, value in ({"a": "PASS"} | status).items()
        ]
        text = json.dumps({"generated": generated, "programs": rows})
        return {policy.SCOREBOARD: text}

    def test_an_early_refresh_blocks(self) -> None:
        early = self.scoreboard(self.early, b="PASS")
        for files in (
            early,
            {**early, "fork/STATUS.md": "253\n"},
            {**early, "fork/decision-log.md": "F-099\n"},
        ):
            ok, message = self.check(self.commit(files, parent=self.base))
            self.assertFalse(ok)
            self.assertIn("BLOCKED (refresh)", message)

    def test_a_refresh_that_is_due_passes(self) -> None:
        head = self.commit(self.scoreboard("2026-12-14T00:00:00+00:00"))
        self.assertTrue(self.check(head)[0])

    def test_a_program_that_no_longer_passes_is_recorded_at_once(self) -> None:
        head = self.commit(self.scoreboard(self.early, a="SKIP"))
        self.assertTrue(self.check(head)[0])
        gone = json.dumps({"generated": self.early, "programs": []})
        head = self.commit({policy.SCOREBOARD: gone}, parent=self.base)
        self.assertTrue(self.check(head)[0])

    def test_a_refresh_with_another_change_passes(self) -> None:
        early = self.scoreboard(self.early)
        head = self.commit({**early, "fork/conformance/programs/a.c": "x\n"})
        self.assertTrue(self.check(head)[0])

    def test_a_record_alone_passes(self) -> None:
        self.assertTrue(self.check(self.commit({"fork/STATUS.md": "x\n"}))[0])

    def test_a_scoreboard_that_cannot_be_read(self) -> None:
        for text in ("{}", "not JSON", '{"generated": "x", "programs": []}'):
            bad = self.commit({policy.SCOREBOARD: text}, parent=self.base)
            self.assertIn("cannot be read", self.check(bad)[1])
            self.assertFalse(self.check(bad)[0])
            # A pull request that repairs it passes.
            good = self.commit(self.scoreboard(self.early), parent=bad)
            self.assertTrue(self.check(good, bad)[0])


class AgeTest(unittest.TestCase):
    def test_the_cap_is_this(self) -> None:
        self.assertEqual(policy.AGE_CAP_HOURS, 168)

    def test_at_the_cap_and_one_second_over(self) -> None:
        ok, message = policy.age_rule(facts(hours_old=168))
        self.assertTrue(ok, message)
        self.assertIn("age: OK (created 2026-12-07T12:00:00Z", message)
        self.assertIn("after 2026-12-14T12:00:00Z fails", message)
        ok, message = policy.age_rule(facts(hours_old=168 + 1 / 3600))
        self.assertFalse(ok)
        self.assertTrue(message.startswith("BLOCKED (expired)"), message)
        self.assertIn("168 hours ago", message)
        self.assertIn("close it", message)
        self.assertIn("it names this one", message)
        self.assertIn("More commits here cannot clear this", message)

    def test_a_young_and_an_old_pull_request(self) -> None:
        self.assertTrue(policy.age_rule(facts(hours_old=0))[0])
        ok, message = policy.age_rule(facts(hours_old=300))
        self.assertFalse(ok)
        self.assertIn("300 hours ago", message)

    def test_the_age_cap_holds_for_an_upstream_sync(self) -> None:
        old = facts(hours_old=300, branch=SYNC)
        self.assertEqual(old.branch, SYNC)
        self.assertFalse(policy.age_rule(old)[0])

    def test_timestamps(self) -> None:
        self.assertEqual(
            policy.parse_time("2026-12-07T08:09:10Z"),
            datetime(2026, 12, 7, 8, 9, 10, tzinfo=timezone.utc),
        )
        for bad in ("2026-12-07T08:09:10", "2026-12-07", "", None, 5, "Z"):
            with self.subTest(value=bad):
                with self.assertRaises(policy.FactsError):
                    policy.parse_time(bad)


FAKE_GH = """#!/usr/bin/env python3
import os, sys
root = os.environ["FAKE_GH_DIR"]
with open(os.path.join(root, "calls.log"), "a") as log:
    log.write(" ".join(sys.argv[1:]) + "\\n")
path = os.path.join(root, sys.argv[2].replace("/", "_") + ".json")
if not os.path.exists(path):
    sys.exit("gh: Not Found (HTTP 404)")
# As GitHub does: UTF-8, whatever the locale is.
sys.stdout.buffer.write(open(path, "rb").read())
"""


class CommandLineTest(RepoTest):
    CI = {"GITHUB_REPOSITORY": "o/r", "PR_NUMBER": "50"}

    def setUp(self) -> None:
        super().setUp()
        self.api = self.tmp / "api"
        self.api.mkdir()
        bin_dir = self.tmp / "bin"
        bin_dir.mkdir()
        (bin_dir / "gh").write_text(FAKE_GH, "utf-8")
        (bin_dir / "gh").chmod(0o755)
        self.env = {
            "PATH": f"{bin_dir}:{os.environ.get('PATH', '/usr/bin:/bin')}",
            "FAKE_GH_DIR": str(self.api),
        }
        self.small = self.commit({"src/new.cpp": lines(5)})
        self.big = self.commit({"src/new.cpp": lines(500)}, parent=self.base)

    def respond(self, hours_old: float = 2, branch: str = "dev/x") -> None:
        """Make GitHub answer for pull request 50."""
        now = datetime.now(timezone.utc)
        pull = {
            "number": 50,
            "title": "Gr\u00f6\u00dfe \u2014 \u00fcber",
            "created_at": stamp(hours_old, now),
            "head": {"ref": branch},
        }
        self.answer(json.dumps(pull, ensure_ascii=False))

    def answer(self, text: str) -> None:
        (self.api / "repos_o_r_pulls_50.json").write_text(text, "utf-8")

    def run_script(
        self, head: str, flags: tuple[str, ...] = ("-I",), **env: str
    ) -> subprocess.CompletedProcess[str]:
        return subprocess.run(
            [sys.executable, *flags, "-B", str(SCRIPT)]
            + ["--repo", str(self.repo), "--check", self.base, head],
            capture_output=True,
            text=True,
            env={**self.env, **env},
            check=False,
        )

    def calls(self) -> list[str]:
        log = self.api / "calls.log"
        return log.read_text("utf-8").splitlines() if log.exists() else []

    def test_without_a_pull_request_two_rules_are_checked(self) -> None:
        done = self.run_script(self.small)
        self.assertEqual(done.returncode, 0, done)
        self.assertIn("size: OK", done.stdout)
        self.assertIn("\nrefresh: OK", done.stdout)
        self.assertEqual(done.stdout.count("\n"), 2, done.stdout)
        done = self.run_script(self.big)
        self.assertEqual(done.returncode, 1, done)
        self.assertIn("BLOCKED (size)", done.stdout)
        # Without the pull request's number nothing is read.
        done = self.run_script(self.big, GITHUB_REPOSITORY="o/r")
        self.assertEqual(done.returncode, 1, done)
        self.assertEqual(self.calls(), [])

    def test_a_name_that_is_not_utf8_is_printed(self) -> None:
        name = os.fsdecode(b"src/\xfcber.cpp")
        head = self.commit({name: lines(500)}, parent=self.base)
        # In a UTF-8 locale Python encodes what it prints strictly.
        done = self.run_script(head, LC_ALL="C.UTF-8")
        self.assertEqual(done.returncode, 1, done)
        self.assertIn("BLOCKED (size)", done.stdout)
        self.assertIn("ber.cpp 500", done.stdout)

    def test_all_three_rules_are_printed(self) -> None:
        self.respond()
        done = self.run_script(self.small, **self.CI)
        self.assertEqual(done.returncode, 0, done)
        for line in ("size: OK", "\nrefresh: OK", "\nage: OK"):
            self.assertIn(line, done.stdout)
        self.assertEqual(self.calls(), ["api repos/o/r/pulls/50"])

    def test_the_branch_name_lifts_the_size_cap_and_no_other(self) -> None:
        self.respond()
        done = self.run_script(self.big, **self.CI)
        self.assertEqual(done.returncode, 1, done)
        self.assertIn("BLOCKED (size)", done.stdout)
        self.assertIn("age: OK", done.stdout)
        self.respond(branch=SYNC)
        done = self.run_script(self.big, **self.CI)
        self.assertEqual(done.returncode, 0, done)
        self.assertIn("size: OK (an upstream sync", done.stdout)
        self.assertIn("500 added source lines", done.stdout)
        self.respond(hours_old=200, branch=SYNC)
        done = self.run_script(self.big, **self.CI)
        self.assertEqual(done.returncode, 1, done)
        self.assertIn("size: OK (an upstream sync", done.stdout)
        self.assertIn("BLOCKED (expired)", done.stdout)

    def test_an_old_pull_request_fails_and_still_prints_the_others(
        self,
    ) -> None:
        self.respond(hours_old=200)
        done = self.run_script(self.small, **self.CI)
        self.assertEqual(done.returncode, 1, done)
        self.assertIn("size: OK", done.stdout)
        self.assertIn("BLOCKED (expired)", done.stdout)

    def test_the_answer_is_read_as_utf8_in_an_ascii_locale(self) -> None:
        self.respond()
        # Without `-I`, so that the two variables take effect.
        done = self.run_script(
            self.small,
            flags=(),
            LC_ALL="C",
            PYTHONCOERCECLOCALE="0",
            PYTHONUTF8="0",
            **self.CI,
        )
        self.assertEqual(done.returncode, 0, done)
        self.assertIn("age: OK", done.stdout)

    def test_facts_that_cannot_be_read_block(self) -> None:
        done = self.run_script(self.small, **self.CI)
        self.assertEqual(done.returncode, 1, done)
        self.assertIn("BLOCKED (facts not read)", done.stdout)
        self.assertIn("Re-run this job", done.stdout)
        created = {"created_at": "2026-12-14T00:00:00Z"}
        for text in (
            "not json",
            "[]",
            json.dumps(created),
            json.dumps({**created, "head": None}),
            json.dumps({**created, "head": {}}),
            json.dumps({**created, "head": {"ref": None}}),
            json.dumps({"head": {"ref": SYNC}}),
            json.dumps({"head": {"ref": SYNC}, "created_at": "yesterday"}),
        ):
            with self.subTest(response=text):
                self.answer(text)
                done = self.run_script(self.big, **self.CI)
                self.assertEqual(done.returncode, 1, done)
                self.assertIn("BLOCKED (facts not read)", done.stdout)
                self.assertNotIn("size:", done.stdout)

    def test_the_two_commits_are_required(self) -> None:
        done = subprocess.run(
            [sys.executable, "-I", "-B", str(SCRIPT)],
            capture_output=True,
            text=True,
            check=False,
        )
        self.assertEqual(done.returncode, 2, done)


if __name__ == "__main__":
    unittest.main()
