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
        self.assertIn("`owner-waiver`", message)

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

    def test_an_upstream_merge_is_over_the_cap_without_a_waiver(self) -> None:
        self.git("checkout", "-q", "--orphan", "upstream")
        self.git("rm", "-q", "-r", "--cached", ".")
        upstream = self.commit({"up/a.cpp": lines(3000)})
        head = self.merge(self.base, upstream, "--allow-unrelated-histories")
        ok, message = self.check(head)
        self.assertFalse(ok)
        self.assertIn("added source lines", message)
        self.assertIn("re-run the lint job", message)
        ok, message = policy.check(self.repo, self.base, head, lambda: True)
        self.assertTrue(ok, message)
        self.assertTrue(
            message.startswith("size: WAIVED by the label `owner-waiver` ("),
            message,
        )

    def test_a_waiver_changes_nothing_under_the_cap(self) -> None:
        head = self.commit({"src/new.cpp": lines(5)})
        waiver = mock.Mock(return_value=True)
        ok, message = policy.check(self.repo, self.base, head, waiver)
        self.assertTrue(ok)
        self.assertTrue(message.startswith("size: OK"), message)
        waiver.assert_not_called()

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


FAKE_GH = """#!/usr/bin/env python3
import os, sys
root = os.environ["FAKE_GH_DIR"]
with open(os.path.join(root, "calls.log"), "a") as log:
    log.write(" ".join(sys.argv[1:]) + "\\n")
path = os.path.join(root, "pull.json")
if not os.path.exists(path):
    sys.exit("gh: Not Found (HTTP 404)")
sys.stdout.write(open(path).read())
"""


class CommandLineTest(RepoTest):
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

    def run_script(
        self, head: str, **env: str
    ) -> subprocess.CompletedProcess[str]:
        return subprocess.run(
            [sys.executable, "-I", "-B", str(SCRIPT), "--repo", str(self.repo)]
            + ["--check", self.base, head],
            capture_output=True,
            text=True,
            env={**self.env, **env},
            check=False,
        )

    def calls(self) -> list[str]:
        log = self.api / "calls.log"
        return log.read_text("utf-8").splitlines() if log.exists() else []

    def labels(self, *names: str) -> None:
        (self.api / "pull.json").write_text(
            json.dumps({"labels": [{"name": name} for name in names]}), "utf-8"
        )

    def test_exit_codes(self) -> None:
        done = self.run_script(self.small)
        self.assertEqual(done.returncode, 0, done)
        self.assertIn("size: OK", done.stdout)
        done = self.run_script(self.big)
        self.assertEqual(done.returncode, 1, done)
        self.assertIn("BLOCKED (size)", done.stdout)
        self.assertEqual(self.calls(), [])

    def test_the_label_is_read_only_when_a_cap_is_exceeded(self) -> None:
        ci = {"GITHUB_REPOSITORY": "o/r", "PR_NUMBER": "7"}
        self.labels("owner-waiver")
        done = self.run_script(self.small, **ci)
        self.assertEqual(done.returncode, 0, done)
        self.assertEqual(self.calls(), [])
        done = self.run_script(self.big, **ci)
        self.assertEqual(done.returncode, 0, done)
        self.assertIn("size: WAIVED by the label `owner-waiver`", done.stdout)
        self.assertIn("500 added source lines", done.stdout)
        self.assertEqual(self.calls(), ["api repos/o/r/pulls/7"])

    def test_another_label_is_no_waiver(self) -> None:
        ci = {"GITHUB_REPOSITORY": "o/r", "PR_NUMBER": "7"}
        self.labels("waiver", "owner-waiver-2", "bug")
        done = self.run_script(self.big, **ci)
        self.assertEqual(done.returncode, 1, done)
        self.assertIn("BLOCKED (size)", done.stdout)
        self.assertNotIn("could not be read", done.stdout)

    def test_labels_that_cannot_be_read_do_not_waive(self) -> None:
        ci = {"GITHUB_REPOSITORY": "o/r", "PR_NUMBER": "7"}
        for text in (None, "not json", "[]", '{"labels": 5}'):
            with self.subTest(response=text):
                if text is None:
                    (self.api / "pull.json").unlink(missing_ok=True)
                else:
                    (self.api / "pull.json").write_text(text, "utf-8")
                done = self.run_script(self.big, **ci)
                self.assertEqual(done.returncode, 1, done)
                self.assertIn("BLOCKED (size)", done.stdout)
                self.assertIn("could not be read", done.stdout)
        # Without the pull request's number nothing is read.
        (self.api / "calls.log").unlink()
        done = self.run_script(self.big, GITHUB_REPOSITORY="o/r")
        self.assertEqual(done.returncode, 1, done)
        self.assertEqual(self.calls(), [])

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
