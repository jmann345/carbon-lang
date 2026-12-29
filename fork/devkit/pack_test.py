#!/usr/bin/env python3
"""Tests for pack.py."""

__copyright__ = """
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
"""

# Each test makes a small repository whose `scripts/run_bazel.py` answers with
# fixed text, so that the files of the build are the test's own. The repository
# is its own execution root.
#
# Usage: python3 -B fork/devkit/pack_test.py

import json
import shutil
import subprocess
import sys
import tarfile
import tempfile
import unittest
from pathlib import Path
from typing import Any

sys.path.insert(0, str(Path(__file__).resolve().parent))

import pack  # noqa: E402

LLVM = "external/llvm"
OBJECTS = f"{pack.BIN}/toolchain/base/_objs"
GENERATED = f"{pack.BIN}/toolchain/base/generated.h"
INSTALL_DATA = f"{pack.BIN}/toolchain/install/data.txt"
# A tool of the installation: a link to the busybox.
TOOL = f"{pack.BIN}/toolchain/install/llvm/bin/clang"
# A header of another repository.
FOREIGN = "external/llvm/include/foreign.h"
# Notes its arguments, and answers from the files next to it.
FAKE_BAZEL = """#!/usr/bin/env python3
import sys
from pathlib import Path
here = Path(__file__).parent
with (here / "calls").open("a") as calls:
    print(*sys.argv[1:], file=calls)
command = next(a for a in sys.argv[1:] if not a.startswith("--"))
answer = here / f"{command}.txt"
print(answer.read_text() if answer.exists() else "")
"""


def aquery(actions: list[dict[str, Any]]) -> str:
    """Return actions as `bazel aquery --output=jsonproto` prints them."""
    fragments: dict[tuple[str, ...], int] = {}
    artifacts: dict[str, int] = {}

    def fragment(parts: tuple[str, ...]) -> int:
        if parts and parts not in fragments:
            fragment(parts[:-1])
            fragments[parts] = len(fragments) + 1
        return fragments.get(parts, 0)

    def artifact(path: str) -> int:
        fragment(tuple(path.split("/")))
        return artifacts.setdefault(path, len(artifacts) + 1)

    sets = []
    out = []
    for action in actions:
        # One set within another, as Bazel nests them.
        inner = {"directArtifactIds": [artifact(f) for f in action["inputs"]]}
        sets.append({"id": len(sets) + 1, **inner})
        sets.append({"id": len(sets) + 1, "transitiveDepSetIds": [len(sets)]})
        out.append(
            {
                "mnemonic": action["mnemonic"],
                "arguments": action["args"],
                "primaryOutputId": artifact(action["out"]),
                "inputDepSetIds": [len(sets)],
            }
        )
    return json.dumps(
        {
            "actions": out,
            "depSetOfFiles": sets,
            "artifacts": [
                {"id": n, "pathFragmentId": fragments[tuple(p.split("/"))]}
                for p, n in artifacts.items()
            ],
            "pathFragments": [
                {
                    "id": n,
                    "label": p[-1],
                    **({"parentId": fragments[p[:-1]]} if p[:-1] else {}),
                }
                for p, n in fragments.items()
            ],
        }
    )


def compile_action(name: str, *inputs: str) -> dict[str, Any]:
    source = f"toolchain/base/{name}.cpp"
    out = f"{OBJECTS}/{name}.pic.o"
    args = [f"{LLVM}/bin/clang", "-c", source, "-o", out]
    return {
        "mnemonic": "CppCompile",
        "args": args,
        "inputs": [source, *inputs],
        "out": out,
    }


class PackTest(unittest.TestCase):
    def setUp(self) -> None:
        place = tempfile.TemporaryDirectory()
        self.addCleanup(place.cleanup)
        self.root = Path(place.name) / "repo"
        self.target = Path(place.name) / "out/devkit.tar.gz"
        self.target.parent.mkdir()
        self.write("scripts/run_bazel.py", FAKE_BAZEL).chmod(0o755)
        self.write("scripts/info.txt", str(self.root))
        data = [INSTALL_DATA, TOOL, pack.BUSYBOX]
        self.write("scripts/cquery.txt", "\n".join(data))
        self.write(INSTALL_DATA, "data")
        self.write(pack.BUSYBOX, "busybox")
        self.write(TOOL, "").unlink()
        (self.root / TOOL).symlink_to(self.root / pack.BUSYBOX)
        for part in pack.LLVM_PARTS:
            self.write(f"{LLVM}/{part}", part)
        (self.root / LLVM / "bin/clang").rename(
            self.root / LLVM / "bin/clang-9"
        )
        (self.root / LLVM / "bin/clang").symlink_to("clang-9")
        copy = '#!/bin/sh\necho "stripped $(cat "$2")" > "$3"\n'
        self.write(f"{LLVM}/bin/llvm-objcopy", copy).chmod(0o755)

        self.write("MODULE.bazel", "module")
        self.write("toolchain/base/BUILD", "build")
        includes = '#include "near.h"\n#include "toolchain/base/generated.h"\n'
        self.write("toolchain/base/a.cpp", includes)
        self.write("toolchain/base/near.h", '#include "common/far.h"\n')
        self.write("common/far.h", "far")
        self.write("common/other.h", "other")
        self.write(f"{OBJECTS}/a.pic.o", "object a")
        self.write(GENERATED, "generated")
        subprocess.run(["git", "init", "-q", self.root], check=True)
        self.write(FOREIGN, "foreign")
        self.actions([compile_action("a", GENERATED, FOREIGN)])

    def write(self, path: str, text: str) -> Path:
        file = self.root / path
        file.parent.mkdir(parents=True, exist_ok=True)
        file.write_text(text, "utf-8")
        return file

    def actions(self, compiles: list[dict[str, Any]], *more: Any) -> None:
        """Set what the build runs: these, and a link of their objects."""
        link = {
            "mnemonic": "CppLink",
            "args": [f"{LLVM}/bin/clang++", "-o", pack.BUSYBOX],
            "inputs": [c["out"] for c in compiles],
            "out": pack.BUSYBOX,
        }
        self.write("scripts/aquery.txt", aquery([*compiles, link, *more]))

    def run_pack(self) -> subprocess.CompletedProcess[str]:
        return subprocess.run(
            [sys.executable, "-B", pack.__file__, self.target],
            cwd=self.root,
            capture_output=True,
            text=True,
        )

    def packed(self) -> tuple[dict[str, Any], set[str]]:
        """Pack, and return the graph and the names of the kit's files."""
        done = self.run_pack()
        self.assertEqual(done.returncode, 0, done.stderr)
        with tarfile.open(self.target) as tar:
            graph = tar.extractfile("graph.json")
            assert graph
            return json.load(graph), set(tar.getnames())

    def signature(self) -> str:
        graph, _ = self.packed()
        (step,) = (s for s in graph["steps"] if s["source"])
        self.assertEqual(step["source"], "toolchain/base/a.cpp")
        return step["signature"]

    def test_contents(self) -> None:
        graph, names = self.packed()
        self.assertEqual(len(graph["steps"]), 2)
        self.assertEqual(graph["llvm"], LLVM)
        self.assertLessEqual(
            {
                f"root/{OBJECTS}/a.pic.o",
                f"root/{GENERATED}",
                f"root/{FOREIGN}",
                f"root/{INSTALL_DATA}",
                "llvm/bin/clang",
            },
            names,
        )
        # The checkout has these files.
        self.assertFalse({n for n in names if n.startswith("root/toolchain")})
        # A session builds the busybox itself.
        self.assertNotIn(f"root/{pack.BUSYBOX}", names)
        # What a link needs is what a session compiles first.
        (link,) = (s for s in graph["steps"] if not s["source"])
        self.assertEqual(link["objects"], [f"{OBJECTS}/a.pic.o"])

    def test_what_bazel_is_asked_for(self) -> None:
        self.packed()
        calls = (self.root / "scripts/calls").read_text("utf-8").splitlines()
        (build,) = (c.split() for c in calls if " build " in f" {c} ")
        self.assertLessEqual({*pack.TARGETS, *pack.DATA}, set(build))
        # CI's settings leave files in the remote cache.
        self.assertIn("--remote_download_outputs=all", build)
        # Like the gate's other builds, for a download that fails.
        self.assertIn("--attempts=3", build)
        # `CppLinkstampCompile` is one of the build's own steps.
        (query,) = (c for c in calls if c.startswith("aquery"))
        self.assertIn("CppCompile|CppLink.*", query)

    def test_contents_can_be_used(self) -> None:
        self.packed()
        kit = self.root / "kit"
        kit.mkdir()
        # Not `tarfile`: the `data` filter of Python 3.10 refuses valid links.
        command = ["tar", "-xzf", self.target, "-C", kit]
        subprocess.run(command, check=True)
        self.assertEqual((kit / "llvm/bin/clang").read_text(), "bin/clang")
        # The tools run what the session links.
        (kit / "root" / pack.BUSYBOX).write_text("built by the session")
        tool = kit / "root" / TOOL
        self.assertEqual(tool.read_text(), "built by the session")
        packed = (kit / "root" / OBJECTS / "a.pic.o").read_text()
        self.assertEqual(packed, "stripped object a\n")

    def test_only_our_steps(self) -> None:
        foreign = compile_action("a")
        foreign["out"] = f"{pack.BIN}/external/llvm/x.pic.o"
        self.write(foreign["out"], "object x")
        other = {
            "mnemonic": "CppLink",
            "args": [f"{LLVM}/bin/clang++"],
            "inputs": [],
            "out": f"{pack.BIN}/toolchain/base/tool",
        }
        self.actions([compile_action("a", GENERATED), foreign], other)
        graph, names = self.packed()
        outs = [f"{OBJECTS}/a.pic.o", pack.BUSYBOX]
        self.assertEqual([s["out"] for s in graph["steps"]], outs)
        # The busybox is linked with it, so the kit has the object.
        self.assertIn(f"root/{foreign['out']}", names)

    def test_names_of_sources(self) -> None:
        self.write("core/prelude/one.carbon", "")
        self.write("toolchain/check/testdata/two.carbon", "")
        subprocess.run(["git", "add", "."], cwd=self.root, check=True)
        graph, _ = self.packed()
        names = ["core/prelude/one.carbon", "toolchain/base/a.cpp"]
        self.assertEqual(graph["sources"], names)

    def test_signature_follows_includes(self) -> None:
        before = self.signature()
        self.write("common/other.h", "changed")
        self.assertEqual(self.signature(), before)
        # `far.h` is found from the root, through a header next to the source.
        self.write("common/far.h", "changed")
        far = self.signature()
        self.assertNotEqual(far, before)
        self.write("toolchain/base/near.h", '#include "common/far.h"\n// 2\n')
        near = self.signature()
        self.assertNotEqual(near, far)
        self.write(GENERATED, "changed")
        self.assertNotEqual(self.signature(), near)

    def test_nearest_include_wins(self) -> None:
        self.write("toolchain/base/common/far.h", "nearer")
        before = self.signature()
        self.write("common/far.h", "changed")
        self.assertEqual(self.signature(), before)
        self.write("toolchain/base/common/far.h", "changed")
        self.assertNotEqual(self.signature(), before)

    def test_signature_covers_arguments(self) -> None:
        before = self.signature()
        action = compile_action("a", GENERATED)
        action["args"].append("-DNEW")
        self.actions([action])
        self.assertNotEqual(self.signature(), before)

    def test_source_comes_from_the_arguments(self) -> None:
        # A second source among the inputs, such as an included one.
        self.write("toolchain/base/b.cpp", "")
        self.actions([compile_action("a", "toolchain/base/b.cpp")])
        self.signature()

    def test_link_stamp_is_a_compile(self) -> None:
        # Bazel makes it an action of the link, after all other objects.
        stamp = compile_action("stamp", f"{OBJECTS}/a.pic.o")
        stamp["mnemonic"] = "CppLinkstampCompile"
        self.write("toolchain/base/stamp.cpp", "")
        self.write(stamp["out"], "object stamp")
        self.actions([compile_action("a", GENERATED), stamp])
        graph, _ = self.packed()
        steps = {s["source"]: s for s in graph["steps"]}
        self.assertIn("signature", steps["toolchain/base/stamp.cpp"])

    def test_build_inputs(self) -> None:
        self.write("bazel/llvm_project/one.patch", "patch")
        before, _ = self.packed()
        for path in (
            "MODULE.bazel",
            "MODULE.bazel.lock",
            ".bazelrc",
            ".bazelversion",
            ".github/actions/build-setup-ubuntu/action.yml",
            "bazel/llvm_project/one.patch",
            "bazel/new.patch",
            "toolchain/base/BUILD",
            "toolchain/base/BUILD.bazel",
            "toolchain/base/rules.bzl",
            "toolchain/base/info.tpl.h",
            "common/version.tmpl.cpp",
            "toolchain/runtimes/configure.py",
            "toolchain/install/bazel/toolchain.txt",
            "toolchain/install/carbon_install.txt",
        ):
            self.write(path, "changed")
            after, _ = self.packed()
            old, new = before["inputs"], after["inputs"]
            changed = [f for f in new if new[f] != old.get(f)]
            self.assertEqual(changed, [path])
            before = after
        self.write("toolchain/base/a.cpp", "changed")
        self.assertEqual(self.packed()[0]["inputs"], before["inputs"])

    def test_missing_file_fails(self) -> None:
        # Bazel can leave a file in the remote cache.
        for path in (f"{OBJECTS}/a.pic.o", GENERATED, INSTALL_DATA):
            file = self.root / path
            kept = file.rename(file.with_suffix(".kept"))
            done = self.run_pack()
            self.assertNotEqual(done.returncode, 0)
            self.assertIn(path, done.stderr)
            self.assertFalse(self.target.exists())
            kept.rename(file)
        self.packed()

    def test_failure_leaves_no_kit(self) -> None:
        # The archive is open by the time this is read.
        shutil.rmtree(self.root / LLVM / "lib")
        self.assertNotEqual(self.run_pack().returncode, 0)
        self.assertFalse(self.target.exists())


if __name__ == "__main__":
    unittest.main()
