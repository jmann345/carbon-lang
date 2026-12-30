#!/usr/bin/env python3
__copyright__ = """
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
"""

# Carbon 0.1 execution-conformance runner (the "arbiter" of fork/process.md).
#
# Compiles, links, and RUNS every program under fork/conformance/programs/,
# checking exit codes and (optionally) stdout, then rolls results up into a
# per-milestone-bullet scoreboard keyed to the table in fork/gap-analysis.md.
#
# Toolchain invocation (verified against repo sources; see README.md):
#
#     <carbon> compile --output=<out>/obj/<name>.o \
#         --output-last-input-only <prog>.carbon
#     <carbon> link --output=<out>/bin/<name> <out>/obj/<name>.o
#     <out>/bin/<name>            # 30s timeout, capture exit code + stdout
#
# Multi-unit (split-file) programs: a program may instead be a DIRECTORY
# under programs/ that directly contains a `main.carbon` unit; every
# *.carbon file directly inside it is one compilation unit of that single
# program (directives live in main.carbon only; see README.md). Compilation
# mirrors upstream's own multi-unit build rule (bazel/carbon_rules/defs.bzl):
# the driver writes only ONE object per invocation (`--output` names the
# LAST input's object; toolchain/driver/compile_subcommand.cpp), so the
# runner runs one `carbon compile` invocation per unit — ALL units on every
# command line, the target unit last — then links all the per-unit objects:
#
#     for each <unit>:
#       <carbon> compile --output=<out>/obj/<name>.<unit>.o \
#           --output-last-input-only <other units...> <unit>.carbon
#     <carbon> link --output=<out>/bin/<name> <per-unit objects...>
#
# Unit order on the command line is immaterial to import resolution:
# Check::CheckParseTrees orders units by import dependency internally
# (toolchain/check/check.cpp, the ready_to_check worklist), so units are
# simply passed sorted by filename with main.carbon last. Any unit's
# compile failure is the ordinary COMPILE-FAIL status (no new fail class).
#
# External-build programs: a program with a `// BUILD-SCRIPT:` directive is
# arbitrated by a build-system example instead of by the runner's own
# compile/link/run. The directive names a repository-root-relative script
# (plus optional whitespace-split arguments); the runner issues no compile,
# link or run of its own and instead runs the script from the repository
# root with CARBON_TOOLCHAIN=<toolchain directory>, CARBON=<the --toolchain
# path> and CARBON_BUILD_DIR=<out>/build/<name> in the environment, under
# the link timeout (the first `carbon link` builds the runtimes), then
# applies EXPECT-EXIT to the script's exit code and EXPECT-STDOUT to its
# stdout unchanged. Exit 2 is COMPILE-FAIL, exit 3 is LINK-FAIL, any other
# unexpected exit (or a timeout) is RUN-FAIL, a stdout mismatch is
# OUTPUT-MISMATCH — existing classes only. The program's body must be
# byte-identical to a file the script builds (`--self-test`'s identity
# rule), so the promoted program IS one of the example's own units:
#
#     cd <repository root>
#     CARBON_TOOLCHAIN=<root> CARBON=<carbon> \
#         CARBON_BUILD_DIR=<out>/build/<name> \
#         <script> [args...]    # link timeout, capture exit code + stdout
#
# Whole-program builds: a program with a `// CARBON-BUILD: <units>` directive is
# built by one command, with the units in the order of the directive:
#
#     <carbon> build --output=<out>/bin/<name> <units...>
#
# Differential Carbon-vs-C++ checking: a program `<name>.carbon` may have a
# sibling `<name>.diff.cpp` — an equivalent plain C++17 program. When present,
# after the Carbon binary runs (and passes its EXPECT-* checks, which stay
# authoritative), the runner additionally does:
#
#     <root>/lib/carbon/llvm/bin/clang++ -std=c++17 -pthread \
#         -o <out>/bin/<name>.cpp.bin <name>.diff.cpp
#     <out>/bin/<name>.cpp.bin    # run timeout, capture exit code + stdout
#
# and requires C++ exit code == Carbon exit code AND C++ stdout byte-identical
# to Carbon stdout; divergence is the DIFF-MISMATCH status. clang++ here is
# the toolchain's own busybox symlink (dispatches on argv[0]; builds runtimes
# on demand like `carbon link`, hence the link timeout for the C++ compile).
# This makes real C++ the oracle for output values instead of hand-authored
# EXPECT-STDOUT alone (fork/ORCHESTRATION.md next-action 6).
#
# Evidence for the command pattern:
#   - toolchain/install/install_test.py (run_carbon_test): `carbon compile
#     --output=X f.carbon` then `carbon link --output=Y X` against an installed
#     tree, then executes the binary and asserts stdout.
#   - bazel/carbon_rules/defs.bzl: passes `--output-last-input-only` whenever a
#     compile has multiple inputs; with the default `--include-carbon-core` the
#     prelude + Core library files are extra compilation units, so we pass it
#     too (it only silences the "only outputting the last input" warning, the
#     behavior is the default anyway per toolchain/driver/compile_driver.cpp).
#   - toolchain/driver/compile_driver.cpp: `--include-carbon-core` defaults on,
#     which is what makes `import Core library "io"` resolve against the
#     install tree's core package.
#   - toolchain/driver/link_driver.cpp: `carbon link` builds the Carbon prelude
#     runtimes on demand and links the prelude objects automatically. NOTE:
#     only *prelude* objects, not core "io" impl objects — which is why the
#     conformance programs use the inline-lowered `Core.Print`/`Core.PrintChar`
#     builtins (printf/putchar; toolchain/lower/handle_call.cpp) rather than
#     `Core.PrintStr` (whose body lives in core/io.impl.carbon and is only
#     linked by the bazel carbon_binary rule or the `carbon build` subcommand).
#
# Pure python3 stdlib. No bazel, no network.

import argparse
import contextlib
import importlib.util
import inspect
import io
import json
import os
import re
import subprocess
import sys
import tempfile
import time
from datetime import datetime, timezone
from pathlib import Path

# Result statuses.
PASS = "PASS"
COMPILE_FAIL = "COMPILE-FAIL"
LINK_FAIL = "LINK-FAIL"
RUN_FAIL = "RUN-FAIL"
OUTPUT_MISMATCH = "OUTPUT-MISMATCH"
DIFF_MISMATCH = "DIFF-MISMATCH"
# The two results of a program with a KNOWN-FAIL directive: it fails in the way
# that the directive says, or it passes and the directive has to go.
KNOWN_FAIL = "KNOWN-FAIL"
UNEXPECTED_PASS = "UNEXPECTED-PASS"
SKIP = "SKIP"

# The ways in which a program can fail.
FAILURES = (
    COMPILE_FAIL,
    LINK_FAIL,
    RUN_FAIL,
    OUTPUT_MISMATCH,
    DIFF_MISMATCH,
)
# The statuses that make a run of the suite fail.
FAIL_STATUSES = (*FAILURES, UNEXPECTED_PASS)
ALL_STATUSES = (PASS, *FAIL_STATUSES, KNOWN_FAIL, SKIP)

# Location of the toolchain's own clang++ inside an installed tree, relative
# to the tree root (the directory containing bin/carbon). Verified against an
# extracted carbon_toolchain tarball: lib/carbon/llvm/bin/clang++ is a
# busybox symlink that dispatches on argv[0], so invoking it by this path
# behaves as a real clang++ (with on-demand runtimes, like `carbon link`).
CLANGXX_RELPATH = ("lib", "carbon", "llvm", "bin", "clang++")

# Bullet rollup statuses (process.md: "bullet -> PASS / FAIL / NOT-WRITTEN").
BULLET_PASS = "PASS"
BULLET_FAIL = "FAIL"
BULLET_SKIP = "SKIP"  # all of the bullet's programs are SKIPped
BULLET_NOT_WRITTEN = "NOT-WRITTEN"

SCRIPT_DIR = Path(__file__).resolve().parent
# The repository root (fork/conformance/ is two levels down): BUILD-SCRIPT
# paths resolve against it and the scripts run from it.
REPO_ROOT = SCRIPT_DIR.parent.parent
DEFAULT_PROGRAMS_DIR = SCRIPT_DIR / "programs"
GAP_ANALYSIS = SCRIPT_DIR.parent / "gap-analysis.md"
CAUSES = SCRIPT_DIR.parent / "causes.toml"

# Multi-unit (split-file) programs: a directory directly containing a file
# with this name is ONE program; all *.carbon files directly inside are its
# compilation units, and this main unit (a) holds all the directives and
# (b) compiles last. See README.md "Multi-unit (split-file) programs".
MAIN_UNIT = "main.carbon"
# The (single-file) differential C++ oracle of a multi-unit program.
MAIN_DIFF_CPP = "main.diff.cpp"

# Every directive `parse_directives` recognizes. Used to reject directives
# in non-main units of a multi-unit program, where they would otherwise be
# silently ignored.
DIRECTIVE_PREFIXES = (
    "// CONFORMANCE-BULLET:",
    "// COMPILE-ARGS:",
    "// EXPECT-EXIT:",
    "// EXPECT-STDOUT:",
    "// SKIP:",
    "// KNOWN-FAIL:",
    "// BUILD-SCRIPT:",
    "// CARBON-BUILD:",
)


class DirectiveError(Exception):
    """A program's header directives are malformed."""


class Program:
    def __init__(self, path, rel):
        self.path = path  # the program file; for multi-unit, the main unit
        self.rel = rel  # path relative to the programs dir, POSIX style
        self.name = rel.replace("/", "_").removesuffix(".carbon")
        # Compilation units, in compile order (single-file: just [path];
        # multi-unit: library units sorted by filename, main unit last).
        self.units = [path]
        self.bullet = None
        self.expect_exit = 0
        self.expect_stdout = None  # None => stdout unchecked; else exact bytes
        self.skip_reason = None
        # From `// KNOWN-FAIL:`: which of FAILURES the program ends with until
        # the defect that it shows is fixed, and what that defect is.
        self.known_failure = None
        self.known_failure_reason = None
        # Extra `carbon compile` arguments (from `// COMPILE-ARGS:`), e.g.
        # `--cpp-exceptions=none` for programs that pin a boundary mode.
        self.compile_args = []
        # Differential sibling: `<name>.diff.cpp` next to `<name>.carbon`.
        # When set, the runner also compiles+runs the C++ file with the
        # toolchain's own clang++ and requires exit code and stdout to be
        # byte-identical to the Carbon program's.
        self.diff_cpp = None
        # External-build arbitration (from `// BUILD-SCRIPT:`): the
        # repository-root-relative script path followed by its arguments.
        # When set, the runner runs the script instead of its own
        # compile/link/run (see the header comment and README.md).
        self.build_script = None
        # From `// CARBON-BUILD:`: the names of all units, in the order in
        # which one `carbon build` command gets them.
        self.carbon_build = None


def source_lines(path):
    # read_text normalizes source newlines. splitlines would also split
    # literal output on form feeds, U+2028 and other payload characters.
    return path.read_text(encoding="utf-8").split("\n")


def parse_directives(path, rel):
    """Parse header directives from the leading comment block of a program.

    Recognized (all in leading `//` comments, before the first code line):
      // CONFORMANCE-BULLET: <exact bullet text from fork/gap-analysis.md>
      // COMPILE-ARGS: <extra `carbon compile` args, whitespace-split>
      // EXPECT-EXIT: <int>                          (default 0)
      // EXPECT-STDOUT:                              (then `//   <line>` lines)
      // SKIP: <reason>
      // KNOWN-FAIL: <one of FAILURES> <reason>
      // BUILD-SCRIPT: <repository-root-relative script> [args...]
      // CARBON-BUILD: <all units, in the order of the command line>
    """
    prog = Program(path, rel)
    in_stdout = False
    stdout_lines = []
    for line in source_lines(path):
        comment = line.lstrip()
        if not comment:
            in_stdout = False
            continue
        if not comment.startswith("//"):
            break  # end of leading comment block

        if in_stdout:
            # Continuation lines: `//   <literal line>` (two-slash + 3 spaces).
            if comment.startswith("//   "):
                stdout_lines.append(comment[5:])
                continue
            in_stdout = False  # any other comment ends the block

        if comment.startswith("// CONFORMANCE-BULLET:"):
            prog.bullet = comment[len("// CONFORMANCE-BULLET:") :].strip()
        elif comment.startswith("// COMPILE-ARGS:"):
            value = comment[len("// COMPILE-ARGS:") :].strip()
            if not value:
                raise DirectiveError(
                    f"{rel}: COMPILE-ARGS needs at least one argument"
                )
            if "verify-llvm-ir" in value:
                # `--no-verify-llvm-ir` or `--verify-llvm-ir=false` would win
                # over the flag of the gate.
                raise DirectiveError(
                    f"{rel}: COMPILE-ARGS must leave the LLVM verifier alone"
                )
            prog.compile_args = value.split()
        elif comment.startswith("// EXPECT-EXIT:"):
            value = comment[len("// EXPECT-EXIT:") :].strip()
            try:
                prog.expect_exit = int(value)
            except ValueError:
                raise DirectiveError(
                    f"{rel}: EXPECT-EXIT is not an integer: {value!r}"
                )
        elif comment.startswith("// EXPECT-STDOUT:"):
            trailing = comment[len("// EXPECT-STDOUT:") :].strip()
            if trailing:
                raise DirectiveError(
                    f"{rel}: EXPECT-STDOUT takes no inline value; put "
                    f"expected lines on following `//   <line>` lines"
                )
            in_stdout = True
            prog.expect_stdout = b""  # will be filled from stdout_lines
        elif comment.startswith("// SKIP:"):
            prog.skip_reason = (
                comment[len("// SKIP:") :].strip() or "(no reason)"
            )
        elif comment.startswith("// KNOWN-FAIL:"):
            value = comment[len("// KNOWN-FAIL:") :].strip()
            status, _, reason = value.partition(" ")
            if status not in FAILURES or not reason.strip():
                raise DirectiveError(
                    f"{rel}: KNOWN-FAIL needs one of {', '.join(FAILURES)}, "
                    f"then a reason"
                )
            prog.known_failure = status
            prog.known_failure_reason = reason.strip()
        elif comment.startswith("// CARBON-BUILD:"):
            prog.carbon_build = comment[len("// CARBON-BUILD:") :].split()
        elif comment.startswith("// BUILD-SCRIPT:"):
            value = comment[len("// BUILD-SCRIPT:") :].strip()
            if not value:
                raise DirectiveError(f"{rel}: BUILD-SCRIPT needs a script path")
            prog.build_script = value.split()

    if prog.expect_stdout is not None:
        expected = "".join(ln + "\n" for ln in stdout_lines)
        prog.expect_stdout = expected.encode("utf-8")

    if not prog.bullet:
        raise DirectiveError(
            f"{rel}: missing `// CONFORMANCE-BULLET:` directive"
        )
    return prog


def leading_comment_directives(path):
    """Directive names found in a file's leading comment block.

    Used on the NON-main units of a multi-unit program: directives there
    would be silently ignored (only main.carbon is parsed), so discovery
    rejects them loudly instead. Mirrors parse_directives' notion of the
    leading comment block (blank lines don't end it; the first code line
    does).
    """
    found = []
    for line in source_lines(path):
        stripped = line.strip()
        if stripped == "":
            continue
        if not stripped.startswith("//"):
            break  # end of leading comment block
        for prefix in DIRECTIVE_PREFIXES:
            if stripped.startswith(prefix):
                found.append(prefix[len("// ") :].rstrip(":"))
    return found


def load_gap_analysis_bullets(gap_path):
    """Extract the milestone-bullet texts from fork/gap-analysis.md's table.

    Returns an ordered dict bullet -> status (DONE/PARTIAL/MISSING/...).
    """
    bullets = {}
    in_table = False
    for line in gap_path.read_text(encoding="utf-8").splitlines():
        if line.startswith("## Per-bullet status"):
            in_table = True
            continue
        if in_table and line.startswith("## "):
            break
        if not in_table or not line.startswith("|"):
            continue
        cells = [c.strip() for c in line.strip().strip("|").split("|")]
        if len(cells) < 2:
            continue
        bullet, status = cells[0], cells[1]
        # Skip the header row and the separator row.
        if bullet.startswith("---") or bullet == "0.1 milestone bullet":
            continue
        bullets[bullet] = status
    return bullets


def discover_multi_unit_programs(programs_dir, filter_substr):
    """Discover multi-unit program directories.

    A directory under programs_dir that directly contains `main.carbon` is
    ONE program: every *.carbon directly inside it is a compilation unit
    (library units sorted by filename, main.carbon last — command-line
    order is immaterial to import resolution, which check orders by
    dependency; the fixed order just keeps objects/diagnostics
    deterministic). Directives live in main.carbon only; the optional
    differential oracle is `main.diff.cpp` in the same directory.

    Returns (programs, errors, unit_files) where unit_files is the set of
    all *.carbon paths consumed by program directories — these are never
    single-file programs, even when their directory fails validation.
    """
    programs = []
    errors = []
    unit_files = set()
    for main_path in sorted(programs_dir.rglob(MAIN_UNIT)):
        prog_dir = main_path.parent
        if prog_dir == programs_dir:
            errors.append(
                f"{MAIN_UNIT}: sits at the programs root; a multi-unit "
                f"program must be a subdirectory containing it"
            )
            continue
        rel = prog_dir.relative_to(programs_dir).as_posix()
        units = sorted(prog_dir.glob("*.carbon"))
        # Consume the units unconditionally (before filtering/validation):
        # a unit file must never be picked up as a single-file program.
        unit_files.update(units)
        if filter_substr and filter_substr not in rel:
            continue
        subdirs = sorted(p.name for p in prog_dir.iterdir() if p.is_dir())
        if subdirs:
            errors.append(
                f"{rel}: multi-unit program directory must be flat; "
                f"found subdirectories: {', '.join(subdirs)}"
            )
            continue
        if len(units) < 2:
            errors.append(
                f"{rel}: multi-unit program directory needs at least one "
                f"library unit besides {MAIN_UNIT}"
            )
            continue
        try:
            prog = parse_directives(main_path, rel)
        except DirectiveError as e:
            errors.append(str(e))
            continue
        stray_directives = False
        for unit in units:
            if unit == main_path:
                continue
            stray = leading_comment_directives(unit)
            if stray:
                errors.append(
                    f"{rel}/{unit.name}: program directives belong in "
                    f"{MAIN_UNIT} only; found: {', '.join(stray)}"
                )
                stray_directives = True
        if stray_directives:
            continue
        stray_diffs = sorted(
            p.name
            for p in prog_dir.glob("*.diff.cpp")
            if p.name != MAIN_DIFF_CPP
        )
        if stray_diffs:
            errors.append(
                f"{rel}: only {MAIN_DIFF_CPP} may sit in a multi-unit "
                f"program directory; found: {', '.join(stray_diffs)}"
            )
            continue
        prog.units = [u for u in units if u != main_path] + [main_path]
        diff_cpp = prog_dir / MAIN_DIFF_CPP
        if diff_cpp.is_file():
            prog.diff_cpp = diff_cpp
        programs.append(prog)
    return programs, errors, unit_files


def validate_carbon_build(prog):
    """Checks that `// CARBON-BUILD:` names each unit once.

    Raises DirectiveError.
    """
    if prog.build_script is not None:
        raise DirectiveError(
            f"{prog.rel}: CARBON-BUILD and BUILD-SCRIPT exclude each other"
        )
    units = sorted(u.name for u in prog.units)
    if sorted(prog.carbon_build) != units:
        raise DirectiveError(
            f"{prog.rel}: CARBON-BUILD must name each unit once: "
            f"{' '.join(units)}"
        )


def validate_build_script(prog, root):
    """Guard rails for a program carrying `// BUILD-SCRIPT:`.

    The directive replaces the runner's own compile/link/run, so it cannot
    combine with anything that configures them: COMPILE-ARGS, a multi-unit
    directory, or a differential `.diff.cpp` sibling. The script, resolved
    against `root` (the repository root), must exist and be executable.
    Raises DirectiveError.
    """
    if prog.compile_args:
        raise DirectiveError(
            f"{prog.rel}: BUILD-SCRIPT cannot combine with COMPILE-ARGS "
            f"(the script owns the build)"
        )
    if len(prog.units) > 1:
        raise DirectiveError(
            f"{prog.rel}: BUILD-SCRIPT is for single-file programs only; "
            f"a multi-unit directory program cannot carry it"
        )
    if prog.diff_cpp is not None:
        raise DirectiveError(
            f"{prog.rel}: BUILD-SCRIPT cannot combine with a differential "
            f"{prog.diff_cpp.name} sibling"
        )
    script = root / prog.build_script[0]
    if not script.is_file():
        raise DirectiveError(
            f"{prog.rel}: BUILD-SCRIPT names {prog.build_script[0]!r}, "
            f"which does not exist under {root}"
        )
    if not os.access(script, os.X_OK):
        raise DirectiveError(
            f"{prog.rel}: BUILD-SCRIPT {prog.build_script[0]!r} is not "
            f"executable"
        )


def discover_programs(programs_dir, filter_substr, root=REPO_ROOT):
    programs, errors, unit_files = discover_multi_unit_programs(
        programs_dir, filter_substr
    )
    for path in sorted(programs_dir.rglob("*.carbon")):
        if path in unit_files:
            continue  # a compilation unit of a multi-unit program
        rel = path.relative_to(programs_dir).as_posix()
        if filter_substr and filter_substr not in rel:
            continue
        try:
            prog = parse_directives(path, rel)
        except DirectiveError as e:
            errors.append(str(e))
            continue
        diff_cpp = path.with_name(path.name[: -len(".carbon")] + ".diff.cpp")
        if diff_cpp.is_file():
            prog.diff_cpp = diff_cpp
        programs.append(prog)
    # External-build programs: the directive's guard rails (combination
    # with COMPILE-ARGS / multi-unit / differential; script existence and
    # executability) are discovery errors, so --self-test and every run see
    # them before any toolchain is touched.
    valid = []
    for prog in programs:
        if prog.skip_reason and prog.known_failure:
            errors.append(
                f"{prog.rel}: SKIP and KNOWN-FAIL exclude each other; a "
                f"program that can run needs no SKIP"
            )
            continue
        if prog.build_script is not None or prog.carbon_build is not None:
            try:
                if prog.carbon_build is not None:
                    validate_carbon_build(prog)
                if prog.build_script is not None:
                    validate_build_script(prog, root)
            except DirectiveError as e:
                errors.append(str(e))
                continue
        valid.append(prog)
    programs = valid
    # Deterministic order across both kinds: sort by path components of the
    # program's rel. For the pre-existing single-file corpus this
    # parts-based key matches the historical sorted-rglob (Path) order on
    # the current Python; the authority for that equivalence is the
    # arbiter's byte-identical rerun, not this comment.
    programs.sort(key=lambda pr: pr.rel.split("/"))
    # Program names must be unique: obj/bin/log artifact paths derive from
    # them, and a directory program `a/b` would collide with a file program
    # `a/b.carbon`.
    by_name = {}
    for prog in programs:
        other = by_name.setdefault(prog.name, prog)
        if other is not prog:
            errors.append(
                f"{prog.rel}: program name {prog.name!r} collides with "
                f"{other.rel}; rename one of them"
            )
    # Orphan differential files: every *.diff.cpp must sit next to its
    # matching *.carbon program (enforced by --self-test; reported here too
    # so a stray rename can't silently drop a differential check).
    for path in sorted(programs_dir.rglob("*.diff.cpp")):
        rel = path.relative_to(programs_dir).as_posix()
        if filter_substr and filter_substr not in rel:
            continue
        carbon_sibling = path.with_name(
            path.name[: -len(".diff.cpp")] + ".carbon"
        )
        if not carbon_sibling.is_file():
            errors.append(
                f"{rel}: differential C++ file has no matching "
                f"{carbon_sibling.name} program next to it"
            )
    return programs, errors


def find_clangxx(toolchain):
    """Locate the toolchain's own clang++ from the `carbon` binary path.

    The install tree layout is <root>/bin/carbon with clang++ at
    <root>/lib/carbon/llvm/bin/clang++ (a carbon-busybox symlink).
    `bin/carbon` is itself a symlink to lib/carbon/carbon-busybox, so a
    resolved toolchain path lands in lib/carbon/ — probe both layouts.
    Returns None if not found.
    """
    candidates = [
        # From <root>/bin/carbon (the unresolved install-tree entry point).
        toolchain.parent.parent.joinpath(*CLANGXX_RELPATH),
        # From <root>/lib/carbon/carbon-busybox (the resolved symlink
        # target): clang++ sits in the llvm/bin/ dir next to it.
        toolchain.parent / "llvm" / "bin" / "clang++",
    ]
    for clangxx in candidates:
        if clangxx.is_file():
            return clangxx
    return None


def toolchain_root(toolchain):
    """The toolchain directory (the parent of bin/carbon) for a `carbon` path.

    Probes the same two install-tree layouts as find_clangxx: the entry
    point <root>/bin/carbon (two levels up) and its resolved target
    <root>/lib/carbon/carbon-busybox (three levels up), accepting the
    candidate that holds lib/carbon. When neither does — the stub-toolchain
    fixtures of --self-test are a bare `carbon` in a directory — the
    resolved binary's own directory is returned, so a real but mislaid
    toolchain fails inside the build script as a named error (its exit 66,
    RUN-FAIL) rather than here.
    """
    resolved = toolchain.resolve()
    candidates = [
        toolchain.parent.parent,
        resolved.parent.parent.parent,
    ]
    for root in candidates:
        if (root / "lib" / "carbon").is_dir():
            return root
    return resolved.parent


def run_cmd(cmd, timeout, cwd=None, env=None):
    """Return (returncode, stdout bytes, stderr bytes, timed_out).

    Compare the bytes before any decoding or newline translation. Only
    the failure log needs text.
    """
    try:
        proc = subprocess.run(
            [str(c) for c in cmd],
            capture_output=True,
            timeout=timeout,
            cwd=cwd,
            env=env,
        )
        return proc.returncode, proc.stdout, proc.stderr, False
    except subprocess.TimeoutExpired as e:
        return None, e.stdout or b"", e.stderr or b"", True


def write_log(log_dir, prog, sections):
    log_dir.mkdir(parents=True, exist_ok=True)
    log_path = log_dir / f"{prog.name}.log"
    with log_path.open("w", encoding="utf-8") as f:
        f.write(f"program: {prog.rel}\n")
        f.write(f"bullet: {prog.bullet}\n\n")
        for title, body in sections:
            if isinstance(body, bytes):
                # A literal backslash followed by "xff" must look different
                # from a single byte with value 255 in a mismatch report.
                if title.endswith("stdout"):
                    body = body.replace(b"\\", b"\\\\")
                body = body.decode("utf-8", errors="backslashreplace")
                body = body.replace("\r", r"\r")
            f.write(f"=== {title} ===\n{body}\n\n")
    return log_path


def run_build_script(
    prog, toolchain, out_dir, timeouts, repo_root, extra_compile_args=()
):
    """Arbitrate an external-build program through its BUILD-SCRIPT.

    Runs `<repo_root>/<script> [args...]` from the repository root with
    CARBON_TOOLCHAIN (the toolchain directory), CARBON (the toolchain path
    the runner was given) and CARBON_BUILD_DIR (<out>/build/<name>) in the
    environment, under the link timeout, then applies EXPECT-EXIT to the
    script's exit code and EXPECT-STDOUT to its stdout. Status mapping uses
    existing classes only: exit 2 -> COMPILE-FAIL, exit 3 -> LINK-FAIL,
    any other exit that is not EXPECT-EXIT (or a timeout) -> RUN-FAIL,
    stdout mismatch -> OUTPUT-MISMATCH. Returns (status, detail).
    """
    log_dir = out_dir / "logs"
    build_dir = out_dir / "build" / prog.name
    build_dir.mkdir(parents=True, exist_ok=True)
    script_cmd = [repo_root / prog.build_script[0], *prog.build_script[1:]]
    env = dict(os.environ)
    env["CARBON_TOOLCHAIN"] = str(toolchain_root(toolchain))
    env["CARBON"] = str(toolchain)
    env["CARBON_BUILD_DIR"] = str(build_dir)
    if extra_compile_args:
        env["CARBON_EXTRA_COMPILE_ARGS"] = " ".join(extra_compile_args)
    rc, out, err, timed_out = run_cmd(
        script_cmd, timeouts["link"], cwd=repo_root, env=env
    )
    command = " ".join(str(c) for c in script_cmd)
    if timed_out:
        detail = (
            f"build script did not finish within {timeouts['link']}s "
            "(note: the first link builds runtimes on demand)"
        )
        status = RUN_FAIL
    elif rc == 2:
        detail = "build script exited with 2 (configure or compile failed)"
        status = COMPILE_FAIL
    elif rc == 3:
        detail = "build script exited with 3 (link failed)"
        status = LINK_FAIL
    elif rc != prog.expect_exit:
        detail = f"build script exited with {rc}, expected {prog.expect_exit}"
        status = RUN_FAIL
    elif prog.expect_stdout is not None and out != prog.expect_stdout:
        detail = "build script stdout does not match EXPECT-STDOUT"
        status = OUTPUT_MISMATCH
    else:
        return PASS, ""
    sections = [("command", command), ("detail", detail)]
    if status == OUTPUT_MISMATCH:
        sections.append(("expected stdout", prog.expect_stdout))
        sections.append(("actual stdout", out))
    else:
        sections.append(("stdout", out))
    sections.append(("stderr", err))
    write_log(log_dir, prog, sections)
    return status, detail


def assertion_note(err):
    """Return a note for the detail if an assertion of LLVM or Clang failed.

    The gate runs this suite with a toolchain without these assertions, so the
    program can pass there, or fail in another way. An `llvm_unreachable` prints
    its message only with them, too.
    """
    if b"Assertion `" not in err and b"UNREACHABLE executed" not in err:
        return ""
    return " by an assertion that the toolchain of the gate does not have"


def execute_program(
    prog,
    toolchain,
    clangxx,
    out_dir,
    timeouts,
    repo_root=REPO_ROOT,
    extra_compile_args=(),
):
    """Compile, link, and run one program. Returns (status, detail).

    If the program has a `<name>.diff.cpp` differential sibling, the C++
    file is additionally compiled with the toolchain's clang++ and run; its
    exit code and stdout must be byte-identical to the Carbon program's
    (on top of any EXPECT-* directives, which stay authoritative).

    A program with a BUILD-SCRIPT directive is handed to its script instead
    (run_build_script); nothing below applies to it.
    """
    if prog.skip_reason:
        return SKIP, prog.skip_reason
    if prog.build_script is not None:
        return run_build_script(
            prog,
            toolchain,
            out_dir,
            timeouts,
            repo_root,
            extra_compile_args=extra_compile_args,
        )

    obj_dir = out_dir / "obj"
    bin_dir = out_dir / "bin"
    log_dir = out_dir / "logs"
    obj_dir.mkdir(parents=True, exist_ok=True)
    bin_dir.mkdir(parents=True, exist_ok=True)
    bin_path = bin_dir / prog.name

    # --- Compile ---
    # One invocation per unit, mirroring upstream's multi-unit build rule
    # (bazel/carbon_rules/defs.bzl): the driver writes only the LAST
    # input's object, so each unit takes its turn last while all units
    # ride every command line (imports resolve within the invocation).
    # Single-file programs degenerate to exactly the historical command.
    multi_unit = len(prog.units) > 1
    obj_paths = []
    for unit in prog.units if prog.carbon_build is None else ():
        obj_path = obj_dir / (
            f"{prog.name}.{unit.stem}.o" if multi_unit else f"{prog.name}.o"
        )
        obj_paths.append(obj_path)
        compile_cmd = [
            toolchain,
            "compile",
            # The last one of two flags counts, so a program that needs a flag
            # keeps it in every run.
            *extra_compile_args,
            *prog.compile_args,
            f"--output={obj_path}",
            "--output-last-input-only",
            *[u for u in prog.units if u != unit],
            unit,
        ]
        rc, out, err, timed_out = run_cmd(compile_cmd, timeouts["compile"])
        if timed_out or rc != 0:
            unit_note = f" (unit {unit.name})" if multi_unit else ""
            detail = (
                f"compile timed out{unit_note}"
                if timed_out
                else f"compile exited with {rc}{unit_note}{assertion_note(err)}"
            )
            write_log(
                log_dir,
                prog,
                [
                    ("command", " ".join(str(c) for c in compile_cmd)),
                    ("detail", detail),
                    ("stdout", out),
                    ("stderr", err),
                ],
            )
            return COMPILE_FAIL, detail

    # --- Link ---
    step = "link"
    link_cmd = [
        toolchain,
        "link",
        f"--output={bin_path}",
        *obj_paths,
    ]
    if prog.carbon_build is not None:
        # One command compiles all units and links them.
        step = "build"
        by_name = {u.name: u for u in prog.units}
        link_cmd = [
            toolchain,
            "build",
            *extra_compile_args,
            *prog.compile_args,
            f"--output={bin_path}",
            *[by_name[name] for name in prog.carbon_build],
        ]
    rc, out, err, timed_out = run_cmd(link_cmd, timeouts["link"])
    if timed_out or rc != 0:
        detail = (
            f"{step} timed out (note: the first link builds runtimes "
            "on demand and can be slow)"
            if timed_out
            else f"{step} exited with {rc}{assertion_note(err)}"
        )
        write_log(
            log_dir,
            prog,
            [
                ("command", " ".join(str(c) for c in link_cmd)),
                ("detail", detail),
                ("stdout", out),
                ("stderr", err),
            ],
        )
        return LINK_FAIL if step == "link" else COMPILE_FAIL, detail

    # --- Run ---
    rc, out, err, timed_out = run_cmd([bin_path], timeouts["run"])
    if timed_out:
        detail = f"binary did not finish within {timeouts['run']}s"
        write_log(
            log_dir,
            prog,
            [
                ("command", str(bin_path)),
                ("detail", detail),
                ("stdout", out),
                ("stderr", err),
            ],
        )
        return RUN_FAIL, detail
    if rc != prog.expect_exit:
        detail = f"exit code {rc}, expected {prog.expect_exit}"
        write_log(
            log_dir,
            prog,
            [
                ("command", str(bin_path)),
                ("detail", detail),
                ("stdout", out),
                ("stderr", err),
            ],
        )
        return RUN_FAIL, detail
    if prog.expect_stdout is not None and out != prog.expect_stdout:
        detail = "stdout does not match EXPECT-STDOUT"
        write_log(
            log_dir,
            prog,
            [
                ("command", str(bin_path)),
                ("detail", detail),
                ("expected stdout", prog.expect_stdout),
                ("actual stdout", out),
                ("stderr", err),
            ],
        )
        return OUTPUT_MISMATCH, detail

    # --- Differential C++ (byte-identical exit code + stdout) ---
    if prog.diff_cpp is not None:
        carbon_rc, carbon_out = rc, out
        if clangxx is None:
            detail = (
                "differential C++ sibling present but clang++ not "
                "found in the toolchain tree "
                f"(expected at <root>/{'/'.join(CLANGXX_RELPATH)})"
            )
            write_log(log_dir, prog, [("detail", detail)])
            return DIFF_MISMATCH, detail
        cpp_bin = bin_dir / f"{prog.name}.cpp.bin"
        # `-pthread` is unconditional: required by threaded oracles (the
        # F-008 threading pairs spawn std::thread), neutral for the rest
        # (fork/f008/plan.md §2.5, full-suite neutrality probe R-8).
        cpp_cmd = [
            clangxx,
            "-std=c++17",
            "-pthread",
            "-o",
            cpp_bin,
            prog.diff_cpp,
        ]
        # The toolchain clang++ builds runtimes on demand like `carbon
        # link`, so give the C++ compile the link timeout.
        rc, out, err, timed_out = run_cmd(cpp_cmd, timeouts["link"])
        if timed_out or rc != 0:
            detail = (
                "differential C++ compile timed out"
                if timed_out
                else f"differential C++ compile exited with {rc}"
            )
            write_log(
                log_dir,
                prog,
                [
                    ("command", " ".join(str(c) for c in cpp_cmd)),
                    ("detail", detail),
                    ("stdout", out),
                    ("stderr", err),
                ],
            )
            return DIFF_MISMATCH, detail
        rc, out, err, timed_out = run_cmd([cpp_bin], timeouts["run"])
        if timed_out:
            detail = (
                f"differential C++ binary did not finish within "
                f"{timeouts['run']}s"
            )
            write_log(
                log_dir,
                prog,
                [
                    ("command", str(cpp_bin)),
                    ("detail", detail),
                    ("stdout", out),
                    ("stderr", err),
                ],
            )
            return DIFF_MISMATCH, detail
        if rc != carbon_rc or out != carbon_out:
            parts = []
            if rc != carbon_rc:
                parts.append(f"exit code: C++ {rc} vs Carbon {carbon_rc}")
            if out != carbon_out:
                parts.append("stdout differs")
            detail = "Carbon/C++ divergence (" + "; ".join(parts) + ")"
            write_log(
                log_dir,
                prog,
                [
                    ("command", str(cpp_bin)),
                    ("detail", detail),
                    ("carbon exit code", str(carbon_rc)),
                    ("c++ exit code", str(rc)),
                    ("carbon stdout", carbon_out),
                    ("c++ stdout", out),
                    ("c++ stderr", err),
                ],
            )
            return DIFF_MISMATCH, detail

    return PASS, ""


def judge_known_failure(prog, status, detail):
    """Compare a result with the program's KNOWN-FAIL directive, if any."""
    if prog.known_failure is None:
        return status, detail
    if status == prog.known_failure:
        reason = prog.known_failure_reason
        return KNOWN_FAIL, f"{status}: {detail}; known: {reason}"
    if status == PASS:
        return UNEXPECTED_PASS, "it passes now: remove its KNOWN-FAIL"
    return status, f"{detail}; its KNOWN-FAIL says {prog.known_failure}"


def rollup_bullets(programs, results, all_bullets):
    """Roll program results up to per-bullet statuses.

    A bullet PASSes only if all of its (non-SKIP) programs pass and at least
    one program actually ran; a known failure is a failure here. Bullets in the
    gap-analysis table with no programs are NOT-WRITTEN (per fork/process.md's
    scoreboard definition).
    """
    per_bullet = {}
    for prog in programs:
        per_bullet.setdefault(prog.bullet, []).append(prog)

    rollup = {}
    for bullet in all_bullets:
        progs = per_bullet.get(bullet)
        if not progs:
            rollup[bullet] = {
                "status": BULLET_NOT_WRITTEN,
                "gap_status": all_bullets[bullet],
                "programs": [],
            }
            continue
        statuses = [results[p.rel][0] for p in progs]
        if any(s in (*FAIL_STATUSES, KNOWN_FAIL) for s in statuses):
            status = BULLET_FAIL
        elif all(s == SKIP for s in statuses):
            status = BULLET_SKIP
        else:
            status = BULLET_PASS
        rollup[bullet] = {
            "status": status,
            "gap_status": all_bullets[bullet],
            "programs": [p.rel for p in progs],
        }
    # Programs pointing at bullets not present in the table (self-test
    # normally catches this, but keep the scoreboard honest anyway).
    for bullet, progs in per_bullet.items():
        if bullet not in rollup:
            rollup[bullet] = {
                "status": BULLET_FAIL,
                "gap_status": "UNKNOWN-BULLET",
                "programs": [p.rel for p in progs],
            }
    return rollup


def bullet_problems(programs, bullets):
    """Return a message for each program that contradicts the bullet table."""
    problems = []
    for prog in programs:
        if prog.bullet not in bullets:
            problems.append(
                f"bullet mismatch: {prog.rel}: CONFORMANCE-BULLET not in "
                f"{GAP_ANALYSIS.name} table:\n  {prog.bullet!r}"
            )
        elif prog.known_failure and bullets[prog.bullet] == "DONE":
            problems.append(
                f"{prog.rel}: a known failure, but {GAP_ANALYSIS.name} says "
                f"DONE for its bullet: {prog.bullet!r}"
            )
    return problems


def check_programs(programs_dir, filter_substr, bullets):
    """Return the programs, or None after printing what is wrong with them."""
    programs, errors = discover_programs(programs_dir, filter_substr)
    problems = [f"directive error: {e}" for e in errors]
    if not programs and not errors:
        problems.append("error: no programs found")
    problems += bullet_problems(programs, bullets)
    for problem in problems:
        print(problem, file=sys.stderr)
    return None if problems else programs


def discovery_self_check():
    """Exercise multi-unit discovery on synthetic tempdir fixtures.

    The tree may carry no multi-unit program at any given time, so
    --self-test builds its own fixtures (pure tempfile, deleted on exit)
    and runs discover_programs over them. Returns a list of failure
    strings; empty means OK.
    """
    failures = []

    def check(cond, what):
        if not cond:
            failures.append(f"discovery self-check: {what}")

    def run_fixture(files):
        with tempfile.TemporaryDirectory() as td:
            root = Path(td)
            for relpath, text in files.items():
                p = root / relpath
                p.parent.mkdir(parents=True, exist_ok=True)
                p.write_text(text, encoding="utf-8")
            return discover_programs(root, "")

    bullet = "// CONFORMANCE-BULLET: B\n"

    # 1. A valid mixed tree: one multi-unit program (with directives in
    # main.carbon, deliberately unsorted unit names, and a differential
    # oracle) next to a single-file program in the same category.
    programs, errors = run_fixture(
        {
            "cat/multi/zz_late.carbon": 'library "late";\n',
            "cat/multi/base.carbon": 'library "base";\n',
            "cat/multi/main.carbon": bullet
            + "// COMPILE-ARGS: --custom-flag\n"
            + "// EXPECT-STDOUT:\n//   42\n"
            + "fn Run() {}\n",
            "cat/multi/main.diff.cpp": "int main() {}\n",
            "cat/single.carbon": bullet + "fn Run() {}\n",
        }
    )
    check(not errors, f"valid fixture produced errors: {errors}")
    check(
        [p.rel for p in programs] == ["cat/multi", "cat/single.carbon"],
        f"unexpected programs: {[p.rel for p in programs]}",
    )
    if [p.rel for p in programs] == ["cat/multi", "cat/single.carbon"]:
        multi, single = programs
        check(
            [u.name for u in multi.units]
            == ["base.carbon", "zz_late.carbon", "main.carbon"],
            f"unit order wrong: {[u.name for u in multi.units]}",
        )
        check(multi.name == "cat_multi", f"bad name: {multi.name}")
        check(multi.bullet == "B", "main.carbon directives not parsed")
        check(
            multi.compile_args == ["--custom-flag"],
            "COMPILE-ARGS not parsed from main.carbon",
        )
        check(multi.expect_stdout == b"42\n", "EXPECT-STDOUT not parsed")
        check(
            multi.diff_cpp is not None and multi.diff_cpp.name == MAIN_DIFF_CPP,
            "main.diff.cpp not attached as the differential oracle",
        )
        check(
            len(single.units) == 1 and single.diff_cpp is None,
            "single-file program parsed wrong alongside a multi-unit one",
        )

    # 1b. CARBON-BUILD keeps its order and names each unit once.
    for names, ok in (
        ("main.carbon lib.carbon", True),
        ("main.carbon", False),
        ("main.carbon lib.carbon lib.carbon", False),
        ("main.carbon other.carbon", False),
        ("", False),
    ):
        programs, errors = run_fixture(
            {
                "cat/build/lib.carbon": 'library "l";\n',
                "cat/build/main.carbon": bullet
                + f"// CARBON-BUILD: {names}\nfn Run() {{}}\n",
            }
        )
        check(
            programs[0].carbon_build == names.split()
            if ok and programs
            else not ok and any("name each unit once" in e for e in errors),
            f"CARBON-BUILD: {names!r} parsed wrong: {errors}",
        )

    # 2. SKIP stays an in-file marker: honored from main.carbon.
    programs, errors = run_fixture(
        {
            "cat/skipped/main.carbon": bullet + "// SKIP: later\n",
            "cat/skipped/lib.carbon": 'library "l";\n',
        }
    )
    check(
        not errors
        and len(programs) == 1
        and programs[0].skip_reason == "later",
        "SKIP directive in main.carbon not honored",
    )

    # 2b. KNOWN-FAIL needs a way to fail and a reason, and excludes SKIP. No
    # program switches the verifier off.
    for directives, message in (
        ("// KNOWN-FAIL: later\n", "needs one of"),
        ("// KNOWN-FAIL: SKIP later\n", "needs one of"),
        ("// KNOWN-FAIL: UNEXPECTED-PASS later\n", "needs one of"),
        ("// KNOWN-FAIL: RUN-FAIL\n", "then a reason"),
        ("// SKIP: a\n// KNOWN-FAIL: RUN-FAIL b\n", "exclude each other"),
        ("// COMPILE-ARGS: --x --no-verify-llvm-ir\n", "LLVM verifier"),
        ("// COMPILE-ARGS: --verify-llvm-ir=false\n", "LLVM verifier"),
    ):
        text = bullet + directives + "fn Run() {}\n"
        programs, errors = run_fixture({"cat/known.carbon": text})
        check(
            not programs and any(message in e for e in errors),
            f"{directives!r} not rejected: {errors}",
        )

    # 2c. Every bullet is in the table, and one with a known failure is not
    # DONE there. A wrong header and an empty suite are errors too.
    known = bullet + "// KNOWN-FAIL: RUN-FAIL a defect\n"
    for text, table, want in (
        (known, {"B": "PARTIAL"}, True),
        (known, {"B": "DONE"}, False),
        (known, {"C": "PARTIAL"}, False),
        (bullet, {"B": "DONE"}, True),
        ("// EXPECT-EXIT: 0\n", {"B": "DONE"}, False),
        (None, {"B": "DONE"}, False),
    ):
        with tempfile.TemporaryDirectory() as td:
            if text is not None:
                (Path(td) / "p.carbon").write_text(text, encoding="utf-8")
            with contextlib.redirect_stderr(io.StringIO()):
                found = check_programs(Path(td), "", table) is not None
        check(found == want, f"{text!r} with {table}: {found}, not {want}")

    # 3. Directives in a library unit are rejected, not ignored.
    programs, errors = run_fixture(
        {
            "cat/p/main.carbon": bullet,
            "cat/p/lib.carbon": "// SKIP: nope\n" + 'library "l";\n',
        }
    )
    check(
        any("belong in main.carbon only" in e for e in errors),
        f"stray directive in a library unit not rejected: {errors}",
    )

    # 4. A main.carbon-only directory is rejected.
    programs, errors = run_fixture({"cat/p/main.carbon": bullet})
    check(
        any("at least one library unit" in e for e in errors),
        f"main-only directory not rejected: {errors}",
    )

    # 5. Program directories must be flat.
    programs, errors = run_fixture(
        {
            "cat/p/main.carbon": bullet,
            "cat/p/lib.carbon": 'library "l";\n',
            "cat/p/sub/extra.carbon": 'library "x";\n',
        }
    )
    check(
        any("must be flat" in e for e in errors),
        f"nested program directory not rejected: {errors}",
    )

    # 6. Only main.diff.cpp may sit in a program directory.
    programs, errors = run_fixture(
        {
            "cat/p/main.carbon": bullet,
            "cat/p/lib.carbon": 'library "l";\n',
            "cat/p/lib.diff.cpp": "int main() {}\n",
        }
    )
    check(
        any("only main.diff.cpp" in e for e in errors),
        f"stray .diff.cpp in a program directory not rejected: {errors}",
    )

    # 7. Unit files are consumed even when their directory fails
    # validation: they must not resurface as single-file programs (which
    # would show up as missing-directive errors for the library unit).
    check(
        not any(
            "lib.carbon" in e and "CONFORMANCE-BULLET" in e for e in errors
        ),
        "a unit of an invalid program directory leaked into single-file "
        "discovery",
    )

    # 8. Artifact-name collisions between a directory program and a
    # single-file program are rejected.
    programs, errors = run_fixture(
        {
            "cat/p/main.carbon": bullet,
            "cat/p/lib.carbon": 'library "l";\n',
            "cat/p.carbon": bullet + "fn Run() {}\n",
        }
    )
    check(
        any("collides with" in e for e in errors),
        f"name collision not rejected: {errors}",
    )

    # 9. --filter matches the program directory's relative path.
    with tempfile.TemporaryDirectory() as td:
        root = Path(td)
        for relpath, text in {
            "cat/multi/main.carbon": bullet,
            "cat/multi/lib.carbon": 'library "l";\n',
            "cat/other.carbon": bullet + "fn Run() {}\n",
        }.items():
            p = root / relpath
            p.parent.mkdir(parents=True, exist_ok=True)
            p.write_text(text, encoding="utf-8")
        programs, errors = discover_programs(root, "multi")
        check(
            not errors and [p.rel for p in programs] == ["cat/multi"],
            f"--filter over a multi-unit program broke: "
            f"{[p.rel for p in programs]}, {errors}",
        )

    # 10. main.carbon at the programs root is rejected.
    programs, errors = run_fixture({"main.carbon": bullet})
    check(
        any("programs root" in e for e in errors),
        f"root-level main.carbon not rejected: {errors}",
    )

    # Only a physical newline can start another directive. The expected
    # output can include any of the other separators splitlines recognizes.
    for separator in "\v\f\x1c\x1d\x1e\x85\u2028\u2029":
        payload = f"x{separator}// SKIP: literal{separator}"
        programs, errors = run_fixture(
            {
                "cat/multi/lib.carbon": f"// note{separator}// SKIP: text\n"
                + 'library "lib";\n',
                "cat/multi/main.carbon": bullet
                + f"// EXPECT-STDOUT:\n//   {payload}\n//   next\n"
                + "fn Run() {}\n",
            }
        )
        check(
            not errors
            and len(programs) == 1
            and programs[0].skip_reason is None
            and programs[0].expect_stdout == f"{payload}\nnext\n".encode(),
            f"lost literal {separator!r} in a comment: {errors}",
        )

    return failures


def directive_sync_self_check():
    """DIRECTIVE_PREFIXES must stay in sync with parse_directives.

    DIRECTIVE_PREFIXES drives the stray-directive rejection in non-main
    units (leading_comment_directives); parse_directives hardcodes the
    same prefixes in its dispatch ladder. This check guards the drift
    both ways: (a) the set of `"// NAME:"` string literals in
    parse_directives' source must equal DIRECTIVE_PREFIXES (a new elif
    branch without a DIRECTIVE_PREFIXES entry fails here), and (b) each
    DIRECTIVE_PREFIXES entry must have an observable parsing effect (an
    entry parse_directives silently ignores fails here). Returns a list
    of failure strings; empty means OK.
    """
    failures = []

    def check(cond, what):
        if not cond:
            failures.append(f"directive-prefix sync self-check: {what}")

    # (a) Source-derived sync: parse_directives spells every directive it
    # dispatches on as a quoted "// NAME:" literal (startswith + len()).
    source = inspect.getsource(parse_directives)
    recognized = set(re.findall(r'"(// [A-Z][A-Z-]*:)"', source))
    check(
        recognized == set(DIRECTIVE_PREFIXES),
        f"parse_directives recognizes {sorted(recognized)} but "
        f"DIRECTIVE_PREFIXES lists {sorted(DIRECTIVE_PREFIXES)}",
    )

    # (b) Behavioral: every listed prefix is genuinely parsed.
    with tempfile.TemporaryDirectory() as td:
        path = Path(td) / "prog.carbon"
        path.write_text(
            "// CONFORMANCE-BULLET: B\n"
            "// COMPILE-ARGS: --x\n"
            "// EXPECT-EXIT: 7\n"
            "// EXPECT-STDOUT:\n"
            "//   hi\n"
            "// SKIP: soon\n"
            "// KNOWN-FAIL: RUN-FAIL a defect\n"
            "// BUILD-SCRIPT: examples/x/test.sh --only y\n"
            "// CARBON-BUILD: prog.carbon\n"
            "fn Run() {}\n",
            encoding="utf-8",
        )
        prog = parse_directives(path, "prog.carbon")
    effects = {
        "// CONFORMANCE-BULLET:": prog.bullet == "B",
        "// COMPILE-ARGS:": prog.compile_args == ["--x"],
        "// EXPECT-EXIT:": prog.expect_exit == 7,
        "// EXPECT-STDOUT:": prog.expect_stdout == b"hi\n",
        "// SKIP:": prog.skip_reason == "soon",
        "// KNOWN-FAIL:": (prog.known_failure, prog.known_failure_reason)
        == (RUN_FAIL, "a defect"),
        # The combination guards (BUILD-SCRIPT with COMPILE-ARGS, SKIP with
        # KNOWN-FAIL) live in discovery, so this parse-only fixture may carry
        # all of them.
        "// BUILD-SCRIPT:": prog.build_script
        == ["examples/x/test.sh", "--only", "y"],
        "// CARBON-BUILD:": prog.carbon_build == ["prog.carbon"],
    }
    check(
        set(effects) == set(DIRECTIVE_PREFIXES),
        "this check's effect map drifted from DIRECTIVE_PREFIXES: "
        f"{sorted(set(effects) ^ set(DIRECTIVE_PREFIXES))}",
    )
    for prefix, effect_ok in effects.items():
        check(effect_ok, f"{prefix} directive was not parsed")
    return failures


def _write_stub_toolchain(stub_dir, stdout=b"42\n"):
    """Write an argv-recording stub `carbon` executable into stub_dir.

    The stub appends one JSON line per invocation to argv.jsonl next to
    itself, then fabricates outputs: `compile` writes a fake object for
    the LAST input (failing instead if that input's text contains
    STUB-COMPILE-FAIL, or STUB-ASSERTION, which prints a failed assertion);
    `link` and the C++ driver write a runnable fake binary
    that prints stdout (failing if the output name contains `linkfail`, or
    `unreachable`, which prints LLVM's message for that); the
    fake binary also records itself as kind "run". Returns
    (stub_path, log_path).
    """
    log_path = stub_dir / "argv.jsonl"
    run_bin_source = (
        f"#!{sys.executable}\n"
        "import json, sys\n"
        f"with open({str(log_path)!r}, 'a', encoding='utf-8') as f:\n"
        "    f.write(json.dumps({'kind': 'run', 'argv': sys.argv[1:]})"
        " + '\\n')\n"
        f"sys.stdout.buffer.write({stdout!r})\n"
    )
    stub_source = f"""#!{sys.executable}
import json
import sys
from pathlib import Path

LOG = {str(log_path)!r}
RUN_BIN = {run_bin_source!r}


def output_path(args):
    for arg in args:
        if arg.startswith("--output="):
            return Path(arg[len("--output="):])
    return None


def main():
    args = sys.argv[1:]
    sub = args[0] if args else ""
    with open(LOG, "a", encoding="utf-8") as f:
        f.write(json.dumps({{"kind": sub, "argv": args[1:]}}) + "\\n")
    if sub == "probe":
        return 0
    out = output_path(args[1:])
    if sub == "-std=c++17":
        out = Path(args[args.index("-o") + 1])
        sub = "link"
    if sub == "compile":
        target = Path(args[-1])
        if "STUB-COMPILE-FAIL" in target.read_text(encoding="utf-8"):
            sys.stderr.write(
                "stub: compile failure requested by %s\\n" % target.name
            )
            return 1
        if "STUB-ASSERTION" in target.read_text(encoding="utf-8"):
            sys.stderr.write("stub.cpp:1: f(): Assertion `false' failed.\\n")
            return 1
        out.write_text("stub object: %s\\n" % target.name, encoding="utf-8")
        return 0
    if sub in ("link", "build"):
        if "unreachable" in out.name:
            sys.stderr.write("UNREACHABLE executed at stub.cpp:1!\\n")
            return 1
        if "linkfail" in out.name or "buildfail" in out.name:
            sys.stderr.write("stub: link failure requested\\n")
            return 1
        out.write_text(RUN_BIN, encoding="utf-8")
        out.chmod(0o755)
        return 0
    sys.stderr.write("stub: unknown subcommand %r\\n" % sub)
    return 2


sys.exit(main())
"""
    stub = stub_dir / "carbon"
    stub.write_text(stub_source, encoding="utf-8")
    stub.chmod(0o755)
    return stub, log_path


def execution_self_check():
    """End-to-end coverage of the multi-unit EXECUTION path, stubbed.

    Drives main() (the real run path: discovery -> per-unit compile loop
    -> multi-object link -> run -> scoreboard) over a synthetic tempdir
    program tree against a stub `carbon` executable that records every
    argv line and fabricates outputs. No real toolchain, no network;
    everything lives in one TemporaryDirectory. Scenarios pinned:

      - PASS: per-unit objects on disk, one compile invocation per unit
        (ALL units on each command line, target last), one link naming
        all per-unit objects in unit order, `"units": N` in the
        scoreboard entry.
      - middle-unit COMPILE-FAIL: the detail names the unit, the compile
        loop stops at it, and no link is attempted.
      - LINK-FAIL: all units compile, exactly one link attempt, no run.
      - BUILD-SCRIPT PASS: the script (not the stub) runs from the given
        repository root with CARBON_TOOLCHAIN = the stub's directory (the
        toolchain_root fallback: the stub has no lib/carbon), CARBON = the
        stub path and CARBON_BUILD_DIR = <out>/build/<name>; its stdout is
        checked against EXPECT-STDOUT; `external_build` is true in the
        scoreboard entry; no stub compile/link/run happens for it.
      - BUILD-SCRIPT exit 2 -> COMPILE-FAIL; stdout `bye` against an
        expected `hi` -> OUTPUT-MISMATCH.
      - Byte-exact stdout against EXPECT-STDOUT and the C++ oracle.
      - CARBON-BUILD: one `carbon build` with the units in the order of the
        directive, and COMPILE-FAIL if it fails.
      - KNOWN-FAIL: a program that fails as its directive says does not fail
        the run, but its bullet; one that passes, or fails in another way,
        fails the run.

    Returns (failures, skip_reason): skip_reason is non-None when the
    platform cannot exec the stub script (for example a noexec temp
    mount), in which case the check is skipped gracefully.
    """
    failures = []

    def check(cond, what):
        if not cond:
            failures.append(f"execution self-check: {what}")

    bullet = next(iter(load_gap_analysis_bullets(GAP_ANALYSIS)))
    with tempfile.TemporaryDirectory() as td:
        root = Path(td)
        stub_dir = root / "stub"
        stub_dir.mkdir()
        stub, log_path = _write_stub_toolchain(stub_dir)
        try:
            rc, _, _, _ = run_cmd([stub, "probe"], timeout=30)
        except OSError as e:
            return [], f"cannot exec the stub toolchain: {e}"
        if rc != 0:
            return [], f"stub toolchain probe exited with {rc}"

        progs_dir = root / "programs"
        header = f"// CONFORMANCE-BULLET: {bullet}\n"
        files = {
            "exec/pass_multi/a_base.carbon": 'library "base";\n',
            "exec/pass_multi/b_mid.carbon": 'library "mid";\n',
            "exec/pass_multi/main.carbon": header
            + "// COMPILE-ARGS: --level=program\n"
            + "// EXPECT-STDOUT:\n//   42\nfn Run() {}\n",
            "exec/build_multi/a_base.carbon": 'library "base";\n',
            "exec/build_multi/main.carbon": header
            + "// COMPILE-ARGS: --level=program\n"
            + "// CARBON-BUILD: main.carbon a_base.carbon\n"
            + "// EXPECT-STDOUT:\n//   42\nfn Run() {}\n",
            "exec/buildfail.carbon": header
            + "// CARBON-BUILD: buildfail.carbon\nfn Run() {}\n",
            "exec/midfail/a_base.carbon": 'library "base";\n',
            # The marker sits after the first code line, so it is not a
            # leading-comment directive; the stub fails this unit.
            "exec/midfail/b_mid.carbon": (
                'library "mid";\n// STUB-COMPILE-FAIL\n'
            ),
            "exec/midfail/main.carbon": header + "fn Run() {}\n",
            "exec/linkfail_prog/a_base.carbon": 'library "base";\n',
            "exec/linkfail_prog/main.carbon": header + "fn Run() {}\n",
            # BUILD-SCRIPT programs: the scripts live under the temp root,
            # which main() is told is the repository root.
            "exec/build_pass.carbon": header
            + "// BUILD-SCRIPT: scripts/pass.sh --only y\n"
            + "// EXPECT-STDOUT:\n//   hi\nfn Run() {}\n",
            "exec/build_fail2.carbon": header
            + "// BUILD-SCRIPT: scripts/fail2.sh\nfn Run() {}\n",
            "exec/build_bye.carbon": header
            + "// BUILD-SCRIPT: scripts/bye.sh\n"
            + "// EXPECT-STDOUT:\n//   hi\nfn Run() {}\n",
        }
        known = {
            "known/compile.carbon": header
            + "// KNOWN-FAIL: COMPILE-FAIL the defect\n"
            + "// STUB-COMPILE-FAIL\nfn Run() {}\n",
            "known/assertion.carbon": header
            + "// KNOWN-FAIL: COMPILE-FAIL the defect\n"
            + "// STUB-ASSERTION\nfn Run() {}\n",
            "known/unreachable.carbon": header
            + "// KNOWN-FAIL: LINK-FAIL the defect\nfn Run() {}\n",
            "known/output.carbon": header
            + "// KNOWN-FAIL: OUTPUT-MISMATCH the defect\n"
            + "// EXPECT-STDOUT:\n//   41\nfn Run() {}\n",
        }
        fixed = {
            "fixed/passes.carbon": header
            + "// KNOWN-FAIL: RUN-FAIL the defect\nfn Run() {}\n",
        }
        other = {
            "other/compile.carbon": header
            + "// KNOWN-FAIL: RUN-FAIL the defect\n"
            + "// STUB-COMPILE-FAIL\nfn Run() {}\n",
        }
        for relpath, text in files.items():
            path = progs_dir / relpath
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(text, encoding="utf-8")

        # --- KNOWN-FAIL, in a tree and a run of its own for each case. ---
        for case, case_files, want_rc, want_status, want_details in (
            (
                "known",
                known,
                0,
                KNOWN_FAIL,
                {
                    # What was observed, and what is known about it.
                    "known/compile.carbon": (
                        "COMPILE-FAIL: compile exited with 1; known: the defect"
                    ),
                    "known/assertion.carbon": (
                        "COMPILE-FAIL: compile exited with 1 by an assertion "
                        "that the toolchain of the gate does not have; "
                        "known: the defect"
                    ),
                    "known/unreachable.carbon": (
                        "LINK-FAIL: link exited with 1 by an assertion "
                        "that the toolchain of the gate does not have; "
                        "known: the defect"
                    ),
                    "known/output.carbon": (
                        "OUTPUT-MISMATCH: stdout does not match EXPECT-STDOUT; "
                        "known: the defect"
                    ),
                },
            ),
            (
                "fixed",
                fixed,
                1,
                UNEXPECTED_PASS,
                {"fixed/passes.carbon": "it passes now: remove its KNOWN-FAIL"},
            ),
            (
                "other",
                other,
                1,
                COMPILE_FAIL,
                {
                    "other/compile.carbon": (
                        "compile exited with 1; its KNOWN-FAIL says RUN-FAIL"
                    )
                },
            ),
        ):
            for relpath, text in case_files.items():
                path = root / case / relpath
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_text(text, encoding="utf-8")
            case_out = root / f"{case}_out"
            command = ["--toolchain", str(stub), "--programs", str(root / case)]
            with contextlib.redirect_stdout(io.StringIO()):
                rc = main([*command, "--out", str(case_out)])
            check(rc == want_rc, f"{case}: main() exited {rc}, not {want_rc}")
            board = json.loads((case_out / "scoreboard.json").read_text())
            details = {e["path"]: e["detail"] for e in board["programs"]}
            check(
                details == want_details,
                f"{case}: details {details}, expected {want_details}",
            )
            check(
                board["totals"][want_status] == len(case_files),
                f"{case}: totals {board['totals']}",
            )
            check(
                board["bullets"][bullet]["status"] == BULLET_FAIL,
                f"{case}: a known failure must fail its bullet: "
                f"{board['bullets'][bullet]}",
            )
        log_path.unlink()
        env_record = root / "env.json"
        scripts = {
            # Records its arguments, working directory and the three
            # environment variables, then prints `hi`.
            "scripts/pass.sh": (
                f"#!{sys.executable}\n"
                "import json, os, sys\n"
                f"with open({str(env_record)!r}, 'w', encoding='utf-8') as f:\n"
                "    json.dump({'argv': sys.argv[1:], 'cwd': os.getcwd(),"
                " 'env': {k: os.environ.get(k) for k in"
                " ('CARBON_TOOLCHAIN', 'CARBON', 'CARBON_BUILD_DIR')}}, f)\n"
                "sys.stdout.write('hi\\n')\n"
            ),
            "scripts/fail2.sh": (
                f"#!{sys.executable}\n"
                "import sys\n"
                "sys.stderr.write('stub build script: compile failed\\n')\n"
                "sys.exit(2)\n"
            ),
            "scripts/bye.sh": (
                f"#!{sys.executable}\nimport sys\nsys.stdout.write('bye\\n')\n"
            ),
        }
        for relpath, text in scripts.items():
            path = root / relpath
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(text, encoding="utf-8")
            path.chmod(0o755)

        out_dir = root / "out"
        with contextlib.redirect_stdout(io.StringIO()):
            rc = main(
                [
                    "--toolchain",
                    str(stub),
                    "--programs",
                    str(progs_dir),
                    "--out",
                    str(out_dir),
                    "--repo-root",
                    str(root),
                    "--extra-compile-arg=--level=run",
                ]
            )
        check(rc == 1, f"main() exited {rc}, expected 1 (5 failing programs)")

        scoreboard_path = out_dir / "scoreboard.json"
        check(scoreboard_path.is_file(), "scoreboard.json not written")
        entries = {}
        if scoreboard_path.is_file():
            scoreboard = json.loads(scoreboard_path.read_text(encoding="utf-8"))
            entries = {e["path"]: e for e in scoreboard["programs"]}

        records = []
        if log_path.is_file():
            records = [
                json.loads(line)
                for line in log_path.read_text(encoding="utf-8").splitlines()
            ]
        records = [r for r in records if r["kind"] != "probe"]
        compiles = [r for r in records if r["kind"] == "compile"]
        links = [r for r in records if r["kind"] == "link"]
        runs = [r for r in records if r["kind"] == "run"]

        def out_name(record):
            for arg in record["argv"]:
                if arg.startswith("--output="):
                    return Path(arg[len("--output=") :]).name
            return ""

        # --- PASS: per-unit objects + N-object link + `units` key. ---
        entry = entries.get("exec/pass_multi", {})
        check(
            entry.get("status") == PASS,
            f"exec/pass_multi: {entry.get('status')} "
            f"({entry.get('detail')}), expected PASS",
        )
        check(
            entry.get("units") == 3,
            f"exec/pass_multi scoreboard units = {entry.get('units')!r}, "
            f"expected 3",
        )
        pass_objs = [
            "exec_pass_multi.a_base.o",
            "exec_pass_multi.b_mid.o",
            "exec_pass_multi.main.o",
        ]
        for obj in pass_objs:
            check(
                (out_dir / "obj" / obj).is_file(),
                f"per-unit object missing: obj/{obj}",
            )
        pass_compiles = [
            r for r in compiles if out_name(r).startswith("exec_pass_multi.")
        ]
        check(
            [out_name(r) for r in pass_compiles] == pass_objs,
            f"per-unit compile invocations wrong: "
            f"{[out_name(r) for r in pass_compiles]}",
        )
        for record in pass_compiles:
            levels = [a for a in record["argv"] if a.startswith("--level=")]
            check(
                levels == ["--level=run", "--level=program"],
                f"the program's own flags must come last: {levels}",
            )
            inputs = [
                Path(a).name for a in record["argv"] if not a.startswith("--")
            ]
            check(
                sorted(inputs)
                == ["a_base.carbon", "b_mid.carbon", "main.carbon"],
                f"a compile line must carry ALL units: {inputs}",
            )
            target = (
                out_name(record)[len("exec_pass_multi.") : -len(".o")]
                + ".carbon"
            )
            check(
                inputs and inputs[-1] == target,
                f"target unit not last on its compile line: "
                f"{inputs} (target {target})",
            )
        pass_links = [r for r in links if out_name(r) == "exec_pass_multi"]
        check(
            len(pass_links) == 1,
            f"expected exactly one link for exec/pass_multi, "
            f"got {len(pass_links)}",
        )
        if pass_links:
            objs = [
                Path(a).name
                for a in pass_links[0]["argv"]
                if not a.startswith("--")
            ]
            check(
                objs == pass_objs,
                f"link must name all per-unit objects in unit order: {objs}",
            )

        # --- CARBON-BUILD: one command, with the units in the given order. ---
        check(
            entries.get("exec/build_multi", {}).get("status") == PASS
            and entries.get("exec/buildfail.carbon", {}).get("status")
            == COMPILE_FAIL,
            f"CARBON-BUILD status: {entries.get('exec/build_multi')}, "
            f"{entries.get('exec/buildfail.carbon')}",
        )
        own = [r for r in records if out_name(r).startswith("exec_build_multi")]
        check(
            [r["kind"] for r in own] == ["build"]
            and [Path(a).name for a in own[0]["argv"]]
            == [
                "--level=run",
                "--level=program",
                "exec_build_multi",
                "main.carbon",
                "a_base.carbon",
            ],
            f"CARBON-BUILD must run one `carbon build`: {own}",
        )

        # --- Middle-unit COMPILE-FAIL: unit named, no link attempted. ---
        entry = entries.get("exec/midfail", {})
        check(
            entry.get("status") == COMPILE_FAIL,
            f"exec/midfail: {entry.get('status')}, expected COMPILE-FAIL",
        )
        check(
            "unit b_mid.carbon" in entry.get("detail", ""),
            f"COMPILE-FAIL detail must name the failing unit: "
            f"{entry.get('detail')!r}",
        )
        mid_compiles = [
            out_name(r)
            for r in compiles
            if out_name(r).startswith("exec_midfail.")
        ]
        check(
            mid_compiles == ["exec_midfail.a_base.o", "exec_midfail.b_mid.o"],
            f"compile loop must stop AT the failing middle unit: "
            f"{mid_compiles}",
        )
        check(
            not any(out_name(r) == "exec_midfail" for r in links),
            "COMPILE-FAIL must not attempt a link",
        )

        # --- LINK-FAIL: all units compiled, one link attempt, no run. ---
        entry = entries.get("exec/linkfail_prog", {})
        check(
            entry.get("status") == LINK_FAIL,
            f"exec/linkfail_prog: {entry.get('status')}, expected LINK-FAIL",
        )
        linkfail_compiles = [
            out_name(r)
            for r in compiles
            if out_name(r).startswith("exec_linkfail_prog.")
        ]
        check(
            linkfail_compiles
            == ["exec_linkfail_prog.a_base.o", "exec_linkfail_prog.main.o"],
            f"LINK-FAIL program must compile all units: {linkfail_compiles}",
        )
        check(
            sum(1 for r in links if out_name(r) == "exec_linkfail_prog") == 1,
            "LINK-FAIL program must attempt exactly one link",
        )
        check(
            len(runs) == 2,
            f"exactly two binary runs expected (the PASS programs), "
            f"got {len(runs)}",
        )

        # --- BUILD-SCRIPT PASS: the script ran, with the contract's
        # environment, from the repository root; no stub involvement. ---
        entry = entries.get("exec/build_pass.carbon", {})
        check(
            entry.get("status") == PASS,
            f"exec/build_pass: {entry.get('status')} "
            f"({entry.get('detail')}), expected PASS",
        )
        check(
            entry.get("external_build") is True,
            f"exec/build_pass scoreboard external_build = "
            f"{entry.get('external_build')!r}, expected True",
        )
        check(env_record.is_file(), "build script pass.sh did not run")
        if env_record.is_file():
            record = json.loads(env_record.read_text(encoding="utf-8"))
            check(
                record.get("argv") == ["--only", "y"],
                f"build script arguments wrong: {record.get('argv')}",
            )
            check(
                Path(record.get("cwd", "")).resolve() == root.resolve(),
                f"build script must run from the repository root: "
                f"{record.get('cwd')}",
            )
            env = record.get("env", {})
            check(
                env.get("CARBON_TOOLCHAIN") == str(stub_dir),
                f"CARBON_TOOLCHAIN = {env.get('CARBON_TOOLCHAIN')!r}, "
                f"expected the stub's directory {str(stub_dir)!r}",
            )
            check(
                env.get("CARBON") == str(stub.resolve()),
                f"CARBON = {env.get('CARBON')!r}, expected the stub path",
            )
            check(
                env.get("CARBON_BUILD_DIR")
                == str(out_dir / "build" / "exec_build_pass"),
                f"CARBON_BUILD_DIR = {env.get('CARBON_BUILD_DIR')!r}",
            )
        check(
            not any("exec_build_pass" in out_name(r) for r in records),
            "a BUILD-SCRIPT program must not reach the stub toolchain",
        )

        # --- BUILD-SCRIPT exit 2 -> COMPILE-FAIL. ---
        entry = entries.get("exec/build_fail2.carbon", {})
        check(
            entry.get("status") == COMPILE_FAIL,
            f"exec/build_fail2: {entry.get('status')}, expected COMPILE-FAIL",
        )
        check(
            "exited with 2" in entry.get("detail", ""),
            f"COMPILE-FAIL detail must name the exit code: "
            f"{entry.get('detail')!r}",
        )

        # --- BUILD-SCRIPT wrong stdout -> OUTPUT-MISMATCH. ---
        entry = entries.get("exec/build_bye.carbon", {})
        check(
            entry.get("status") == OUTPUT_MISMATCH,
            f"exec/build_bye: {entry.get('status')}, expected OUTPUT-MISMATCH",
        )

        # Text mode would fold CRLF to LF and replace different invalid
        # bytes with the same character. Check all three sources of stdout.
        path = root / "bytes.carbon"
        path.write_text(
            header + "// EXPECT-STDOUT:\n//   42\n", encoding="utf-8"
        )
        prog = parse_directives(path, path.name)
        timeouts = {"compile": 30, "link": 30, "run": 30}
        stub, _ = _write_stub_toolchain(stub_dir, b"42\r\n")
        status, _ = execute_program(prog, stub, None, out_dir, timeouts)
        check(status == OUTPUT_MISMATCH, f"Carbon CRLF: {status}")
        # Run the same binary through the external build path.
        prog.build_script = [str(out_dir / "bin" / prog.name)]
        status, _ = execute_program(prog, stub, None, out_dir, timeouts)
        check(status == OUTPUT_MISMATCH, f"build script CRLF: {status}")

        # CRLF delimits source lines. A Unicode separator within a literal
        # must survive, and a binary printing only the prefix must fail.
        payload = "a\u2028b\x85c\fd"
        source = header + f"// EXPECT-STDOUT:\n//   {payload}\nfn Run() {{}}\n"
        path.write_bytes(source.replace("\n", "\r\n").encode("utf-8"))
        prog = parse_directives(path, path.name)
        check(program_body(path) == "fn Run() {}\n", "header leaked into body")
        for output, expected in (
            (f"{payload}\n".encode("utf-8"), PASS),
            (b"a\n", OUTPUT_MISMATCH),
        ):
            stub, _ = _write_stub_toolchain(stub_dir, output)
            status, _ = execute_program(prog, stub, None, out_dir, timeouts)
            check(status == expected, f"{output!r}: {status}, want {expected}")

        cpp_dir = root / "cpp"
        cpp_dir.mkdir()
        path.write_text(header + "fn Run() {}\n", encoding="utf-8")
        prog = parse_directives(path, path.name)
        prog.diff_cpp = path.with_suffix(".diff.cpp")
        prog.diff_cpp.touch()
        for carbon_out, cpp_out, expected in (
            (b"42\r\n", b"42\n", DIFF_MISMATCH),
            (b"\xff", b"\xfe", DIFF_MISMATCH),
            (b"\xff\r", b"\\xff\\r", DIFF_MISMATCH),
            (b"\xff", b"\xff", PASS),
        ):
            stub, _ = _write_stub_toolchain(stub_dir, carbon_out)
            clangxx, _ = _write_stub_toolchain(cpp_dir, cpp_out)
            status, detail = execute_program(
                prog, stub, clangxx, out_dir, timeouts
            )
            check(
                status == expected
                and (status == PASS or "stdout differs" in detail),
                f"{carbon_out!r} vs {cpp_out!r}: {status} {detail}",
            )
            if cpp_out == b"\\xff\\r":
                report = (out_dir / "logs" / f"{prog.name}.log").read_text(
                    encoding="utf-8"
                )
                check(
                    "=== carbon stdout ===\n\\xff\\r\n" in report
                    and "=== c++ stdout ===\n\\\\xff\\\\r\n" in report,
                    f"indistinguishable stdout in log: {report!r}",
                )
    return failures, None


def leading_comment_block_end(lines):
    """Index of the first code line of a file: the first non-blank line
    that does not start with `//` (parse_directives' notion of where the
    leading comment block ends). Returns len(lines) for a file of comments.
    """
    for i, line in enumerate(lines):
        stripped = line.strip()
        if stripped == "":
            continue
        if not stripped.startswith("//"):
            return i
    return len(lines)


def program_body(path):
    """A file's text after its leading comment block."""
    lines = source_lines(path)
    return "\n".join(lines[leading_comment_block_end(lines) :])


def build_script_self_check(programs, root=REPO_ROOT):
    """The identity rule for BUILD-SCRIPT programs.

    A promoted program must BE a file its script builds: its body (the
    text after the leading comment block, so the directive header does not
    count) must be byte-identical to the body of exactly one `.carbon` file
    under the script's directory tree, each file stripped of its own
    leading comment block (the license header). Drift between the program
    and the example fails here. Also re-checks that the script exists and
    is executable. Returns a list of failure strings; empty means OK.
    """
    failures = []
    for prog in programs:
        if prog.build_script is None:
            continue
        script = root / prog.build_script[0]
        if not script.is_file() or not os.access(script, os.X_OK):
            failures.append(
                f"build-script self-check: {prog.rel}: "
                f"{prog.build_script[0]} is missing or not executable"
            )
            continue
        body = program_body(prog.path)
        matches = [
            candidate.relative_to(root).as_posix()
            for candidate in sorted(script.parent.rglob("*.carbon"))
            if program_body(candidate) == body
        ]
        if len(matches) != 1:
            failures.append(
                f"build-script self-check: {prog.rel}: the program body "
                f"must be byte-identical to exactly one .carbon file under "
                f"{script.parent.relative_to(root).as_posix()}/ (after each "
                f"file's leading comment block); found {len(matches)}: "
                f"{matches}"
            )
    return failures


def evaluator_samples_self_check(root=REPO_ROOT):
    """Runs EV-1's sample checker, fork/evaluator/check_samples.py, which
    prints its own `check_samples:` line: every code block of the evaluator
    guides must equal the program or fixture it is transcribed into
    (fork/evaluator/plan.md section 2.E.4). Prints the self-check line and
    returns True when the checker reports no error.
    """
    path = root / "fork" / "evaluator" / "check_samples.py"
    spec = importlib.util.spec_from_file_location("check_samples", path)
    if spec is None or spec.loader is None:
        ok = False
    else:
        module = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(module)
        ok = module.main() == 0
    print(f"evaluator-samples self-check: {'OK' if ok else 'ERRORS'}")
    return ok


def designdocs_samples_self_check(root=REPO_ROOT):
    """Runs DD-1's sample checker, fork/designdocs/check_samples.py, without
    `--toolchain`, which prints its own `check_samples:` line: every code
    block of the design pages DD-1 wrote must equal the program or fixture it
    is transcribed into, every quote must occur in its section, and
    docs/design/ must pass the W2 placeholder rule (fork/designdocs/plan.md
    D-DD-6). Prints the self-check line and returns True when the checker
    reports no error.
    """
    path = root / "fork" / "designdocs" / "check_samples.py"
    spec = importlib.util.spec_from_file_location("check_samples", path)
    if spec is None or spec.loader is None:
        ok = False
    else:
        module = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(module)
        ok = module.main([]) == 0
    print(f"designdocs-samples self-check: {'OK' if ok else 'ERRORS'}")
    return ok


def causes_failures(text, programs_dir):
    """What is wrong with `text`, the contents of fork/causes.toml.

    Each line has one of the forms below, each program exists and is listed
    once, and `needs` names causes. This reads the lines itself, because the
    Python of the lint job (3.10) has no `tomllib`. Returns a list of failure
    strings; empty means OK.
    """
    failures = []
    keys_of = {}
    cause_of = {}
    needs = []
    name = None
    in_programs = False
    for number, line in enumerate(text.splitlines(), 1):
        where = f"causes.toml:{number}: "
        if in_programs:
            if line == "]":
                in_programs = False
            elif match := re.fullmatch(r'    "([^"]+)",', line):
                program = match[1]
                path = programs_dir / program
                # Beside a main.carbon, no other file is a program.
                if (
                    not path.is_file()
                    or path.suffix != ".carbon"
                    or (
                        path.name != MAIN_UNIT
                        and (path.parent / MAIN_UNIT).exists()
                    )
                ):
                    failures.append(f"{where}no program {program}")
                if program in cause_of:
                    failures.append(
                        f"{where}{program} is in [{cause_of[program]}] too"
                    )
                cause_of[program] = name
            else:
                failures.append(f"{where}not a program: {line!r}")
        elif match := re.fullmatch(r"\[([a-z0-9-]+)\]", line):
            name = match[1]
            if name in keys_of:
                failures.append(f"{where}a second [{name}]")
            keys_of[name] = []
        elif match := re.fullmatch(
            r'(what|where) = "[^"\\]+"|(needs) = \[(("[^"]+"(, |(?=\])))*)\]'
            r"|(programs) = \[",
            line,
        ):
            keys_of.setdefault(name, []).append(
                match[1] or match[2] or match[6]
            )
            in_programs = bool(match[6])
            for need in re.findall(r'"([^"]+)"', match[3] or ""):
                needs.append((where, need))
        elif line and not line.startswith("#"):
            failures.append(f"{where}not a line of a cause: {line!r}")
    if in_programs:
        failures.append(f"causes.toml: the programs of [{name}] have no end")
    for name, keys in keys_of.items():
        expected = ["what", "where", "needs", "programs"]
        if name == "isolated":
            expected = ["programs"]
        if keys != expected:
            failures.append(f"causes.toml: [{name}] has {keys}, not {expected}")
    for where, need in needs:
        if need not in keys_of or need == "isolated":
            failures.append(f"{where}no cause [{need}]")
    return failures


def causes_self_check(programs_dir):
    """Check fork/causes.toml, and that the check finds each kind of mistake."""
    failures = []
    with tempfile.TemporaryDirectory() as td:
        (Path(td) / "a.carbon").write_text("")
        (Path(td) / "a.diff.cpp").write_text("")
        (Path(td) / "d").mkdir()
        (Path(td) / "d" / "main.carbon").write_text("")
        (Path(td) / "d" / "unit.carbon").write_text("")
        cause = '[c]\nwhat = "w"\nwhere = "w"\nneeds = []\nprograms = [\n'
        a = '    "a.carbon",\n'
        for text, message in (
            (cause + a + "]\n", None),
            (cause + a + "=======\n]\n", "not a program"),
            (cause + a + "]\n<<<<<<< HEAD\n", "not a line of a cause"),
            (cause + a, "have no end"),
            (cause + '    "d/main.carbon",\n]\n', None),
            (cause + '    "b.carbon",\n]\n', "no program b.carbon"),
            (cause + '    "a.diff.cpp",\n]\n', "no program a.diff.cpp"),
            (cause + '    "d/unit.carbon",\n]\n', "no program d/unit.carbon"),
            (cause + a + a + "]\n", "is in [c] too"),
            (cause + a + "]\n" + cause + "]\n", "a second [c]"),
            (cause.replace("[]", '["c", "c"]') + a + "]\n", None),
            (cause.replace("[]", '["d"]') + a + "]\n", "no cause [d]"),
            (cause.replace("[]", '["isolated"]') + a + "]\n", "no cause ["),
            ("[c]\nprograms = [\n]\n", "[c] has ['programs']"),
        ):
            found = causes_failures(text, Path(td))
            if (message is None and found) or (
                message is not None
                and (len(found) != 1 or message not in found[0])
            ):
                failures.append(
                    f"causes self-check: {text!r} gives {found}, "
                    f"not {message!r}"
                )
    return failures + causes_failures(CAUSES.read_text("utf-8"), programs_dir)


def self_test(programs_dir, filter_substr):
    """Validate all program headers + bullet names without a toolchain."""
    ok = True
    if not GAP_ANALYSIS.exists():
        print(
            f"error: gap analysis not found at {GAP_ANALYSIS}", file=sys.stderr
        )
        return 1
    # The discovery logic itself gets coverage first (synthetic fixtures;
    # independent of the real programs tree).
    discovery_failures = discovery_self_check()
    for failure in discovery_failures:
        ok = False
        print(failure, file=sys.stderr)
    print(
        "multi-unit discovery self-check: "
        f"{'OK' if not discovery_failures else 'ERRORS'}"
    )
    # DIRECTIVE_PREFIXES must match what parse_directives recognizes.
    sync_failures = directive_sync_self_check()
    for failure in sync_failures:
        ok = False
        print(failure, file=sys.stderr)
    print(
        "directive-prefix sync self-check: "
        f"{'OK' if not sync_failures else 'ERRORS'}"
    )
    # The multi-unit EXECUTION path (per-unit compile loop + multi-object
    # link) end-to-end against a stub toolchain: PASS / middle-unit
    # COMPILE-FAIL / LINK-FAIL.
    exec_failures, exec_skip = execution_self_check()
    if exec_skip is not None:
        print(f"execution-path self-check: SKIPPED ({exec_skip})")
    else:
        for failure in exec_failures:
            ok = False
            print(failure, file=sys.stderr)
        print(
            "execution-path self-check: "
            f"{'OK' if not exec_failures else 'ERRORS'}"
        )
    bullets = load_gap_analysis_bullets(GAP_ANALYSIS)
    if not bullets:
        print(f"error: no bullets parsed from {GAP_ANALYSIS}", file=sys.stderr)
        return 1
    programs = check_programs(programs_dir, filter_substr, bullets)
    if programs is None:
        return 1
    # BUILD-SCRIPT programs must be byte-identical to a file their script
    # builds (the identity rule), so the promoted program proves the
    # example and not a retyped copy.
    build_failures = build_script_self_check(programs)
    for failure in build_failures:
        ok = False
        print(failure, file=sys.stderr)
    print(
        f"build-script self-check: {'OK' if not build_failures else 'ERRORS'}"
    )
    # fork/causes.toml names files of the whole tree.
    if not filter_substr:
        cause_failures = causes_self_check(programs_dir)
        for failure in cause_failures:
            ok = False
            print(failure, file=sys.stderr)
        print(f"causes self-check: {'OK' if not cause_failures else 'ERRORS'}")
    # The evaluator guides' samples must equal their programs (EV-1); the
    # checker reads whole pages, so a filtered run skips it.
    if not filter_substr and not evaluator_samples_self_check():
        ok = False
    # The design pages' samples must equal their programs and fixtures
    # (DD-1, D-DD-6); the checker reads whole pages, so a filtered run skips
    # it.
    if not filter_substr and not designdocs_samples_self_check():
        ok = False
    print(
        f"self-test: {len(programs)} programs parsed, "
        f"{len(bullets)} bullets in table, "
        f"{'OK' if ok else 'ERRORS'}"
    )
    if ok:
        width = max(len(p.rel) for p in programs)
        for prog in programs:
            marks = []
            if prog.skip_reason:
                marks.append(f"SKIP: {prog.skip_reason}")
            if prog.known_failure:
                marks.append(
                    f"KNOWN-FAIL: {prog.known_failure} "
                    f"{prog.known_failure_reason}"
                )
            if prog.expect_stdout is not None:
                marks.append(
                    f"stdout: {len(prog.expect_stdout.splitlines())} lines"
                )
            if prog.diff_cpp is not None:
                marks.append("diff: C++")
            if prog.build_script is not None:
                marks.append("build: " + " ".join(prog.build_script))
            if prog.compile_args:
                marks.append("args: " + " ".join(prog.compile_args))
            if len(prog.units) > 1:
                marks.append(f"units: {len(prog.units)}")
            marks.append(f"exit: {prog.expect_exit}")
            print(
                f"  {prog.rel:<{width}}  ->  {prog.bullet}  "  # noqa: E501
                f"[{'; '.join(marks)}]"
            )
    return 0 if ok else 1


def print_table(programs, results, rollup, totals):
    print()
    print("=== programs ===")
    width = max((len(p.rel) for p in programs), default=10)
    for prog in programs:
        status, detail = results[prog.rel]
        line = f"  {status:<16} {prog.rel:<{width}}"
        if detail:
            line += f"  ({detail})"
        print(line)

    print()
    print("=== per-bullet rollup (bullet PASSes iff all its programs pass) ===")
    exercised = {
        b: r for b, r in rollup.items() if r["status"] != BULLET_NOT_WRITTEN
    }
    bwidth = max((len(b) for b in exercised), default=10)
    for bullet, r in exercised.items():
        print(
            f"  {r['status']:<12} {bullet:<{bwidth}}  "
            f"[gap: {r['gap_status']}; {len(r['programs'])} program(s)]"
        )
    not_written = sum(
        1 for r in rollup.values() if r["status"] == BULLET_NOT_WRITTEN
    )

    print()
    print("=== totals ===")
    for key in ALL_STATUSES:
        print(f"  {key:<16} {totals[key]}")
    bullet_pass = sum(1 for r in rollup.values() if r["status"] == BULLET_PASS)
    bullet_fail = sum(1 for r in rollup.values() if r["status"] == BULLET_FAIL)
    print(
        f"  bullets: {bullet_pass} PASS, {bullet_fail} FAIL, "
        f"{len(exercised) - bullet_pass - bullet_fail} SKIP, "
        f"{not_written} NOT-WRITTEN "
        f"(of {len(rollup)} in the gap-analysis table)"
    )


def main(argv=None):
    parser = argparse.ArgumentParser(
        description="Carbon 0.1 execution-conformance runner"
    )
    parser.add_argument(
        "--toolchain",
        type=Path,
        help="path to the `carbon` busybox binary of an "
        "installed toolchain tree",
    )
    parser.add_argument(
        "--filter",
        default="",
        help="only run programs whose relative path contains this substring",
    )
    parser.add_argument(
        "--out",
        type=Path,
        default=SCRIPT_DIR / "out",
        help="output directory for scoreboard.json, logs/, "
        "obj/, bin/ (default: fork/conformance/out)",
    )
    parser.add_argument(
        "--programs",
        type=Path,
        default=DEFAULT_PROGRAMS_DIR,
        help="programs directory (default: fork/conformance/programs)",
    )
    parser.add_argument(
        "--repo-root",
        type=Path,
        default=REPO_ROOT,
        help="repository root that BUILD-SCRIPT paths resolve against and "
        "that the scripts run from (default: the checkout holding this "
        "runner; --self-test points it at a fixture tree)",
    )
    parser.add_argument(
        "--self-test",
        action="store_true",
        help="parse all program headers and validate bullet "
        "names against fork/gap-analysis.md, then exit "
        "(no toolchain needed)",
    )
    parser.add_argument(
        "--compile-timeout",
        type=int,
        default=300,
        help="seconds per compile (default 300)",
    )
    parser.add_argument(
        "--link-timeout",
        type=int,
        default=1800,
        help="seconds per link; the first link builds "
        "runtimes on demand and is slow (default 1800)",
    )
    parser.add_argument(
        "--run-timeout",
        type=int,
        default=30,
        help="seconds per program execution (default 30)",
    )
    parser.add_argument(
        "--extra-compile-arg",
        action="append",
        default=[],
        help="extra argument forwarded to every `carbon compile` invocation "
        "(repeatable, for example --extra-compile-arg=--optimize=speed)",
    )
    args = parser.parse_args(argv)

    if not args.programs.is_dir():
        print(
            f"error: programs directory not found: {args.programs}",
            file=sys.stderr,
        )
        return 2

    if args.self_test:
        return self_test(args.programs, args.filter)

    if not args.toolchain:
        parser.error("--toolchain is required (or use --self-test)")
    toolchain = args.toolchain.resolve()
    if not toolchain.is_file():
        print(
            f"error: toolchain binary not found: {toolchain}", file=sys.stderr
        )
        return 2

    bullets = load_gap_analysis_bullets(GAP_ANALYSIS)
    programs, errors = discover_programs(
        args.programs, args.filter, root=args.repo_root
    )
    if errors:
        for e in errors:
            print(f"directive error: {e}", file=sys.stderr)
        return 2
    if not programs:
        print("error: no programs matched", file=sys.stderr)
        return 2

    out_dir = args.out
    out_dir.mkdir(parents=True, exist_ok=True)
    timeouts = {
        "compile": args.compile_timeout,
        "link": args.link_timeout,
        "run": args.run_timeout,
    }

    clangxx = find_clangxx(toolchain)

    results = {}
    started = time.time()
    for prog in programs:
        status, detail = execute_program(
            prog,
            toolchain,
            clangxx,
            out_dir,
            timeouts,
            args.repo_root,
            extra_compile_args=args.extra_compile_arg,
        )
        status, detail = judge_known_failure(prog, status, detail)
        results[prog.rel] = (status, detail)
        line = f"[{status}] {prog.rel}"
        if detail:
            line += f" ({detail})"
        print(line, flush=True)

    totals = {k: 0 for k in ALL_STATUSES}
    for status, _ in results.values():
        totals[status] += 1

    rollup = rollup_bullets(programs, results, bullets)

    scoreboard = {
        "generated": datetime.now(timezone.utc).isoformat(),
        "toolchain": str(toolchain),
        **(
            {"extra_compile_args": list(args.extra_compile_arg)}
            if args.extra_compile_arg
            else {}
        ),
        "elapsed_seconds": round(time.time() - started, 1),
        "totals": totals,
        "programs": [
            {
                "path": prog.rel,
                "bullet": prog.bullet,
                "status": results[prog.rel][0],
                "detail": results[prog.rel][1],
                "differential": prog.diff_cpp is not None,
                "external_build": prog.build_script is not None,
                # `units` appears for multi-unit programs only, so
                # single-file entries stay byte-identical to before the
                # multi-unit harness slice (W69h).
                **({"units": len(prog.units)} if len(prog.units) > 1 else {}),
            }
            for prog in programs
        ],
        "bullets": rollup,
    }
    scoreboard_path = out_dir / "scoreboard.json"
    scoreboard_path.write_text(
        json.dumps(scoreboard, indent=2) + "\n", encoding="utf-8"
    )

    print_table(programs, results, rollup, totals)
    print(f"\nscoreboard: {scoreboard_path}")
    failures = sum(totals[s] for s in FAIL_STATUSES)
    if failures:
        print(f"logs for failures: {out_dir / 'logs'}")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
