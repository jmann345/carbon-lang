#!/usr/bin/env python3
"""Builds and tests the toolchain in a session, from a kit that CI packed."""

__copyright__ = """
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
"""

# This needs Linux on x86-64, `gh`, and no Bazel. It downloads the kit (see
# pack.py) that fits the checkout best, compiles the C++ files that differ from
# the kit's, links, and runs what was asked for.
#
# Usage: kit.py [--repo DIR] [--pr N] COMMAND
#   build                  compile and link; print the path of `carbon`
#   test [FILE...]         run the golden tests, all or the given ones
#   update [FILE...]       rewrite the expected output of the golden tests, in
#                          as many passes as it takes to settle
#   carbon ARG...          run `carbon ARG...`, for example `carbon compile`
#   conformance [ARG...]   run fork/conformance/runner.py with that `carbon`
#                          (the gate adds --extra-compile-arg=--verify-llvm-ir,
#                          and runs it again with --optimize=none and speed)
#
# DIR is the checkout to build, by default the one that holds this file. With
# `--pr` the kit is the one that a run of `Fork CI` by hand (mode `gate`) packed
# for the head of that pull request; without it, the newest one of a commit that
# DIR contains.
#
# An object that another build in the same cache made from the same files, with
# a kit of the same build inputs, isn't compiled again. So agents that work side
# by side save time if they share a cache.
#
# `test` and `update` don't link `carbon`. So after a change or a merge, run
# `build` again and use the path that it prints then. It is another one if there
# is a newer kit, and the earlier path can lead to the old compiler for good.
#
# What it downloads and builds is in ~/.cache/devkit, or in $CARBON_DEVKIT: 1.6
# GB for the first kit, and less for each other one, because equal files are
# stored once. The first run after a checkout is deleted deletes its builds.
# The C++ unit tests are not in the kit: only `Fork CI` runs them.

import argparse
import concurrent.futures
import fcntl
import filecmp
import functools
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import tarfile
import zipfile
from pathlib import Path
from typing import Any

from pack import BIN, BUSYBOX, FILE_TEST, Signatures, Step, build_inputs

SLUG = "jmann345/carbon-lang"
CACHE = Path(os.environ.get("CARBON_DEVKIT", Path.home() / ".cache/devkit"))
INSTALL = f"{BIN}/toolchain/install"
TEST_LIST = f"{BIN}/toolchain/testing/file_test_autogen_manifest.cpp"
# Holds a list of the prelude's files, from which `carbon` builds its runtimes.
RUNTIMES = f"{BIN}/toolchain/base/runtimes_build_info.h"
ENV = {"PATH": "/bin:/usr/bin", "PWD": "/proc/self/cwd", "LANG": "C.UTF-8"}
UPDATE_PASSES = 4
# Smaller files take little space, and there are many of them.
SHARED_SIZE = 1 << 16


def fetch(repo: Path, pull: int | None) -> Path:
    """Return the directory of a kit, downloaded unless it is there."""
    api = f"repos/{SLUG}/actions/artifacts"
    listing = ["gh", "api", f"{api}?name=devkit&per_page=100"]
    found = json.loads(subprocess.check_output(listing))["artifacts"]
    kits = [
        a
        for a in found
        if not a["expired"]
        # A pull request from another repository could pack anything.
        and a["workflow_run"]["head_repository_id"]
        == a["workflow_run"]["repository_id"]
    ]
    if pull:
        head = ["gh", "api", f"repos/{SLUG}/pulls/{pull}", "--jq", ".head.sha"]
        sha = subprocess.check_output(head, text=True).strip()
        kits = [a for a in kits if a["workflow_run"]["head_sha"] == sha]
    if not kits and pull:
        sys.exit(
            f"No kit of the head of #{pull}: try it without `--pr`, or run "
            "`Fork CI` on its branch with mode=gate."
        )
    if not kits:
        sys.exit("No kit: run `Fork CI` on a branch with mode=gate.")

    def landed(kit: dict[str, Any]) -> bool:
        sha = kit["workflow_run"]["head_sha"]
        test = ["git", "merge-base", "--is-ancestor", sha, "HEAD"]
        done = subprocess.run(test, cwd=repo, stderr=subprocess.DEVNULL)
        return done.returncode == 0

    # The newest kit of a commit this checkout holds, or the newest one.
    kits.sort(key=lambda a: a["created_at"], reverse=True)
    kit = next(filter(landed, kits), kits[0])
    place = CACHE / "kits" / str(kit["id"])
    if not place.exists():
        commit = kit["workflow_run"]["head_sha"][:9]
        print(f"Fetching the kit of {commit}", file=sys.stderr)
        part = place.with_suffix(".part")
        shutil.rmtree(part, ignore_errors=True)
        part.mkdir(parents=True)
        with (part / "kit.zip").open("wb") as out:
            command = ["gh", "api", f"{api}/{kit['id']}/zip"]
            subprocess.run(command, stdout=out, check=True)
        with zipfile.ZipFile(part / "kit.zip") as archive:
            with archive.open("devkit.tar.gz") as data:
                with tarfile.open(fileobj=data, mode="r|gz") as tar:
                    tar.extractall(part, filter="data")
        (part / "kit.zip").unlink()
        share(part)
        # A link to a kit that another cache no longer has.
        place.unlink(missing_ok=True)
        part.rename(place)
    return place


def share(kit: Path) -> None:
    """Replace the files of a new kit that another kit has too by links.

    Most of a kit is LLVM, which seldom changes. Nothing writes into a kit.
    """
    # A link can lead to another file system.
    others = [
        k
        for k in kit.parent.iterdir()
        if k.is_dir() and not k.is_symlink() and k != kit
    ]
    for file in [f for f in kit.rglob("*") if not f.is_symlink()]:
        if not file.is_file() or file.stat().st_size < SHARED_SIZE:
            continue
        for other in others:
            twin = other / file.relative_to(kit)
            if (
                twin.is_file()
                and not twin.is_symlink()
                and twin.stat().st_mode == file.stat().st_mode
                and filecmp.cmp(twin, file, shallow=False)
            ):
                file.unlink()
                file.hardlink_to(twin)
                break


def prune() -> None:
    """Delete what was built for checkouts that are gone."""
    # What is left of a deletion or of a download that was stopped.
    for rest in [*CACHE.glob("work/*.gone"), *CACHE.glob("kits/*.part")]:
        shutil.rmtree(rest)
    for note in list(CACHE.glob("work/*/checkout")):
        if not Path(note.read_text("utf-8")).exists():
            root = note.parent
            shutil.rmtree(root.rename(root.with_name(f"{root.name}.gone")))


class Workspace:
    """A checkout laid over a kit, with what was built from both."""

    def __init__(self, repo: Path, kit: Path, lock: int | None = None) -> None:
        name = hashlib.sha1(f"{repo} {kit.name}".encode()).hexdigest()[:12]
        self.repo = repo
        self.kit = kit
        self.lock = lock
        self.root = CACHE / "work" / name
        self.graph = json.loads((kit / "graph.json").read_text("utf-8"))
        self.state = self.root / "built.json"
        self.exec = self.root / "exec"
        if not self.state.exists():
            shutil.rmtree(self.root, ignore_errors=True)
            self.exec.mkdir(parents=True)
            self.put(self.root / "checkout", str(repo))
            shutil.copytree(
                kit / "root/bazel-out",
                self.exec / "bazel-out",
                copy_function=os.link,
                symlinks=True,
                ignore=lambda at, _: ["external"] if at.endswith(BIN) else [],
            )
            for name in ("external", f"{BIN}/external"):
                (self.exec / name).symlink_to(kit / "root" / name)
            # The installation is where a packaged toolchain has it.
            home = self.root / "toolchain/lib/carbon"
            home.parent.mkdir(parents=True)
            (self.exec / INSTALL).rename(home)
            (self.exec / INSTALL).symlink_to(home)
            steps = [s for s in self.graph["steps"] if s["source"]]
            self.built = {s["out"]: s["signature"] for s in steps}
            self.save()
        # An older version of this didn't write it.
        self.put(self.root / "checkout", str(repo))
        self.built = json.loads(self.state.read_text("utf-8"))
        self.lay_out()
        old, new = self.graph["inputs"], build_inputs(repo)
        changed = {f for f in old | new if old.get(f) != new.get(f)}
        if changed:
            print(
                "WARNING: only Bazel can evaluate a change of the build, and "
                "these files differ from the kit's. A new or removed source "
                "file is handled here; for anything else, trust `Fork CI`: "
                + ", ".join(sorted(changed)),
                file=sys.stderr,
            )

    def put(self, path: Path, text: str) -> None:
        """Write a file of the workspace, never the kit's through a link."""
        if not path.exists() or path.read_text("utf-8") != text:
            part = path.with_name(f"{path.name}.part")
            part.write_text(text, "utf-8")
            part.replace(path)

    def save(self) -> None:
        """Record what is built; this process may be stopped at any time."""
        part = self.state.with_suffix(".part")
        part.write_text(json.dumps(self.built), "utf-8")
        part.replace(self.state)

    def link(self, path: Path, target: Path) -> None:
        path.parent.mkdir(parents=True, exist_ok=True)
        if not path.is_symlink() or path.readlink() != target:
            path.unlink(missing_ok=True)
            path.symlink_to(target)

    def relist(self, path: str, pattern: str, names: list[str]) -> None:
        """Replace the strings of a generated list that match a pattern."""
        text = (self.exec / path).read_text("utf-8")
        entry = re.compile(f'^    "{pattern}",\n', re.M)
        old = entry.findall(text)
        new = [f'    "{name}",\n' for name in names]
        if set(old) != set(new):
            first = text.index(old[0])
            text = entry.sub("", text)
            text = "".join([text[:first], *new, text[first:]])
            self.put(self.exec / path, text)

    def lay_out(self) -> None:
        """Point the workspace at the checkout as it is now."""
        for entry in self.repo.iterdir():
            if entry.name != ".git" and not entry.name.startswith("bazel-"):
                self.link(self.exec / entry.name, entry)
        # The installation reads the core library from the checkout.
        core = self.repo / "core"
        install = self.exec / INSTALL
        files = sorted(str(f.relative_to(core)) for f in core.rglob("*.carbon"))
        for manifest in ("prelude_manifest.txt", "core_library_manifest.txt"):
            prelude = manifest.startswith("prelude")
            old = (install / "core" / manifest).read_text("utf-8").split()
            new = [f for f in files if f.startswith("prelude") == prelude]
            if set(old) != set(new):
                self.put(install / "core" / manifest, "\n".join(new) + "\n")
            for file in new:
                self.link(install / "core" / file, core / file)
        # The build compiles the prelude's file names into the toolchain.
        prelude_files = [f"core/{f}" for f in files if f.startswith("prelude")]
        self.relist(RUNTIMES, "core/prelude[./].*", prelude_files)
        support = "include/carbon/expected.h"
        self.link(install / support, self.repo / "toolchain/install" / support)
        # The list of test files is compiled into the test binary.
        tests = [
            str(f.relative_to(self.repo))
            for data in self.repo.glob("toolchain/*/testdata")
            if data.parent.name != "testing"
            for f in data.rglob("*.c*")
            if f.suffix == ".carbon"
            or (f.suffix == ".cpp" and data.parent.name == "driver")
        ]
        self.relist(TEST_LIST, "toolchain/.*", sorted(tests))
        # The test binary finds its data like in Bazel's runfiles tree.
        main = self.root / "run/_main"
        for entry in (self.repo / "toolchain").iterdir():
            if entry.name != "install":
                self.link(main / "toolchain" / entry.name, entry)
        self.link(main / "toolchain/install", install)
        self.link(self.root / "run/carbon", main)
        carbon = self.root / "toolchain/bin/carbon"
        self.link(carbon, Path("../lib/carbon/carbon-busybox"))

    def steps(self) -> dict[str, Step]:
        """Return the steps for the checkout's files, by output."""
        steps = {
            s["out"]: dict(s)
            for s in self.graph["steps"]
            if not s["source"] or (self.exec / s["source"]).exists()
        }
        gone = {s["out"] for s in self.graph["steps"]} - set(steps)
        ls = ["git", "ls-files", "-co", "--exclude-standard", "*.cpp"]
        listed = subprocess.check_output(ls, cwd=self.repo, text=True).split()
        new = [
            f
            for f in sorted(set(listed) - set(self.graph["sources"]))
            if f.startswith(("toolchain/", "common/", "testing/"))
            and "/testdata/" not in f
            and not re.search(r"_(test|fuzzer|benchmark)\.cpp$", f)
            and (self.exec / f).exists()
        ]
        # By output, the objects of the files in the same directory.
        added: dict[str, set[str]] = {}
        for file in new:
            near = [
                s
                for s in steps.values()
                if os.path.dirname(s["source"]) == os.path.dirname(file)
            ]
            if not near:
                message = f"WARNING: no neighbour, not compiled: {file}"
                print(message, file=sys.stderr)
                continue
            # The one with the most include directories, so it finds them all.
            like = max(near, key=lambda s: len(s["args"]))
            old = like["out"].removesuffix(".pic.o")
            stem = f"{os.path.dirname(old)}/{Path(file).stem}"
            args = [
                a.replace(old, stem).replace(like["source"], file)
                for a in like["args"]
            ]
            out = f"{stem}.pic.o"
            steps[out] = {"out": out, "source": file, "args": args}
            added[out] = {s["out"] for s in near}
        for step in steps.values():
            if not step["source"]:
                # `carbon` cannot link what is in `testing/`: a new file goes
                # where its directory already is.
                old = set(step["objects"])
                here = [o for o, near in added.items() if near & old]
                for part in ("args", "objects"):
                    kept = [a for a in step[part] if a not in gone]
                    step[part] = [*kept, *here]
        return steps

    def run(self, step: Step) -> str:
        """Run a step; return what it printed if it failed."""
        out = self.exec / step["out"]
        out.parent.mkdir(parents=True, exist_ok=True)
        # The output may be the kit's own file.
        out.unlink(missing_ok=True)
        llvm = str(self.kit / "llvm")
        args = [a.replace(self.graph["llvm"], llvm) for a in step["args"]]
        done = subprocess.run(
            args,
            cwd=self.exec,
            env=ENV,
            capture_output=True,
            text=True,
            # A step that outlives this process still writes its output, so the
            # next build has to wait for it.
            pass_fds=() if self.lock is None else (self.lock,),
        )
        return "" if done.returncode == 0 else done.stderr or "failed"

    def compile(self, step: Step, signature: str) -> str:
        """Run a compile step; return what is wrong if it failed."""

        # The compiler reads the files later than the signature did, by the time
        # that the queue takes. An edit that is undone before the compiler is
        # done stays unseen.
        def same() -> bool:
            return Signatures(self.exec).of(step) == signature

        if same():
            error = self.run(step)
            if error or same():
                return error
        return f"{step['source']} changed during the build: try again"

    def reuse(self, steps: list[Step], wanted: dict[str, str]) -> None:
        """Take the objects that another build of this cache has already.

        A newer kit gives a checkout a new workspace, and checkouts can differ
        in a few files only. A signature doesn't cover the headers of LLVM, so
        the kits have to come from the same patches and settings.
        """
        reused = 0
        for state in sorted(CACHE.glob("work/*/built.json")):
            other = state.parent / "exec"
            try:
                # Into the kit of the other build.
                graph = (other / "external").resolve().parents[1] / "graph.json"
                inputs = json.loads(graph.read_text("utf-8"))["inputs"]
            except FileNotFoundError:
                continue
            if state == self.state or inputs != self.graph["inputs"]:
                continue
            built = json.loads(state.read_text("utf-8"))
            for step in steps:
                name = step["out"]
                if name in self.built or built.get(name) != wanted[name]:
                    continue
                out = self.exec / name
                out.parent.mkdir(parents=True, exist_ok=True)
                out.unlink(missing_ok=True)
                # Nothing writes into an object: `run` makes a new file.
                out.hardlink_to(other / name)
                self.built[name] = wanted[name]
                reused += 1
        if reused:
            print(f"Objects from other builds: {reused}", file=sys.stderr)

    def build(self, goal: str) -> None:
        """Bring a binary up to date with the checkout."""
        steps = self.steps()
        objects = [steps[o] for o in steps[goal]["objects"] if o in steps]
        signatures = Signatures(self.exec)
        wanted = {s["out"]: signatures.of(s) for s in objects}
        stale = [
            s for s in objects if self.built.get(s["out"]) != wanted[s["out"]]
        ]
        failed = 0
        # From here to its record, an output is not what it was.
        for step in stale:
            self.built.pop(step["out"], None)
        self.save()
        self.reuse(stale, wanted)
        self.save()
        stale = [s for s in stale if s["out"] not in self.built]
        with concurrent.futures.ThreadPoolExecutor(os.cpu_count()) as pool:
            jobs = {
                pool.submit(self.compile, s, wanted[s["out"]]): s for s in stale
            }
            done = concurrent.futures.as_completed(jobs)
            try:
                for n, job in enumerate(done, 1):
                    step = jobs[job]
                    print(
                        f"[{n}/{len(stale)}] {step['source']}", file=sys.stderr
                    )
                    if job.result():
                        failed += 1
                        print(job.result(), file=sys.stderr)
                    else:
                        self.built[step["out"]] = wanted[step["out"]]
                        self.save()
            except BaseException:
                pool.shutdown(cancel_futures=True)
                raise
        link = steps[goal]
        parts = [*link["args"], *(wanted[s["out"]] for s in objects)]
        signature = hashlib.sha1("\0".join(parts).encode()).hexdigest()
        if not failed and self.built.get(goal) != signature:
            print(f"Linking {goal}", file=sys.stderr)
            self.built.pop(goal, None)
            self.save()
            error = self.run(link)
            if error:
                failed += 1
                print(error, file=sys.stderr)
            else:
                self.built[goal] = signature
        self.save()
        if failed:
            sys.exit(f"{failed} step(s) failed")
        if goal == BUSYBOX:
            self.stamp(signature)

    def stamp(self, signature: str) -> None:
        """Give the installation the digest of its compiler and its library.

        The driver keeps the prelude and the runtimes that it compiles in a
        cache, by this digest.
        """
        parts = [self.kit.name, signature]
        for file in sorted((self.repo / "core").rglob("*.carbon")):
            parts += [str(file.relative_to(self.repo)), file.read_text("utf-8")]
        digest = hashlib.sha256("\0".join(parts).encode()).hexdigest()
        self.put(self.exec / INSTALL / "install_digest.txt", digest)

    def test_command(self, files: list[str], flag: str) -> list[str]:
        """Return the command that runs the golden tests, all or the given."""
        repo = self.repo.resolve()
        names = [str(Path(f).resolve().relative_to(repo)) for f in files]
        listed = (self.exec / TEST_LIST).read_text("utf-8")
        for name in names:
            # The test binary would run nothing and report success.
            if f'"{name}",' not in listed:
                sys.exit(f"Not a golden test: {name}")
        chosen = ["--file_tests=" + ",".join(names)] if names else []
        return [str(self.exec / FILE_TEST), flag, *chosen]


def goldens(repo: Path, files: list[str]) -> dict[Path, bytes]:
    """Return the content of the given golden tests, or of all."""
    every = repo.glob("toolchain/*/testdata/**/*")
    found = map(Path, files) if files else every
    return {f: f.read_bytes() for f in found if f.is_file()}


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--repo", type=Path, default=Path(__file__).parents[2])
    parser.add_argument("--pr", type=int, help="use the kit of this PR's head")
    parser.add_argument(
        "command", choices=["build", "test", "update", "carbon", "conformance"]
    )
    parser.add_argument("args", nargs=argparse.REMAINDER)
    options = parser.parse_args()
    repo = options.repo.resolve()
    CACHE.mkdir(parents=True, exist_ok=True)
    with (CACHE / "lock").open("w") as lock:
        # One build at a time: it uses every core.
        fcntl.flock(lock, fcntl.LOCK_EX)
        prune()
        workspace = Workspace(repo, fetch(repo, options.pr), lock.fileno())
        if options.command in ("build", "test", "update"):
            workspace.build(FILE_TEST)
        if options.command not in ("test", "update"):
            workspace.build(BUSYBOX)
    carbon = str(workspace.root / "toolchain/bin/carbon")
    if options.command == "build":
        print(carbon)
        return 0
    if options.command in ("test", "update"):
        flags = {"test": "--gtest_brief=1", "update": "--autoupdate"}
        run = workspace.root / "run"
        temporary = workspace.root / "tmp"
        temporary.mkdir(exist_ok=True)
        folders = {"RUNFILES_DIR": str(run), "TEST_TMPDIR": str(temporary)}
        run_tests = functools.partial(
            subprocess.run,
            workspace.test_command(options.args, flags[options.command]),
            cwd=run / "_main",
            env=os.environ | folders,
            stdin=subprocess.DEVNULL,
        )
        if options.command == "test":
            return run_tests().returncode
        # The output holds line numbers of the file that it is written into,
        # so a pass that adds or removes lines leaves wrong ones behind. The
        # test binary reports success all the same.
        for _ in range(UPDATE_PASSES):
            old = goldens(repo, options.args)
            code = run_tests().returncode
            if code or goldens(repo, options.args) == old:
                return code
        sys.exit(
            f"Pass {UPDATE_PASSES} of the update still changed golden files: "
            "look for output that differs from run to run"
        )
    command = [carbon, *options.args]
    if options.command == "conformance":
        runner = str(repo / "fork/conformance/runner.py")
        # The runner's own default is the tracked scoreboard.
        out = f"--out={workspace.root / 'conformance'}"
        command = [sys.executable, "-B", runner, "--toolchain", carbon]
        command += [out, *options.args]
    return subprocess.run(command).returncode


if __name__ == "__main__":
    sys.exit(main())
