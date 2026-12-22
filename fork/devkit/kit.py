#!/usr/bin/env python3
"""Builds and tests the toolchain in a session, from the build Fork CI made."""

__copyright__ = """
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
"""

# `Fork CI` runs `kit.py pack` after it built the toolchain and keeps the
# result, the kit, as an artifact: the object files, the third-party and
# generated headers, the C++ compiler, and the commands that compiled and
# linked this repository's own C++ files, as `bazel aquery` reports them. In a
# session the other commands fetch a kit and run again only the commands whose
# input differs from what CI compiled. README.md has the usage.
#
# A command is identified by its signature: a hash of its arguments and of
# every repository file it reads. The kit holds the signature of each compile
# that CI ran, so a kit of any commit serves any checkout with the same
# dependencies (MODULE.bazel): the files that differ are compiled again.
#
# The commands run in a directory laid out like Bazel's execution root, whose
# source directories are links to the checkout.
#
# Not covered: a new dependency or a new flag in a BUILD file (Bazel in `Fork
# CI` decides those; a new `.cpp` file is compiled like its neighbours and
# linked in), generated headers, and the C++ unit tests.

import argparse
import concurrent.futures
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

SLUG = "jmann345/carbon-lang"
CACHE = Path(os.environ.get("CARBON_DEVKIT", Path.home() / ".cache/devkit"))
BIN = "bazel-out/k8-fastbuild/bin"
INSTALL = f"{BIN}/toolchain/install"
BUSYBOX = f"{INSTALL}/carbon-busybox"
FILE_TEST = f"{BIN}/toolchain/testing/file_test"
TEST_LIST = f"{BIN}/toolchain/testing/file_test_autogen_manifest.cpp"
TARGETS = "//toolchain/testing:file_test + //toolchain/install:carbon-busybox"
INSTALL_DATA = "//toolchain/install:install_data"
# The parts of the C++ toolchain's installation that compiling needs.
LLVM_PARTS = (
    "bin/clang",
    "bin/clang++",
    "bin/clang-21",
    "bin/ld.lld",
    "bin/lld",
    "bin/llvm-symbolizer",
    "include/c++",
    "include/x86_64-unknown-linux-gnu",
    "lib/clang",
    "lib/x86_64-unknown-linux-gnu",
)
ENV = {"PATH": "/bin:/usr/bin", "PWD": "/proc/self/cwd", "LANG": "C.UTF-8"}
INCLUDE_RE = re.compile(rb'^\s*#\s*include\s+"([^"]+)"', re.M)
Step = dict[str, Any]


class Signatures:
    """The signatures of compile steps, for the files under one root."""

    def __init__(self, root: Path) -> None:
        self.root = root
        self.files: dict[str, tuple[str, list[str]]] = {}

    def read(self, path: str) -> tuple[str, list[str]]:
        """Return the hash of a file and the repository files it includes."""
        if path not in self.files:
            data = (self.root / path).read_bytes()
            near = os.path.dirname(path)
            found = []
            for name in INCLUDE_RE.findall(data):
                for option in (f"{near}/{name.decode()}", name.decode()):
                    if (self.root / option).is_file():
                        found.append(os.path.normpath(option))
                        break
            self.files[path] = (hashlib.sha1(data).hexdigest(), found)
        return self.files[path]

    def of(self, step: Step) -> str:
        """Return the signature of a compile step."""
        seen: set[str] = set()
        todo = [step["source"]]
        while todo:
            path = todo.pop()
            if path not in seen:
                seen.add(path)
                todo += self.read(path)[1]
        parts = step["args"] + [f"{f} {self.read(f)[0]}" for f in sorted(seen)]
        return hashlib.sha1("\0".join(parts).encode()).hexdigest()


def bazel(*args: str) -> str:
    done = subprocess.run(
        ["./scripts/run_bazel.py", *args], stdout=subprocess.PIPE, check=True
    )
    return done.stdout.decode()


def read_steps() -> tuple[list[Step], set[str]]:
    """Return the build's own steps and the files they read, from Bazel."""
    query = f'mnemonic("CppCompile|CppLink.*", deps({TARGETS}))'
    graph = json.loads(bazel("aquery", "--output=jsonproto", query))
    fragments = {f["id"]: f for f in graph["pathFragments"]}
    sets = {s["id"]: s for s in graph["depSetOfFiles"]}

    def path(fragment: int) -> str:
        parts = []
        while fragment:
            parts.append(fragments[fragment]["label"])
            fragment = fragments[fragment].get("parentId", 0)
        return "/".join(reversed(parts))

    files = {a["id"]: path(a["pathFragmentId"]) for a in graph["artifacts"]}
    steps: list[Step] = []
    read: set[str] = set()
    for action in graph["actions"]:
        out = files[action["primaryOutputId"]]
        if "/external/" in out or (
            action["mnemonic"] == "CppLink" and out not in (BUSYBOX, FILE_TEST)
        ):
            continue
        inputs: set[str] = set()
        todo, seen = list(action["inputDepSetIds"]), set()
        while todo:
            one = todo.pop()
            if one not in seen:
                seen.add(one)
                todo += sets[one].get("transitiveDepSetIds", [])
                direct = sets[one].get("directArtifactIds", [])
                inputs |= {files[a] for a in direct}
        read |= inputs
        source = [f for f in inputs if f.endswith((".cpp", ".cc", ".c"))]
        steps.append(
            {
                "out": out,
                "args": action["arguments"],
                "source": source[0] if source else "",
                "objects": sorted(f for f in inputs if f.endswith(".o")),
            }
        )
    return steps, read


def pack(target: Path) -> None:
    """Build the toolchain with Bazel and write the kit."""
    # CI's settings leave a file that came from the remote cache there.
    fetch_outputs = "--remote_download_outputs=toplevel"
    bazel("build", fetch_outputs, *TARGETS.split(" + "), INSTALL_DATA)
    root = Path(bazel("info", "execution_root").strip())
    steps, read = read_steps()
    # A generated source that is not on disk was not compiled here: its
    # object came from the cache, and the kit only holds the object.
    steps = [
        s for s in steps if not s["source"] or (root / s["source"]).exists()
    ]
    signatures = Signatures(root)
    for step in steps:
        if step["source"]:
            step["signature"] = signatures.of(step)
    clang = Path(steps[0]["args"][0])
    llvm = clang.parents[1]
    installed = bazel("cquery", "--output=files", INSTALL_DATA).split()
    kept = {f for f in read if f.startswith(("bazel-out/", "external/"))}
    kept |= set(installed)
    kept -= {BUSYBOX}
    absent = {f for f in kept if not (root / f).exists()}
    kept -= absent
    stage = target.parent / "devkit-stage"

    def strip(name: str) -> None:
        file = stage / name
        file.parent.mkdir(parents=True, exist_ok=True)
        command = [llvm / "bin/llvm-objcopy", "--strip-debug", root / name]
        subprocess.run([*command, file], check=True)

    with concurrent.futures.ThreadPoolExecutor() as pool:
        list(pool.map(strip, (f for f in kept if f.endswith(".o"))))
    ls = ["git", "ls-files", "*.cpp"]
    graph = {
        "llvm": str(llvm),
        "dependencies": signatures.read("MODULE.bazel")[0],
        "sources": subprocess.check_output(ls, text=True).split(),
        "steps": steps,
    }
    (stage / "graph.json").write_text(json.dumps(graph), "utf-8")
    busybox = (root / BUSYBOX).resolve()
    with tarfile.open(target, "w:gz", compresslevel=5) as tar:
        tar.add(stage / "graph.json", "graph.json")
        for part in LLVM_PARTS:
            tar.add(llvm / part, f"llvm/{part}")
        for name in sorted(kept):
            file = (root / name).resolve()
            if file == busybox:
                # The tools of the installation are links to the busybox.
                link = tarfile.TarInfo(f"root/{name}")
                link.type = tarfile.SYMTYPE
                link.linkname = os.path.relpath(BUSYBOX, os.path.dirname(name))
                tar.addfile(link)
            else:
                stripped = stage / name
                tar.add(stripped if stripped.exists() else file, f"root/{name}")
    print(f"kit: {len(steps)} steps, {len(kept)} files, {target}")
    print(f"not on disk: {len(absent)} {sorted(absent)[:20]}")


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
    if not kits:
        sys.exit("No kit: run `Fork CI` on a branch with mode=autoupdate.")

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
        print(
            f"Fetching the kit of {kit['workflow_run']['head_sha'][:9]} "
            f"({kit['size_in_bytes'] >> 20} MB)",
            file=sys.stderr,
        )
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
        part.rename(place)
    return place


class Workspace:
    """A checkout laid over a kit, with what was built from both."""

    def __init__(self, repo: Path, kit: Path) -> None:
        name = hashlib.sha1(f"{repo} {kit.name}".encode()).hexdigest()[:12]
        self.repo = repo
        self.kit = kit
        self.root = CACHE / "work" / name
        self.graph = json.loads((kit / "graph.json").read_text("utf-8"))
        self.state = self.root / "built.json"
        self.exec = self.root / "exec"
        if not self.state.exists():
            shutil.rmtree(self.root, ignore_errors=True)
            self.exec.mkdir(parents=True)
            shutil.copytree(
                kit / "root/bazel-out",
                self.exec / "bazel-out",
                copy_function=os.link,
                symlinks=True,
                ignore=lambda at, _: ["external"] if at.endswith(BIN) else [],
            )
            for name in ("external", f"{BIN}/external"):
                (self.exec / name).symlink_to(kit / "root" / name)
            steps = [s for s in self.graph["steps"] if s["source"]]
            built = {s["out"]: s["signature"] for s in steps}
            self.state.write_text(json.dumps(built), "utf-8")
        self.built = json.loads(self.state.read_text("utf-8"))
        self.lay_out()
        module = Signatures(self.exec).read("MODULE.bazel")[0]
        if module != self.graph["dependencies"]:
            print("WARNING: MODULE.bazel differs from the kit's.")

    def put(self, path: Path, text: str) -> None:
        """Write a file of the workspace, never the kit's through a link."""
        if not path.exists() or path.read_text("utf-8") != text:
            path.unlink(missing_ok=True)
            path.write_text(text, "utf-8")

    def link(self, path: Path, target: Path) -> None:
        path.parent.mkdir(parents=True, exist_ok=True)
        if not path.is_symlink() or path.readlink() != target:
            path.unlink(missing_ok=True)
            path.symlink_to(target)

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
        support = "include/carbon/expected.h"
        self.link(install / support, self.repo / "toolchain/install" / support)
        # The list of test files is compiled into the test binary.
        text = (self.exec / TEST_LIST).read_text("utf-8")
        old = set(re.findall(r'^    "(.*)",$', text, re.M))
        now = {
            str(f.relative_to(self.repo))
            for data in self.repo.glob("toolchain/*/testdata")
            if data.parent.name != "testing"
            for f in data.rglob("*.c*")
            if f.suffix == ".carbon"
            or (f.suffix == ".cpp" and data.parent.name == "driver")
        }
        if old != now:
            head = text.split("\n", 2)[:2]
            lines = [f'    "{f}",' for f in sorted(now)]
            text = "\n".join([*head, *lines, "    nullptr,", "};", ""])
            self.put(self.exec / TEST_LIST, text)
        # The test binary finds its data like in Bazel's runfiles tree.
        main = self.root / "run/_main"
        for entry in (self.repo / "toolchain").iterdir():
            if entry.name != "install":
                self.link(main / "toolchain" / entry.name, entry)
        self.link(main / "toolchain/install", install)
        self.link(self.root / "run/carbon", main)
        self.link(self.root / "toolchain/lib/carbon", install)
        self.link(
            self.root / "toolchain/bin/carbon", install / "carbon-busybox"
        )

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
            if f.startswith(("toolchain/", "common/"))
            and "/testdata/" not in f
            and not re.search(r"_(test|fuzzer|benchmark)\.cpp$", f)
        ]
        added = []
        for file in new:
            near = [
                s
                for s in steps.values()
                if os.path.dirname(s["source"]) == os.path.dirname(file)
            ]
            if not near or not (self.exec / file).exists():
                continue
            like = near[0]
            old = like["out"].removesuffix(".pic.o")
            stem = f"{os.path.dirname(old)}/{Path(file).stem}"
            args = [
                a.replace(old, stem).replace(like["source"], file)
                for a in like["args"]
            ]
            out = f"{stem}.pic.o"
            steps[out] = {"out": out, "source": file, "args": args}
            added.append(out)
        for step in steps.values():
            if not step["source"]:
                args = [a for a in step["args"] if a not in gone]
                step["args"] = [*args, *added]
                step["objects"] = [
                    o for o in [*step["objects"], *added] if o not in gone
                ]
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
            args, cwd=self.exec, env=ENV, capture_output=True, text=True
        )
        return "" if done.returncode == 0 else done.stderr or "failed"

    def build(self, goal: str) -> Path:
        """Bring a binary up to date with the checkout."""
        steps = self.steps()
        objects = [steps[o] for o in steps[goal]["objects"] if o in steps]
        signatures = Signatures(self.exec)
        wanted = {s["out"]: signatures.of(s) for s in objects}
        stale = [
            s for s in objects if self.built.get(s["out"]) != wanted[s["out"]]
        ]
        failed = 0
        with concurrent.futures.ThreadPoolExecutor(os.cpu_count()) as pool:
            jobs = {pool.submit(self.run, s): s for s in stale}
            for n, job in enumerate(concurrent.futures.as_completed(jobs), 1):
                step = jobs[job]
                print(f"[{n}/{len(stale)}] {step['source']}", file=sys.stderr)
                if job.result():
                    failed += 1
                    print(job.result(), file=sys.stderr)
                    self.built.pop(step["out"], None)
                else:
                    self.built[step["out"]] = wanted[step["out"]]
        link = steps[goal]
        parts = [*link["args"], *(wanted[s["out"]] for s in objects)]
        signature = hashlib.sha1("\0".join(parts).encode()).hexdigest()
        if not failed and self.built.get(goal) != signature:
            print(f"Linking {goal}", file=sys.stderr)
            error = self.run(link)
            if error:
                failed += 1
                print(error, file=sys.stderr)
            self.built[goal] = "" if error else signature
        self.state.write_text(json.dumps(self.built), "utf-8")
        if failed:
            sys.exit(f"{failed} step(s) failed")
        return self.exec / goal

    def file_test(self, files: list[str], flags: list[str]) -> int:
        """Run the golden tests, all or the named ones."""
        binary = self.build(FILE_TEST)
        names = [
            str(Path(f).resolve().relative_to(self.repo.resolve()))
            for f in files
        ]
        if names:
            flags = [*flags, "--file_tests=" + ",".join(names)]
        temporary = self.root / "tmp"
        temporary.mkdir(exist_ok=True)
        env = {
            **os.environ,
            "RUNFILES_DIR": str(self.root / "run"),
            "TEST_TMPDIR": str(temporary),
        }
        return subprocess.run(
            [binary, *flags],
            cwd=self.root / "run/_main",
            env=env,
            stdin=subprocess.DEVNULL,
        ).returncode

    def carbon(self) -> Path:
        self.build(BUSYBOX)
        return self.root / "toolchain/bin/carbon"


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--repo", type=Path, default=Path(__file__).parents[2])
    parser.add_argument("--pr", type=int, help="use the kit of this PR's head")
    parser.add_argument(
        "command",
        choices=["pack", "build", "test", "update", "carbon", "conformance"],
    )
    parser.add_argument("args", nargs=argparse.REMAINDER)
    options = parser.parse_args()
    repo = options.repo.resolve()
    if options.command == "pack":
        os.chdir(repo)
        pack(Path(options.args[0]).resolve())
        return 0
    workspace = Workspace(repo, fetch(repo, options.pr))
    if options.command == "test":
        return workspace.file_test(options.args, ["--gtest_brief=1"])
    if options.command == "update":
        return workspace.file_test(options.args, ["--autoupdate"])
    if options.command == "build":
        workspace.build(FILE_TEST)
        print(workspace.carbon())
        return 0
    command = [str(workspace.carbon()), *options.args]
    if options.command == "conformance":
        runner = str(repo / "fork/conformance/runner.py")
        command = [sys.executable, "-B", runner, "--toolchain", *command]
    return subprocess.run(command).returncode


if __name__ == "__main__":
    sys.exit(main())
