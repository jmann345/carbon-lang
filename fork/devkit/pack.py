#!/usr/bin/env python3
"""Packs the toolchain that Fork CI built, for use in a session."""

__copyright__ = """
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
"""

# `Fork CI` runs this after it built the toolchain and keeps the result, the
# kit, as the artifact `devkit`. A session that has a kit can run the compiler
# and the golden tests, and can build the C++ files it edits, without Bazel.
#
# The kit holds:
#
#   - graph.json: the commands that compiled this repository's own C++ files
#     and linked the two binaries below, as `bazel aquery` reports them; a hash
#     of every file in BUILD_INPUTS; and the names of the repository's C++ and
#     core library files;
#   - root/: the files those commands read, laid out like Bazel's execution
#     root, without the files of the repository itself: the object files
#     (without debug information), third-party and generated headers, and the
#     toolchain's installation;
#   - llvm/: the C++ compiler that CI used, where it is needed.
#
# Each compile has a signature: a hash of its arguments and of every file it
# reads that is in the repository or that the build generated from it. A session
# computes the signature for its own checkout and compiles again only where the
# two differ, so a kit serves other commits too. It cannot do so for a change of
# the build itself, which only Bazel can evaluate: `build_inputs` finds the
# build's rules, settings, patches and templates, and a session compares them
# with the kit's. It compares the names of the source files too, because no
# signature covers a file that was added.
#
# Usage, in the root of a checkout, with the settings of the Bazel build whose
# results are to be used:
#   pack.py FILE.tar.gz

import concurrent.futures
import hashlib
import json
import os
import re
import subprocess
import sys
import tarfile
from pathlib import Path
from typing import Any

BIN = "bazel-out/k8-fastbuild/bin"
BUSYBOX = f"{BIN}/toolchain/install/carbon-busybox"
FILE_TEST = f"{BIN}/toolchain/testing/file_test"
TARGETS = (
    "//toolchain/testing:file_test",
    "//toolchain/install:carbon-busybox",
)
# What the installation holds, and what only the test binary reads.
DATA = (
    "//toolchain/install:install_data",
    "//toolchain/install:clang_headers_manifest.txt",
)
# The parts of the C++ compiler's installation that a session needs.
LLVM_PARTS = (
    "bin/clang",
    "bin/clang++",
    "bin/ld.lld",
    "bin/lld",
    "bin/llvm-symbolizer",
    "include/c++",
    "include/x86_64-unknown-linux-gnu",
    "lib/clang",
    "lib/x86_64-unknown-linux-gnu",
)
INCLUDE_RE = re.compile(rb'^\s*#\s*include\s+"([^"]+)"', re.M)
SOURCE_SUFFIXES = (".cpp", ".cc", ".c")
# The files that decide which commands the build runs, as `git` pathspecs.
BUILD_INPUTS = (
    "MODULE.bazel",
    "MODULE.bazel.lock",
    ".bazelrc",
    ".bazelversion",
    "bazel/**",
    ":(glob)**/BUILD",
    ":(glob)**/BUILD.bazel",
    ":(glob)**/*.bzl",
    # Templates, from which the build generates C++.
    ":(glob)**/*.tpl.*",
    ":(glob)**/*.tmpl.*",
)
# The files whose names the kit lists, as `git` pathspecs. The build compiles
# the names in `core/` into the toolchain.
SOURCES = ("*.cpp", "core/*.carbon")
Step = dict[str, Any]


class Signatures:
    """The signatures of compile steps, for the files under one root."""

    def __init__(self, root: Path) -> None:
        self.root = root
        self.files: dict[str, tuple[str, list[str]]] = {}

    def read(self, path: str) -> tuple[str, list[str]]:
        """Return the hash of a file and the files of ours it includes."""
        if path not in self.files:
            data = (self.root / path).read_bytes()
            # Next to the file, in the repository, or generated.
            places = (os.path.dirname(path), ".", BIN)
            found = []
            for name in INCLUDE_RE.findall(data):
                for place in places:
                    option = os.path.join(place, name.decode())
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


def build_inputs(repo: Path) -> dict[str, str]:
    """Return the hashes of the files that decide what the build does."""
    command = ["git", "ls-files", "-co", "--exclude-standard", *BUILD_INPUTS]
    listed = subprocess.check_output(command, cwd=repo, text=True).split("\n")
    return {
        f: hashlib.sha1((repo / f).read_bytes()).hexdigest()
        for f in sorted(set(listed))
        if (repo / f).is_file() and f
    }


def bazel(*args: str) -> str:
    done = subprocess.run(
        ["./scripts/run_bazel.py", *args], stdout=subprocess.PIPE, check=True
    )
    return done.stdout.decode()


def read_steps() -> tuple[list[Step], set[str]]:
    """Return the build's own steps and the files they read, from Bazel."""
    query = f'mnemonic("CppCompile|CppLink.*", deps({" + ".join(TARGETS)}))'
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
        source = ""
        if action["mnemonic"] == "CppCompile":
            args = action["arguments"]
            (source,) = (a for a in args if a.endswith(SOURCE_SUFFIXES))
        steps.append(
            {
                "out": out,
                "args": action["arguments"],
                "source": source,
                "objects": sorted(f for f in inputs if f.endswith(".o")),
            }
        )
    return steps, read


def pack(target: Path) -> None:
    """Build the toolchain with Bazel and write the kit."""
    # CI's settings leave a file that came from the remote cache there.
    fetch_outputs = "--remote_download_outputs=toplevel"
    bazel("build", fetch_outputs, *TARGETS, *DATA)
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
    data = bazel("cquery", "--output=files", " + ".join(DATA)).split()
    kept = {f for f in read if f.startswith(("bazel-out/", "external/"))}
    kept |= set(data)
    kept -= {BUSYBOX}
    absent = {f for f in kept if not (root / f).exists()}
    kept -= absent
    needed = {o for s in steps if not s["source"] for o in s["objects"]}
    if needed & absent:
        sys.exit(f"The build left objects behind: {sorted(needed & absent)}")
    stage = target.parent / "devkit-stage"

    def strip(name: str) -> None:
        file = stage / name
        file.parent.mkdir(parents=True, exist_ok=True)
        command = [llvm / "bin/llvm-objcopy", "--strip-debug", root / name]
        subprocess.run([*command, file], check=True)

    with concurrent.futures.ThreadPoolExecutor() as pool:
        list(pool.map(strip, (f for f in kept if f.endswith(".o"))))
    ls = ["git", "ls-files", *SOURCES]
    graph = {
        "llvm": str(llvm),
        "inputs": build_inputs(Path.cwd()),
        # Read by a step, and only in the remote cache.
        "absent": sorted(absent),
        "sources": subprocess.check_output(ls, text=True).split(),
        "steps": steps,
    }
    (stage / "graph.json").write_text(json.dumps(graph), "utf-8")
    busybox = (root / BUSYBOX).resolve()
    # A kit that could not be finished must not look like one.
    unfinished = stage / "kit"
    with tarfile.open(unfinished, "w:gz", compresslevel=5) as tar:
        tar.add(stage / "graph.json", "graph.json")
        # `clang` is a link to a file that has the version in its name.
        program = f"bin/{(llvm / 'bin/clang').resolve().name}"
        for part in dict.fromkeys((*LLVM_PARTS, program)):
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
    unfinished.rename(target)
    print(f"kit: {len(steps)} steps, {len(kept)} files, {target}")
    print(f"not on disk: {len(absent)} {sorted(absent)[:20]}")


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    pack(Path(sys.argv[1]).resolve())
