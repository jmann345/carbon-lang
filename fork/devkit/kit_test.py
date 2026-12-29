#!/usr/bin/env python3
"""Tests for kit.py."""

__copyright__ = """
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
"""

# Each test makes a small checkout and a kit of it. The kit's compiler is a
# script that writes its arguments and the source into the output, so that an
# object shows what it was made from.
#
# Usage: python3 -B fork/devkit/kit_test.py

import contextlib
import fcntl
import io
import json
import os
import shutil
import subprocess
import sys
import tarfile
import tempfile
import threading
import time
import unittest
import zipfile
from pathlib import Path
from typing import Any
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parent))

import kit  # noqa: E402
import pack  # noqa: E402

BASE = f"{pack.BIN}/toolchain/base/_objs"
LLVM = "external/llvm"
COMPILER = """#!/bin/sh
for a in "$@"; do
  if [ "$last" = -o ]; then out=$a; fi
  last=$a
done
echo "$@" > "$out.new"
for a in "$@"; do
  case "$a" in
    "$out") ;;
    *.cpp | *.o) cat "$a" >> "$out.new" || exit 1 ;;
  esac
done
if grep "syntax error" "$out.new" >&2; then exit 1; fi
case "$out" in
  *carbon-busybox) if [ -e no-link ]; then exit 1; fi ;;
esac
cat "$out.new" > "$out"
"""


def write(file: Path, text: str) -> Path:
    file.parent.mkdir(parents=True, exist_ok=True)
    file.write_text(text, "utf-8")
    return file


def compile_step(name: str, at: str = "toolchain/base") -> dict[str, Any]:
    source = f"{at}/{name}.cpp"
    out = f"{pack.BIN}/{at}/_objs/{name}.pic.o"
    args = [f"{LLVM}/bin/clang", "-c", source, "-o", out]
    return {"out": out, "args": args, "source": source, "objects": []}


def artifact(number: int, sha: str, **more: Any) -> dict[str, Any]:
    run = {"head_sha": sha, "repository_id": 5, "head_repository_id": 5}
    return {
        "id": number,
        "expired": False,
        "size_in_bytes": 1,
        "created_at": f"2026-01-01T00:00:{number}Z",
        "workflow_run": {**run, **more.pop("run", {})},
        **more,
    }


class KitTest(unittest.TestCase):
    def setUp(self) -> None:
        place = tempfile.TemporaryDirectory()
        self.addCleanup(place.cleanup)
        self.root = Path(place.name)
        self.repo = self.root / "repo"
        cache = mock.patch.object(kit, "CACHE", self.root / "cache")
        cache.start()
        self.addCleanup(cache.stop)

        self.edit("MODULE.bazel", "module")
        self.edit("toolchain/base/BUILD", "build")
        self.edit("toolchain/base/a.cpp", '#include "toolchain/base/a.h"\n')
        self.edit("toolchain/base/a.h", "// a\n")
        info = '#include "toolchain/base/runtimes_build_info.h"\n'
        self.edit("toolchain/base/b.cpp", "// b\n")
        self.edit("toolchain/base/runtimes.cpp", info)
        self.edit("toolchain/base/0_stamp.cpp", "// stamp\n")
        self.edit("testing/base/helper.cpp", "// helper\n")
        self.edit("toolchain/check/testdata/one.carbon", "")
        self.edit("toolchain/install/include/carbon/expected.h", "")
        self.edit("core/prelude.carbon", "")
        self.edit("core/io.carbon", "")
        self.git("init", "-q")
        self.commit()
        self.kit = self.make_kit()

    def git(self, *args: str) -> str:
        name = ["-c", "user.name=T", "-c", "user.email=t@example.com"]
        command = ["git", "-C", str(self.repo), *name, *args]
        return subprocess.check_output(command, text=True).strip()

    def commit(self) -> str:
        self.git("add", "-A")
        self.git("commit", "-q", "--allow-empty", "-m", "commit")
        return self.git("rev-parse", "HEAD")

    def edit(self, path: str, text: str) -> None:
        write(self.repo / path, text)

    def make_kit(self) -> Path:
        """Write the kit of the checkout as it is, like `pack.pack` does."""
        place = self.root / "cache/kits/1"
        # What the build generates is only in the kit.
        generated = self.root / "generated"
        text = 'names[] = {\n    "core/prelude.carbon",\n};\n'
        write(place / "root" / kit.RUNTIMES, text)
        write(generated / kit.RUNTIMES, text)
        for name in ("toolchain", "core", "testing"):
            (generated / name).symlink_to(self.repo / name)
        # The build's version stamp, which Bazel compiles with other flags.
        stamp = compile_step("0_stamp")
        out = f"{pack.BIN}/toolchain/install/_objs/stamp.o"
        source = stamp["source"]
        args = [f"{LLVM}/bin/clang", "-stamp", source, "-o", out]
        stamp |= {"args": args, "out": out}
        names = ("a", "b", "runtimes")
        steps = [stamp, *(compile_step(name) for name in names)]
        # As in `toolchain/sem_ir`, the first file needs fewer directories.
        steps[3]["args"].insert(1, "-isystem-more")
        signatures = pack.Signatures(generated)
        for step in steps:
            step["signature"] = signatures.of(step)
            write(place / "root" / step["out"], f"kit {step['source']}\n")
        helper = compile_step("helper", "testing/base")
        helper["signature"] = signatures.of(helper)
        steps.append(helper)
        write(place / "root" / helper["out"], "kit testing/base/helper.cpp\n")
        every = [s["out"] for s in steps]
        links = {pack.BUSYBOX: every[:-1], pack.FILE_TEST: every}
        for goal, objects in links.items():
            args = [f"{LLVM}/bin/clang", "-o", goal, *objects]
            link = {"out": goal, "args": args, "source": "", "objects": objects}
            steps.append(link)
        graph = {
            "llvm": LLVM,
            "inputs": pack.build_inputs(self.repo),
            "absent": [],
            "sources": self.git("ls-files", "*.cpp").split(),
            "steps": steps,
        }
        write(place / "graph.json", json.dumps(graph))
        write(place / "llvm/bin/clang", COMPILER).chmod(0o755)
        core = place / "root" / kit.INSTALL / "core"
        write(core / "prelude_manifest.txt", "prelude.carbon\n")
        write(core / "core_library_manifest.txt", "io.carbon\n")
        write(place / "root" / kit.INSTALL / "install_digest.txt", "kit's")
        head = "// Generated.\nconst char* tests[] = {\n"
        entry = '    "toolchain/check/testdata/one.carbon",\n'
        text = f"{head}{entry}    nullptr,\n}};\n"
        write(place / "root" / kit.TEST_LIST, text)
        return place

    def build(self, goal: str = pack.BUSYBOX) -> tuple[list[str], str]:
        """Build in a new process's stead; return what was compiled and what
        was printed besides."""
        printed = io.StringIO()
        with contextlib.redirect_stderr(printed):
            workspace = kit.Workspace(self.repo, self.kit)
            workspace.build(goal)
        self.binary = (workspace.exec / goal).read_text("utf-8")
        self.exec = workspace.exec
        lines = printed.getvalue().splitlines()
        compiled = [
            line.split("] ")[1].rsplit("/", 1)[1]
            for line in lines
            if line.startswith("[")
        ]
        rest = [line for line in lines if not line.startswith(("[", "Link"))]
        return sorted(compiled), "\n".join(rest)

    def test_unchanged_checkout_compiles_nothing(self) -> None:
        self.assertEqual(self.build(), ([], ""))
        self.assertIn("kit toolchain/base/a.cpp", self.binary)

    def test_edit_compiles_what_reads_the_file(self) -> None:
        self.build()
        self.edit("toolchain/base/a.h", "// changed\n")
        self.assertEqual(self.build(), (["a.cpp"], ""))
        self.assertNotIn("kit toolchain/base/a.cpp", self.binary)
        self.assertIn("kit toolchain/base/b.cpp", self.binary)
        self.assertEqual(self.build(), ([], ""))
        # The kit is shared by all checkouts and must stay as it was.
        packed = self.kit / "root" / BASE / "a.pic.o"
        self.assertEqual(packed.read_text(), "kit toolchain/base/a.cpp\n")

    def test_going_back_compiles_again(self) -> None:
        self.edit("toolchain/base/b.cpp", "// changed\n")
        self.assertEqual(self.build()[0], ["b.cpp"])
        self.edit("toolchain/base/b.cpp", "// b\n")
        self.assertEqual(self.build()[0], ["b.cpp"])
        self.assertNotIn("changed", self.binary)

    def test_new_and_removed_sources(self) -> None:
        self.edit("toolchain/base/c.cpp", "// new c\n")
        self.edit("toolchain/base/c_test.cpp", "// a unit test\n")
        self.assertEqual(self.build(), (["c.cpp"], ""))
        self.assertIn("// new c", self.binary)
        new = (self.exec / BASE / "c.pic.o").read_text("utf-8")
        self.assertNotIn("-stamp", new)
        self.assertIn("-isystem-more", new)
        (self.repo / "toolchain/base/b.cpp").unlink()
        self.assertEqual(self.build(), ([], ""))
        self.assertNotIn("base/b", self.binary)
        self.edit("toolchain/other/d.cpp", "")
        self.assertIn("not compiled: toolchain/other/d.cpp", self.build()[1])

    def test_new_file_is_linked_where_its_neighbours_are(self) -> None:
        self.edit("toolchain/base/c.cpp", "// new c\n")
        self.edit("testing/base/more.cpp", "// for tests\n")
        # `carbon` has none of the libraries that a file for tests needs.
        self.assertEqual(self.build(), (["c.cpp"], ""))
        self.assertNotIn("// for tests", self.binary)
        self.assertEqual(self.build(pack.FILE_TEST), (["more.cpp"], ""))
        self.assertIn("// for tests", self.binary)
        self.assertIn("// new c", self.binary)

    def test_failed_compile_is_not_kept(self) -> None:
        self.edit("toolchain/base/b.cpp", "syntax error\n")
        for _ in range(2):
            with self.assertRaisesRegex(SystemExit, "1 step"):
                self.build()
        # What was there before the failed compile is gone.
        self.edit("toolchain/base/b.cpp", "// b\n")
        self.assertEqual(self.build()[0], ["b.cpp"])
        self.assertIn("// b\n", self.binary)

    def test_digest_follows_the_installation(self) -> None:
        # The driver would link the prelude of another build without it.
        def digest() -> str:
            self.build()
            file = self.exec / kit.INSTALL / "install_digest.txt"
            return file.read_text("utf-8")

        first = digest()
        self.assertEqual(digest(), first)
        self.edit("core/prelude.carbon", "// changed\n")
        self.assertNotEqual(digest(), first)
        self.edit("core/prelude.carbon", "")
        self.assertEqual(digest(), first)
        self.edit("toolchain/base/b.cpp", "// changed\n")
        self.assertNotEqual(digest(), first)
        place = self.exec
        other = self.kit.with_name("2")
        shutil.copytree(self.kit, other, symlinks=True)
        self.kit = other
        self.edit("toolchain/base/b.cpp", "// b\n")
        self.assertNotEqual(digest(), first)
        self.assertNotEqual(self.exec, place)
        packed = self.kit / "root" / kit.INSTALL / "install_digest.txt"
        self.assertEqual(packed.read_text("utf-8"), "kit's")

    def test_interrupted_build_leaves_nothing_behind(self) -> None:
        self.build()
        self.edit("toolchain/base/b.cpp", "// abandoned\n")
        self.edit("toolchain/base/a.h", "// abandoned\n")
        run = kit.Workspace.run

        def stopped(workspace: kit.Workspace, step: pack.Step) -> str:
            if step["source"].endswith("a.cpp"):
                while f"{BASE}/b.pic.o" not in workspace.built:
                    time.sleep(0.01)
                raise KeyboardInterrupt
            return run(workspace, step)

        with mock.patch.object(kit.Workspace, "run", stopped):
            with self.assertRaises(KeyboardInterrupt):
                self.build()
            # The next attempt goes on where this one stopped.
            with self.assertRaises(KeyboardInterrupt):
                with mock.patch.object(kit, "print", create=True) as printed:
                    self.build()
            self.assertNotIn("b.cpp", str(printed.mock_calls))
        self.edit("toolchain/base/b.cpp", "// b\n")
        self.edit("toolchain/base/a.h", "// a\n")
        self.assertEqual(self.build(), (["a.cpp", "b.cpp"], ""))
        self.assertNotIn("abandoned", self.binary)

    def stop_after(self, wanted: str) -> None:
        """Build, and stop as soon as a step has written its output."""
        run = kit.Workspace.run

        def stopped(workspace: kit.Workspace, step: pack.Step) -> str:
            run(workspace, step)
            if step["out"].endswith(wanted):
                raise KeyboardInterrupt
            return ""

        with mock.patch.object(kit.Workspace, "run", stopped):
            with self.assertRaises(KeyboardInterrupt):
                self.build()

    def test_stop_before_the_first_record(self) -> None:
        self.build()
        self.edit("toolchain/base/b.cpp", "// abandoned\n")
        self.stop_after("b.pic.o")
        self.edit("toolchain/base/b.cpp", "// b\n")
        self.assertEqual(self.build(), (["b.cpp"], ""))
        self.assertNotIn("abandoned", self.binary)

    def test_stop_in_the_link(self) -> None:
        self.build()
        self.edit("toolchain/base/b.cpp", "// abandoned\n")
        self.stop_after(pack.BUSYBOX)
        self.edit("toolchain/base/b.cpp", "// b\n")
        self.build()
        self.assertNotIn("abandoned", self.binary)

    def test_interrupt_cancels_the_queue(self) -> None:
        for n in range(40):
            self.edit(f"toolchain/base/more{n}.cpp", "")
        started = []

        def stopped(_: kit.Workspace, step: pack.Step) -> str:
            started.append(step["source"])
            time.sleep(0.05)
            raise KeyboardInterrupt

        with mock.patch.object(os, "cpu_count", lambda: 4):
            with mock.patch.object(kit.Workspace, "run", stopped):
                with self.assertRaises(KeyboardInterrupt):
                    self.build()
        self.assertLess(len(started), 40)

    def test_edit_during_a_compile(self) -> None:
        self.build()
        self.edit("toolchain/base/b.cpp", "// first\n")
        run = kit.Workspace.run

        def late(workspace: kit.Workspace, step: pack.Step) -> str:
            self.edit("toolchain/base/b.cpp", "// second\n")
            return run(workspace, step)

        with mock.patch.object(kit.Workspace, "run", late):
            with self.assertRaisesRegex(SystemExit, "1 step"):
                self.build()
        self.edit("toolchain/base/b.cpp", "// first\n")
        self.assertEqual(self.build(), (["b.cpp"], ""))
        self.assertNotIn("second", self.binary)

    def test_edit_before_a_compile(self) -> None:
        for name in ("a", "b", "c"):
            text = '#include "toolchain/base/a.h"\n// changed\n'
            self.edit(f"toolchain/base/{name}.cpp", text)
        started = []

        def edited(_: kit.Workspace, step: pack.Step) -> str:
            started.append(step["source"])
            self.edit("toolchain/base/a.h", "// changed\n")
            return ""

        # What was not compiled yet would be thrown away.
        with mock.patch.object(os, "cpu_count", lambda: 1):
            with mock.patch.object(kit.Workspace, "run", edited):
                with self.assertRaisesRegex(SystemExit, "3 step"):
                    self.build()
        self.assertEqual(len(started), 1)
        self.assertEqual(self.build(), (["a.cpp", "b.cpp", "c.cpp"], ""))

    def test_a_step_holds_the_lock(self) -> None:
        with (self.root / "lock").open("w") as lock:
            fcntl.flock(lock, fcntl.LOCK_EX)
            workspace = kit.Workspace(self.repo, self.kit, lock.fileno())
            note = self.root / "started"
            command = ["/bin/sh", "-c", f"touch {note}; sleep 1"]
            step = {"out": "x", "args": command, "source": "", "objects": []}
            thread = threading.Thread(target=workspace.run, args=(step,))
            thread.start()
            while not note.exists():
                time.sleep(0.01)
        # Closed here, as when this process ends.
        with (self.root / "lock").open("w") as other:
            with self.assertRaises(BlockingIOError):
                fcntl.flock(other, fcntl.LOCK_EX | fcntl.LOCK_NB)
            thread.join()
            fcntl.flock(other, fcntl.LOCK_EX | fcntl.LOCK_NB)

    def test_main_gives_its_steps_the_lock(self) -> None:
        self.edit("toolchain/base/b.cpp", "// changed\n")
        held = []

        def run(workspace: kit.Workspace, _: pack.Step) -> str:
            held.append(os.path.samestat(os.fstat(workspace.lock), lock.stat()))
            return "stop here"

        lock = self.root / "cache/lock"
        with mock.patch.object(kit.Workspace, "run", run):
            with self.assertRaises(SystemExit):
                self.call_main("build")
        self.assertEqual(held, [True])

    def test_two_checkouts_have_two_workspaces(self) -> None:
        self.build()
        first = self.exec
        other = self.root / "other"
        shutil.copytree(self.repo, other)
        self.repo = other
        self.build()
        self.assertNotEqual(self.exec, first)

    def next_kit(self) -> None:
        """Go on with a newer kit of the same content, as CI packs them."""
        self.kit = shutil.copytree(self.kit, self.kit.with_name("2"))

    def test_objects_are_reused_with_a_newer_kit(self) -> None:
        self.edit("toolchain/base/a.h", "// changed\n")
        self.edit("toolchain/base/b.cpp", "// changed\n")
        self.assertEqual(self.build(), (["a.cpp", "b.cpp"], ""))
        first = self.exec
        self.next_kit()
        self.edit("toolchain/base/b.cpp", "// changed again\n")
        said = "Objects from other builds: 1"
        self.assertEqual(self.build(), (["b.cpp"], said))
        self.assertNotEqual(self.exec, first)
        self.assertNotIn("kit toolchain/base/a.cpp", self.binary)
        self.assertIn("// changed again", self.binary)
        self.assertEqual(self.build(), ([], ""))
        # A later change leaves the other build's object as it was.
        kept = (first / BASE / "a.pic.o").read_text("utf-8")
        self.edit("toolchain/base/a.cpp", "// changed too\n")
        self.assertEqual(self.build(), (["a.cpp"], ""))
        self.assertEqual((first / BASE / "a.pic.o").read_text("utf-8"), kept)

    def test_objects_of_a_different_build_are_not_reused(self) -> None:
        self.edit("toolchain/base/a.h", "// changed\n")
        self.assertEqual(self.build()[0], ["a.cpp"])
        self.next_kit()
        # For example another patch of LLVM, whose headers no signature covers.
        graph = json.loads((self.kit / "graph.json").read_text("utf-8"))
        graph["inputs"]["MODULE.bazel"] = "other"
        write(self.kit / "graph.json", json.dumps(graph))
        compiled, said = self.build()
        self.assertEqual(compiled, ["a.cpp"])
        self.assertNotIn("other builds", said)

    def test_objects_of_a_stopped_build_are_not_reused(self) -> None:
        self.edit("toolchain/base/a.h", "// changed\n")
        self.stop_after("a.pic.o")
        first = kit.Workspace(self.repo, self.kit)
        write(first.exec / BASE / "a.pic.o", "half")
        self.next_kit()
        self.assertEqual(self.build(), (["a.cpp"], ""))
        self.assertNotIn("half", self.binary)

    def test_stop_while_objects_are_taken(self) -> None:
        self.edit("toolchain/base/b.cpp", "// abandoned\n")
        self.build()
        self.next_kit()
        link = Path.hardlink_to

        def stop(path: Path, target: Path) -> None:
            link(path, target)
            raise KeyboardInterrupt

        with mock.patch.object(Path, "hardlink_to", stop):
            with self.assertRaises(KeyboardInterrupt):
                self.build()
        self.edit("toolchain/base/b.cpp", "// b\n")
        self.assertEqual(self.build(), (["b.cpp"], ""))
        self.assertNotIn("abandoned", self.binary)

    def test_a_build_without_its_kit_is_ignored(self) -> None:
        self.edit("toolchain/base/a.h", "// changed\n")
        self.build()
        old = self.kit
        self.next_kit()
        shutil.rmtree(old)
        self.assertEqual(self.build(), (["a.cpp"], ""))

    def other_checkout(self) -> Path:
        """Build the first checkout, go on with a copy of it, and return the
        first one's workspace."""
        self.call_main("build")
        (first,) = (self.root / "cache/work").iterdir()
        self.repo = shutil.copytree(self.repo, self.root / "other")
        self.call_main("build")
        return first

    def test_builds_of_a_deleted_checkout_are_deleted(self) -> None:
        first = self.other_checkout()
        self.assertTrue(first.exists())
        shutil.rmtree(self.root / "repo")
        self.call_main("build")
        (left,) = (self.root / "cache/work").iterdir()
        self.assertNotEqual(left, first)
        self.assertEqual((left / "checkout").read_text(), str(self.repo))

    def test_stopped_first_run_is_deleted_with_its_checkout(self) -> None:
        with mock.patch.object(
            shutil, "copytree", side_effect=KeyboardInterrupt
        ):
            with self.assertRaises(KeyboardInterrupt):
                self.call_main("build")
        self.assertEqual(len(list((self.root / "cache/work").iterdir())), 1)
        self.repo = Path(shutil.move(self.repo, self.root / "other"))
        self.call_main("build")
        self.assertEqual(len(list((self.root / "cache/work").iterdir())), 1)

    def test_workspace_of_an_older_version_gets_a_note(self) -> None:
        first = self.other_checkout()
        (first / "checkout").unlink()
        self.repo = self.root / "repo"
        self.call_main("build")
        self.assertEqual((first / "checkout").read_text(), str(self.repo))

    def test_stopped_deletion_is_finished_later(self) -> None:
        def stop(place: Path) -> None:
            (place / "checkout").unlink()
            raise KeyboardInterrupt

        first = self.other_checkout()
        shutil.rmtree(self.root / "repo")
        with mock.patch.object(shutil, "rmtree", stop):
            with self.assertRaises(KeyboardInterrupt):
                self.call_main("build")
        # What is left can't be taken for something whole.
        self.assertFalse(first.exists())
        self.assertEqual(len(list(first.parent.iterdir())), 2)
        self.call_main("build")
        self.assertEqual(len(list(first.parent.iterdir())), 1)

    def test_stopped_download_is_deleted(self) -> None:
        cache = self.root / "cache"
        write(cache / "kits/5.part/kit.zip", "")
        self.call_main("build")
        self.assertEqual([k.name for k in cache.glob("kits/*")], ["1"])

    def test_failed_link_is_not_kept(self) -> None:
        self.edit("no-link", "")
        for _ in range(2):
            with self.assertRaisesRegex(SystemExit, "1 step"):
                self.build()
        (self.repo / "no-link").unlink()
        self.assertEqual(self.build(), ([], ""))
        self.assertIn("kit toolchain/base/a.cpp", self.binary)

    def call_main(self, *args: str) -> int:
        command = ["kit.py", "--repo", str(self.repo), *args]
        with mock.patch.object(kit, "fetch", lambda *_: self.kit):
            with mock.patch.object(sys, "argv", command):
                with contextlib.redirect_stderr(io.StringIO()):
                    return kit.main()

    def make_test_binary(self, script: str) -> None:
        # What the link makes here is no program.
        self.build(pack.FILE_TEST)
        binary = self.exec / pack.FILE_TEST
        write(binary, f"#!/bin/sh\n{script}").chmod(0o755)

    def test_main_returns_what_the_tests_return(self) -> None:
        note = self.root / "note"
        for command, flag in (
            ("test", "--gtest_brief=1"),
            ("update", "--autoupdate"),
        ):
            self.make_test_binary(f'echo "$@" > {note}\nexit 3\n')
            self.assertEqual(self.call_main(command), 3)
            self.assertEqual(note.read_text("utf-8"), f"{flag}\n")

    def test_update_runs_until_nothing_changes(self) -> None:
        one = "toolchain/check/testdata/one.carbon"
        note = self.root / "note"

        def passes(changing: int, *args: str, code: int = 0) -> int:
            """Run with a test binary of which that many passes change a
            file; return how many it made."""
            self.edit(one, "")
            note.unlink(missing_ok=True)
            self.make_test_binary(
                f"echo >> {note}\n"
                f"if [ $(wc -l < {note}) -le {changing} ]; then\n"
                f"  echo >> {one}\n"
                "fi\n"
                f"exit {code}\n"
            )
            self.assertEqual(self.call_main(*args), code)
            return len(note.read_text("utf-8"))

        for files in ([], [str(self.repo / one)]):
            for changing in range(4):
                self.assertEqual(
                    passes(changing, "update", *files), changing + 1
                )
            with self.assertRaisesRegex(SystemExit, "Pass 4 .* still changed"):
                passes(4, "update", *files)
            self.assertEqual(len(note.read_text("utf-8")), 4)
        # A crash is not repeated, and `test` is one pass whatever changes.
        self.assertEqual(passes(4, "update", code=3), 1)
        self.assertEqual(passes(4, "test"), 1)

    def test_main_keeps_the_tracked_scoreboard(self) -> None:
        note = self.root / "note"
        runner = f"import sys\nopen({str(note)!r}, 'w').write(str(sys.argv))\n"
        self.edit("fork/conformance/runner.py", runner + "sys.exit(4)\n")
        self.assertEqual(self.call_main("conformance", "--filter", "x"), 4)
        args = note.read_text("utf-8")
        self.assertIn(f"--out={self.root}/cache/work/", args)
        self.assertIn("'--filter', 'x'", args)

    def test_change_of_the_build_is_named(self) -> None:
        self.edit("toolchain/base/BUILD", "changed")
        self.edit("bazel/new.bzl", "new")
        warning = self.build()[1]
        self.assertIn("WARNING", warning)
        self.assertIn("bazel/new.bzl, toolchain/base/BUILD", warning)
        self.assertNotIn("MODULE.bazel", warning)

    def test_lists_follow_the_checkout(self) -> None:
        self.edit("toolchain/check/testdata/two.carbon", "")
        (self.repo / "toolchain/check/testdata/one.carbon").unlink()
        self.edit("core/prelude/new.carbon", "")
        # The prelude's file names are compiled into the toolchain.
        self.assertEqual(self.build(), (["runtimes.cpp"], ""))
        header = (self.exec / kit.RUNTIMES).read_text("utf-8")
        names = '    "core/prelude.carbon",\n    "core/prelude/new.carbon",\n'
        self.assertEqual(header, f"names[] = {{\n{names}}};\n")
        packed = (self.kit / "root" / kit.RUNTIMES).read_text("utf-8")
        self.assertNotIn("new.carbon", packed)
        tests = (self.exec / kit.TEST_LIST).read_text("utf-8")
        self.assertIn('"toolchain/check/testdata/two.carbon",', tests)
        self.assertNotIn("one.carbon", tests)
        core = self.exec / kit.INSTALL / "core"
        manifest = (core / "prelude_manifest.txt").read_text("utf-8")
        self.assertEqual(manifest.split(), sorted(manifest.split()))
        self.assertIn("prelude/new.carbon", manifest)
        self.assertTrue((core / "prelude/new.carbon").exists())

    def test_unknown_test_is_an_error(self) -> None:
        workspace = kit.Workspace(self.repo, self.kit)
        one = "toolchain/check/testdata/one.carbon"
        command = workspace.test_command([str(self.repo / one)], "--flag")
        self.assertEqual(command[1:], ["--flag", f"--file_tests={one}"])
        wrong = str(self.repo / "toolchain/check/testdata/wrong.carbon")
        with self.assertRaisesRegex(SystemExit, "wrong.carbon"):
            workspace.test_command([wrong], "--flag")

    def fetch(self, artifacts: list[dict[str, Any]], **answers: str) -> str:
        """Run `kit.fetch` with a `gh` that has these artifacts; return the
        name of the kit it chose."""
        fake = self.root / "gh"
        data = io.BytesIO()
        with tarfile.open(fileobj=data, mode="w:gz") as tar:
            tar.add(self.kit / "graph.json", "graph.json")
            if "llvm" in answers:
                tar.add(answers["llvm"], "llvm")
        fake.mkdir(exist_ok=True)
        with zipfile.ZipFile(fake / "zip", "w") as archive:
            archive.writestr("devkit.tar.gz", data.getvalue())
        write(fake / "list", json.dumps({"artifacts": artifacts}))
        write(fake / "head", answers.get("head", ""))
        script = f"""#!/bin/sh
        case "$2" in
          */zip) cat {fake}/zip;;
          */pulls/*) cat {fake}/head;;
          *) cat {fake}/list;;
        esac
        """
        write(fake / "bin/gh", script).chmod(0o755)
        path = f"{fake}/bin:{os.environ['PATH']}"
        pull = 7 if "head" in answers else None
        with mock.patch.dict(os.environ, PATH=path):
            with contextlib.redirect_stderr(io.StringIO()):
                place = kit.fetch(self.repo, pull)
        self.assertTrue((place / "graph.json").exists())
        return place.name

    def test_kits_share_equal_files(self) -> None:
        large = "x" * kit.SHARED_SIZE
        for name in ("equal", "differs", "mode"):
            write(self.kit / "llvm" / name, large)
        write(self.kit / "llvm/small", "x")
        (self.kit / "llvm/link").symlink_to("equal")
        packed = shutil.copytree(
            self.kit / "llvm", self.root / "llvm", symlinks=True
        )
        # Only the content tells it apart.
        write(packed / "differs", f"{large[1:]}y")
        shutil.copystat(self.kit / "llvm/differs", packed / "differs")
        write(packed / "only_here", large)
        (packed / "mode").chmod(0o755)
        # A link can lead to another file system, so nothing is linked there.
        shutil.copytree(packed, self.root / "elsewhere/llvm", symlinks=True)
        (self.root / "cache/kits/3").symlink_to(self.root / "elsewhere")
        # The kit of this link is gone.
        (self.root / "cache/kits/12").symlink_to(self.root / "nowhere")
        name = self.fetch([artifact(12, self.commit())], llvm=str(packed))
        new = self.kit.with_name(name) / "llvm"
        shared = [
            file.name
            for file in sorted(new.iterdir())
            if file.is_file()
            and not file.is_symlink()
            and file.stat().st_nlink > 1
        ]
        self.assertEqual(shared, ["equal"])
        for file in packed.iterdir():
            if file.is_file():
                self.assertEqual(
                    (new / file.name).read_text(), file.read_text()
                )
        self.assertTrue((new / "link").is_symlink())

    def test_fetch_chooses(self) -> None:
        old, new = self.git("rev-parse", "HEAD"), self.commit()
        kits = [
            artifact(11, old),
            artifact(12, new),
            artifact(13, "f" * 40),
            artifact(14, new, expired=True),
            artifact(15, new, run={"head_repository_id": 6}),
        ]
        # The newest of a commit that the checkout holds.
        self.assertEqual(self.fetch(kits), "12")
        self.assertEqual(self.fetch([kits[2], kits[0]]), "11")
        # Without one, the newest of any commit.
        self.assertEqual(self.fetch([kits[2]]), "13")
        # The kit of a pull request's head, and no other.
        self.assertEqual(self.fetch(kits, head="f" * 40), "13")
        with self.assertRaisesRegex(SystemExit, "without `--pr`"):
            self.fetch(kits, head="e" * 40)
        with self.assertRaisesRegex(SystemExit, "No kit"):
            self.fetch(kits[3:])


if __name__ == "__main__":
    unittest.main()
