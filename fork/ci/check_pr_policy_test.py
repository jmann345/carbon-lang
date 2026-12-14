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
        name = os.fsdecode(b'src/\xfcber "x".cpp')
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


NOW = datetime(2026, 12, 14, 12, 0, 0, tzinfo=timezone.utc)


def stamp(hours_ago: float) -> str:
    """Return the GitHub timestamp of a moment that many hours before NOW."""
    return (NOW - timedelta(hours=hours_ago)).strftime("%Y-%m-%dT%H:%M:%SZ")


def facts(
    number: int = 50,
    hours_old: float = 1,
    others: tuple[tuple[int, float, bool], ...] = (),
) -> policy.Facts:
    """Return facts for pull request `number`; `others` are open pull
    requests as `(number, hours old, draft)`."""
    return policy.facts_from(
        {
            "pull": {"number": number, "created_at": stamp(hours_old)},
            "open": [
                {"number": n, "created_at": stamp(age), "draft": draft}
                for n, age, draft in ((number, hours_old, False), *others)
            ],
        },
        NOW,
    )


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
        self.assertIn("More commits here cannot clear this", message)

    def test_a_young_and_an_old_pull_request(self) -> None:
        self.assertTrue(policy.age_rule(facts(hours_old=0))[0])
        ok, message = policy.age_rule(facts(hours_old=300))
        self.assertFalse(ok)
        self.assertIn("300 hours ago", message)

    def test_timestamps(self) -> None:
        self.assertEqual(
            policy.parse_time("2026-12-07T08:09:10Z"),
            datetime(2026, 12, 7, 8, 9, 10, tzinfo=timezone.utc),
        )
        for bad in ("2026-12-07T08:09:10", "2026-12-07", "", None, 5, "Z"):
            with self.subTest(value=bad):
                with self.assertRaises(policy.FactsError):
                    policy.parse_time(bad)


class InFlightTest(unittest.TestCase):
    WORK = ["toolchain/check/x.cpp"]

    def rule(self, *others: tuple[int, float, bool], number: int = 50):
        return policy.in_flight_rule(
            facts(number=number, others=others), self.WORK
        )

    def test_the_cap_is_this(self) -> None:
        self.assertEqual(policy.IN_FLIGHT_CAP, 4)

    def test_three_older_pass_and_four_block(self) -> None:
        three = ((41, 5, False), (42, 5, True), (43, 5, False))
        ok, message = self.rule(*three)
        self.assertTrue(ok, message)
        self.assertIn("in flight: OK (3 older", message)
        ok, message = self.rule(*three, (44, 5, True))
        self.assertFalse(ok)
        self.assertTrue(message.startswith("BLOCKED (in flight): 4"), message)
        for line in (
            "#41  ready  5 h old",
            "#42  draft  5 h old",
            "#44  draft",
        ):
            self.assertIn(line, message)
        self.assertIn("This pull request is #50", message)

    def test_newer_pull_requests_do_not_count(self) -> None:
        # Ten newer ones, whatever their state: an older one keeps its place.
        newer = tuple((n, 1, n % 2 == 0) for n in range(51, 61))
        ok, message = self.rule((41, 5, False), *newer)
        self.assertTrue(ok, message)
        self.assertIn("(1 older", message)

    def test_ten_marked_ready_newest_first_do_not_all_pass(self) -> None:
        # Each is judged at its own run against all the others, drafts
        # included: only the four oldest pass.
        everyone = tuple((n, 2, True) for n in range(41, 51))
        passing = [
            n
            for n in range(50, 40, -1)
            if policy.in_flight_rule(
                facts(number=n, others=tuple(o for o in everyone if o[0] != n)),
                self.WORK,
            )[0]
        ]
        self.assertEqual(passing, [44, 43, 42, 41])

    def test_an_expired_pull_request_holds_no_place(self) -> None:
        old = tuple((n, 169, False) for n in range(41, 47))
        ok, message = self.rule(*old, (47, 168, False))
        self.assertTrue(ok, message)
        self.assertIn("(1 older", message)

    def test_record_and_harness_changes_are_not_held(self) -> None:
        four = tuple((n, 5, False) for n in range(41, 45))
        for paths, held in (
            (["fork/STATUS.md"], False),
            (["fork/ci/check_pr_policy.py", "AGENTS.md"], False),
            (
                [".github/workflows/fork_ci.yaml", ".claude/settings.json"],
                False,
            ),
            ([".agents/skills/x/SKILL.md", "fork/rulebook.md"], False),
            (["fork/STATUS.md", "toolchain/check/x.cpp"], True),
            (["fork/conformance/programs/a.carbon"], True),
            (["fork/ci"], True),
            (["fork/STATUS.md.bak"], True),
            ([".github/workflows/other.yaml"], True),
            ([], True),
        ):
            with self.subTest(paths=paths):
                ok, message = policy.in_flight_rule(facts(others=four), paths)
                self.assertEqual(ok, not held, message)
        ok, message = policy.in_flight_rule(facts(others=four), ["AGENTS.md"])
        self.assertIn("changes only record or harness files", message)


class FactsTest(RepoTest):
    FAKE_GH = """#!/usr/bin/env python3
import json, os, sys, urllib.parse
root = os.environ["FAKE_GH_DIR"]
with open(os.path.join(root, "calls.log"), "a") as log:
    log.write(" ".join(sys.argv[1:]) + "\\n")
url = urllib.parse.urlsplit(sys.argv[2])
query = dict(urllib.parse.parse_qsl(url.query))
path = os.path.join(root, url.path.replace("/", "_") + ".json")
if not os.path.exists(path):
    sys.exit("gh: Not Found (HTTP 404)")
data = json.load(open(path))
if "page" in query:
    size, page = int(query["per_page"]), int(query["page"])
    data = data[(page - 1) * size : page * size]
print(json.dumps(data))
"""

    def setUp(self) -> None:
        super().setUp()
        self.api = self.tmp / "api"
        self.api.mkdir()
        bin_dir = self.tmp / "bin"
        bin_dir.mkdir()
        (bin_dir / "gh").write_text(self.FAKE_GH, "utf-8")
        (bin_dir / "gh").chmod(0o755)
        self.env = {
            **os.environ,
            "PATH": f"{bin_dir}:{os.environ.get('PATH', '/usr/bin:/bin')}",
            "FAKE_GH_DIR": str(self.api),
            "GITHUB_REPOSITORY": "o/r",
            "PR_NUMBER": "50",
        }
        self.head = self.commit({"src/new.cpp": lines(5)})

    def respond(self, hours_old: float, others: int) -> None:
        now = datetime.now(timezone.utc)

        def at(hours: float) -> str:
            return (now - timedelta(hours=hours)).strftime("%Y-%m-%dT%H:%M:%SZ")

        pull = {
            "number": 50,
            "created_at": at(hours_old),
            "base": {"ref": "trunk"},
        }
        listing = [pull] + [
            {"number": n, "created_at": at(1), "draft": True}
            for n in range(1, others + 1)
        ]
        (self.api / "repos_o_r_pulls_50.json").write_text(
            json.dumps(pull), "utf-8"
        )
        (self.api / "repos_o_r_pulls.json").write_text(
            json.dumps(listing), "utf-8"
        )

    def run_script(self, *args: str) -> subprocess.CompletedProcess[str]:
        return subprocess.run(
            [sys.executable, "-I", "-B", str(SCRIPT), "--repo", str(self.repo)]
            + ["--check", self.base, self.head, *args],
            capture_output=True,
            text=True,
            env=self.env,
            check=False,
        )

    def test_all_three_caps_are_printed(self) -> None:
        self.respond(hours_old=2, others=2)
        done = self.run_script()
        self.assertEqual(done.returncode, 0, done)
        for line in ("size: OK", "age: OK", "in flight: OK (2 older"):
            self.assertIn(line, done.stdout)
        calls = (self.api / "calls.log").read_text("utf-8").splitlines()
        self.assertEqual(
            calls,
            [
                "api repos/o/r/pulls/50",
                "api repos/o/r/pulls?state=open&base=trunk&per_page=100&page=1",
            ],
        )

    def test_an_old_pull_request_fails_and_still_prints_the_others(
        self,
    ) -> None:
        self.respond(hours_old=200, others=0)
        done = self.run_script()
        self.assertEqual(done.returncode, 1, done)
        self.assertIn("size: OK", done.stdout)
        self.assertIn("BLOCKED (expired)", done.stdout)
        self.assertIn("in flight: OK", done.stdout)

    def test_every_page_of_open_pull_requests_is_read(self) -> None:
        self.respond(hours_old=2, others=120)
        done = self.run_script()
        self.assertEqual(done.returncode, 1, done)
        self.assertIn("BLOCKED (in flight): 49 pull requests", done.stdout)
        calls = (self.api / "calls.log").read_text("utf-8").splitlines()
        self.assertEqual(len(calls), 3, calls)

    def test_facts_that_cannot_be_read_block(self) -> None:
        done = self.run_script()
        self.assertEqual(done.returncode, 1, done)
        self.assertIn("BLOCKED (facts not read)", done.stdout)
        self.assertIn("Re-run this job", done.stdout)
        self.respond(hours_old=2, others=0)
        (self.api / "repos_o_r_pulls.json").write_text('{"x": 1}', "utf-8")
        done = self.run_script()
        self.assertEqual(done.returncode, 1, done)
        self.assertIn("BLOCKED (facts not read)", done.stdout)

    def test_without_a_pull_request_only_the_size_is_checked(self) -> None:
        del self.env["PR_NUMBER"]
        done = self.run_script()
        self.assertEqual(done.returncode, 0, done)
        self.assertEqual(done.stdout.count("\n"), 1, done.stdout)
        self.assertIn("size: OK", done.stdout)

    def test_facts_from_a_file(self) -> None:
        path = self.tmp / "facts.json"
        path.write_text(
            json.dumps(
                {
                    "pull": {"number": 9, "created_at": "2020-01-01T00:00:00Z"},
                    "open": [],
                }
            ),
            "utf-8",
        )
        done = self.run_script("--facts", str(path))
        self.assertEqual(done.returncode, 1, done)
        self.assertIn("BLOCKED (expired)", done.stdout)
        path.write_text('{"pull": {}}', "utf-8")
        done = self.run_script("--facts", str(path))
        self.assertEqual(done.returncode, 1, done)
        self.assertIn("BLOCKED (facts not read)", done.stdout)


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
