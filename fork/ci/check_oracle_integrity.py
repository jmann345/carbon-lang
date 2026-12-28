#!/usr/bin/env python3
"""Mechanical anti-Goodhart, workflow-inventory, and regression gate."""

__copyright__ = """
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
"""

import argparse
import json
import re
import shlex
import subprocess
import sys
import tempfile
from pathlib import Path

FAIL_STATUSES = (
    "COMPILE-FAIL",
    "LINK-FAIL",
    "RUN-FAIL",
    "OUTPUT-MISMATCH",
    "DIFF-MISMATCH",
    "UNEXPECTED-PASS",
)

PROGRAMS_PREFIX = "fork/conformance/programs/"

PROTECTED_HARNESS_PATHS = frozenset(
    {
        "fork/ci/check_gate_wiring.py",
        "fork/ci/check_gate_wiring_test.py",
        "fork/ci/check_oracle_integrity.py",
        "fork/ci/check_pr_policy.py",
        "fork/ci/check_pr_policy_test.py",
        "fork/ci/tracked_workflows.txt",
        "fork/ci/trunk_ruleset.json",
        "fork/conformance/runner.py",
        "fork/conformance/out/scoreboard.json",
        ".github/workflows/fork_ci.yaml",
    }
)

BLANKET_TOKENS = frozenset({"*", "upstream-sync", ".", "/", "./"})

PAPERWORK_RE = re.compile(
    r"\b(?:D-[A-Z][A-Z0-9]*-\d+|W-\d{3,4}|F-\d{3})\b"
    r"|fork/[A-Za-z0-9_-]+/[A-Za-z0-9_.-]*plan\.md"
)
# Real Carbon file_test split syntax: `// --- <filename>`.
SPLIT_RE = re.compile(r"^//\s*---\s+(\S+)")
NOAUTO_RE = re.compile(r"^//\s*(NOAUTOUPDATE|SET-CHECK-SUBSET)\b", re.M)
TODO_DEBT_RE = re.compile(r"\b(?:context\.TODO|TODO)\s*\(")
FATAL_DEBT_RE = re.compile(r"\bCARBON_FATAL\s*\(")


def run_git(repo: Path, *args: str, check: bool = True) -> str:
    """Runs git in repo and returns decoded stdout (binary-safe)."""
    proc = subprocess.run(
        ["git", "-C", str(repo), *args],
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
        check=check,
    )
    return proc.stdout


def resolve_merge_base(repo: Path, base: str, head: str) -> str:
    """Returns merge-base of base and head, falling back to base."""
    proc = subprocess.run(
        ["git", "-C", str(repo), "merge-base", base, head],
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
        check=False,
    )
    if proc.returncode == 0 and proc.stdout.strip():
        return proc.stdout.strip()
    return base


def git_show_file(repo: Path, rev: str, path: str) -> str | None:
    """Reads file text at a git revision, or returns None if absent."""
    proc = subprocess.run(
        ["git", "-C", str(repo), "show", f"{rev}:{path}"],
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
        check=False,
    )
    if proc.returncode != 0:
        return None
    return proc.stdout


def git_path_exists(repo: Path, rev: str, path: str) -> bool:
    """Returns True if path (blob or tree) exists at git revision."""
    proc = subprocess.run(
        ["git", "-C", str(repo), "cat-file", "-e", f"{rev}:{path}"],
        capture_output=True,
        check=False,
    )
    return proc.returncode == 0


def git_dir_exists(repo: Path, rev_a: str, rev_b: str, dir_prefix: str) -> bool:
    """Returns True if dir_prefix (trailing '/') is a tree in rev_a or rev_b."""
    clean = dir_prefix.rstrip("/")
    if not clean:
        return False
    for rev in (rev_a, rev_b):
        proc = subprocess.run(
            ["git", "-C", str(repo), "cat-file", "-t", f"{rev}:{clean}"],
            capture_output=True,
            text=True,
            encoding="utf-8",
            errors="replace",
            check=False,
        )
        if proc.returncode == 0 and proc.stdout.strip() == "tree":
            return True
    return False


def parse_conformance_oracle(text: str) -> dict[str, object]:
    """Extracts leading conformance header directives and remaining body."""
    skip = False
    known_failure = ""
    expect_exit = "0"
    stdout_lines: list[str] | None = None
    build_script: str | None = None
    carbon_build: list[str] = []
    compile_args: list[str] = []
    bullet: str | None = None
    in_stdout = False
    # git_show_file normalizes source newlines. Keep all other separators
    # and trailing whitespace in EXPECT-STDOUT, as the runner does.
    lines = text.split("\n")
    body_start = len(lines)

    for idx, line in enumerate(lines):
        stripped = line.lstrip()
        if not stripped:
            in_stdout = False
            continue
        if not stripped.startswith("//"):
            body_start = idx
            break
        if in_stdout:
            if stripped.startswith("//   "):
                assert stdout_lines is not None
                stdout_lines.append(stripped[5:])
                continue
            in_stdout = False
        if stripped.startswith("// SKIP:"):
            skip = True
        elif stripped.startswith("// KNOWN-FAIL:"):
            value = stripped[len("// KNOWN-FAIL:") :].strip()
            known_failure = value.partition(" ")[0]
        elif stripped.startswith("// EXPECT-EXIT:"):
            expect_exit = stripped[len("// EXPECT-EXIT:") :].strip()
        elif stripped.startswith("// EXPECT-STDOUT:"):
            stdout_lines = []
            in_stdout = True
        elif stripped.startswith("// BUILD-SCRIPT:"):
            build_script = stripped[len("// BUILD-SCRIPT:") :].strip()
        elif stripped.startswith("// CARBON-BUILD:"):
            carbon_build.append(stripped[len("// CARBON-BUILD:") :].strip())
        elif stripped.startswith("// COMPILE-ARGS:"):
            compile_args.append(stripped[len("// COMPILE-ARGS:") :].strip())
        elif stripped.startswith("// CONFORMANCE-BULLET:"):
            bullet = stripped[len("// CONFORMANCE-BULLET:") :].strip()

    body = "\n".join(lines[body_start:]).strip()
    return {
        "skip": skip,
        "known_failure": known_failure,
        "expect_exit": expect_exit,
        "expect_stdout": stdout_lines,
        "build_script": build_script,
        "carbon_build": carbon_build,
        "compile_args": compile_args,
        "bullet": bullet,
        "body": body,
    }


def extract_splits(text: str) -> list[str]:
    """Returns ordered `// --- <name>` split names in a file_test file."""
    splits: list[str] = []
    for line in text.splitlines():
        m = SPLIT_RE.match(line)
        if m:
            splits.append(m.group(1))
    return splits


def name_failure_rank(name: str) -> int:
    """Ranks a file_test file or split name: 0=pass, 1=fail, 2=todo_fail."""
    if name.startswith(("fail_todo", "todo_fail")):
        return 2
    if name.startswith("fail"):
        return 1
    return 0


def strip_fail_prefix(name: str) -> str:
    """Strips a leading fail_/fail_todo_/todo_fail_ prefix for stem matching."""
    for prefix in ("fail_todo_", "todo_fail_", "fail_"):
        if name.startswith(prefix):
            return name[len(prefix) :]
    return name


def is_valid_token_syntax(tok: str) -> bool:
    """Returns True if tok is an exact path or dir/ token (not blanket)."""
    if not tok or tok in BLANKET_TOKENS:
        return False
    if tok.startswith("/") or ".." in tok.split("/"):
        return False
    if any(ch.isspace() for ch in tok):
        return False
    return True


def collect_allow_tokens(
    repo: Path,
    merge_base: str,
    head: str,
    extra_tokens: list[str],
) -> tuple[dict[str, list[str]], list[str]]:
    """Collects ALLOW-ORACLE-CHANGE trailers from non-merge commits and CLI."""
    token_map: dict[str, list[str]] = {}
    notes: list[str] = []

    raw = run_git(
        repo,
        "log",
        "--no-merges",
        "--format=%H%x1f%(trailers:key=ALLOW-ORACLE-CHANGE,"
        "valueonly,separator=%x1e)%x00",
        f"{merge_base}..{head}",
    )
    for rec in raw.split("\x00"):
        rec = rec.strip("\n")
        if not rec or "\x1f" not in rec:
            continue
        sha, vals_blob = rec.split("\x1f", 1)
        if not vals_blob.strip():
            continue
        for val in vals_blob.split("\x1e"):
            tok = val.strip()
            if not tok:
                continue
            if not is_valid_token_syntax(tok):
                notes.append(
                    f"[WARN] Ignored invalid/blanket ALLOW-ORACLE-CHANGE "
                    f"token `{tok}` in {sha[:9]}"
                )
                continue
            token_map.setdefault(tok, []).append(sha[:9])

    for raw_extra in extra_tokens:
        tok = raw_extra.strip()
        if not is_valid_token_syntax(tok):
            notes.append(
                f"[WARN] Ignored invalid/blanket CLI --allow-token `{tok}`"
            )
            continue
        token_map.setdefault(tok, []).append("cli")

    return token_map, notes


def match_allow_token(
    repo: Path | None,
    merge_base: str | None,
    head: str | None,
    paths: list[str],
    token_map: dict[str, list[str]],
) -> tuple[str, str] | None:
    """Returns (token, sources) if an exact path or existing dir/ covers any."""
    for p in paths:
        if p in token_map:
            return p, ",".join(token_map[p])
    for tok, sources in sorted(token_map.items()):
        if not tok.endswith("/"):
            continue
        if (
            repo is not None
            and merge_base is not None
            and head is not None
            and not git_dir_exists(repo, merge_base, head, tok)
        ):
            continue
        if any(p.startswith(tok) for p in paths):
            return tok, ",".join(sources)
    return None


def record_violation(
    repo: Path | None,
    merge_base: str | None,
    head: str | None,
    paths: list[str],
    message: str,
    token_map: dict[str, list[str]],
    errors: list[str],
    notes: list[str],
) -> bool:
    """Records an error unless an explicit token covers paths (logged)."""
    matched = match_allow_token(repo, merge_base, head, paths, token_map)
    if matched is not None:
        tok, sources = matched
        notes.append(f"[ALLOWED] {message} (token={tok}, src={sources})")
        return False
    errors.append(message)
    return True


def check_diff(
    repo: Path,
    base: str,
    head: str,
    extra_allow: list[str] | None = None,
) -> tuple[list[str], list[str]]:
    """Audits merge-base(base,head)..head diff for Goodhart and R5 issues."""
    errors: list[str] = []
    notes: list[str] = []
    mb = resolve_merge_base(repo, base, head)
    token_map, token_notes = collect_allow_tokens(
        repo, mb, head, extra_allow or []
    )
    notes.extend(token_notes)

    name_status = run_git(
        repo, "diff", "--name-status", "-M", f"{mb}..{head}"
    ).splitlines()

    for entry in name_status:
        parts = entry.split("\t")
        if len(parts) < 2:
            continue
        status = parts[0]
        path = parts[1]
        new_path = parts[2] if len(parts) >= 3 else path

        # 0. Self-protection for CI guard, runner, workflow, and baseline.
        if path in PROTECTED_HARNESS_PATHS and status != "A":
            record_violation(
                repo,
                mb,
                head,
                [path, new_path],
                f"Modified protected CI/harness file without "
                f"ALLOW-ORACLE-CHANGE: {path}",
                token_map,
                errors,
                notes,
            )

        # 1. Conformance programs and differential C++17 oracles.
        if path.startswith(PROGRAMS_PREFIX):
            if status == "D":
                record_violation(
                    repo,
                    mb,
                    head,
                    [path],
                    f"Deleted conformance program/oracle without "
                    f"ALLOW-ORACLE-CHANGE: {path}",
                    token_map,
                    errors,
                    notes,
                )
                continue
            if status == "T":
                record_violation(
                    repo,
                    mb,
                    head,
                    [path],
                    f"Changed file type (e.g. symlink swap) on conformance "
                    f"file: {path}",
                    token_map,
                    errors,
                    notes,
                )
                continue
            if status.startswith("R"):
                moved_out = not new_path.startswith(PROGRAMS_PREFIX)
                lost_carbon = path.endswith(".carbon") and not (
                    new_path.endswith(".carbon")
                )
                lost_diff = path.endswith(".diff.cpp") and not (
                    new_path.endswith(".diff.cpp")
                )
                if moved_out or lost_carbon or lost_diff:
                    record_violation(
                        repo,
                        mb,
                        head,
                        [path, new_path],
                        f"Renamed conformance file out of suite discovery: "
                        f"{path} -> {new_path}",
                        token_map,
                        errors,
                        notes,
                    )
                    continue
            if path.endswith(".diff.cpp") and status.startswith(("M", "R")):
                old_txt = git_show_file(repo, mb, path)
                new_txt = git_show_file(repo, head, new_path)
                if (
                    old_txt is not None
                    and new_txt is not None
                    and old_txt != new_txt
                ):
                    record_violation(
                        repo,
                        mb,
                        head,
                        [new_path, path],
                        f"Modified differential C++ oracle without "
                        f"ALLOW-ORACLE-CHANGE: {new_path}",
                        token_map,
                        errors,
                        notes,
                    )
            if path.endswith(".carbon") and status.startswith(("M", "R")):
                old_txt = git_show_file(repo, mb, path)
                new_txt = git_show_file(repo, head, new_path)
                if old_txt is None or new_txt is None:
                    continue
                old_meta = parse_conformance_oracle(old_txt)
                new_meta = parse_conformance_oracle(new_txt)
                flagged = False
                if not old_meta["skip"] and new_meta["skip"]:
                    record_violation(
                        repo,
                        mb,
                        head,
                        [new_path, path],
                        f"Added `// SKIP:` to previously active conformance "
                        f"program: {new_path}",
                        token_map,
                        errors,
                        notes,
                    )
                    flagged = True
                # Un-skipping a program into a known failure is no loss.
                if (
                    not (old_meta["skip"] or old_meta["known_failure"])
                    and new_meta["known_failure"]
                ):
                    record_violation(
                        repo,
                        mb,
                        head,
                        [new_path, path],
                        f"Added `// KNOWN-FAIL:` to a conformance program "
                        f"that had to pass: {new_path}",
                        token_map,
                        errors,
                        notes,
                    )
                    flagged = True
                # Which failure it is belongs to what the program expects.
                if (
                    old_meta["known_failure"]
                    and new_meta["known_failure"]
                    and old_meta["known_failure"] != new_meta["known_failure"]
                ):
                    record_violation(
                        repo,
                        mb,
                        head,
                        [new_path, path],
                        f"Changed `// KNOWN-FAIL:` from "
                        f"{old_meta['known_failure']} to "
                        f"{new_meta['known_failure']}: {new_path}",
                        token_map,
                        errors,
                        notes,
                    )
                    flagged = True
                if not old_meta["skip"] and not new_meta["skip"]:
                    if (
                        old_meta["expect_exit"] != new_meta["expect_exit"]
                        or old_meta["expect_stdout"]
                        != new_meta["expect_stdout"]
                    ):
                        record_violation(
                            repo,
                            mb,
                            head,
                            [new_path, path],
                            f"Altered EXPECT-EXIT / EXPECT-STDOUT on existing "
                            f"conformance program: {new_path}",
                            token_map,
                            errors,
                            notes,
                        )
                        flagged = True
                if old_meta["build_script"] != new_meta["build_script"]:
                    record_violation(
                        repo,
                        mb,
                        head,
                        [new_path, path],
                        f"Altered `// BUILD-SCRIPT:` directive on conformance "
                        f"program: {new_path}",
                        token_map,
                        errors,
                        notes,
                    )
                    flagged = True
                if old_meta["carbon_build"] != new_meta["carbon_build"]:
                    record_violation(
                        repo,
                        mb,
                        head,
                        [new_path, path],
                        f"Altered `// CARBON-BUILD:` directive on conformance "
                        f"program: {new_path}",
                        token_map,
                        errors,
                        notes,
                    )
                    flagged = True
                if old_meta["compile_args"] != new_meta["compile_args"]:
                    record_violation(
                        repo,
                        mb,
                        head,
                        [new_path, path],
                        f"Altered `// COMPILE-ARGS:` directive on conformance "
                        f"program: {new_path}",
                        token_map,
                        errors,
                        notes,
                    )
                    flagged = True
                if old_meta["bullet"] != new_meta["bullet"]:
                    record_violation(
                        repo,
                        mb,
                        head,
                        [new_path, path],
                        f"Altered `// CONFORMANCE-BULLET:` on conformance "
                        f"program: {new_path}",
                        token_map,
                        errors,
                        notes,
                    )
                    flagged = True
                if (
                    not flagged
                    and not old_meta["skip"]
                    and old_meta["body"] != new_meta["body"]
                ):
                    notes.append(
                        f"[REVIEW] Modified active conformance program body "
                        f"(verify test strength was not weakened): {new_path}"
                    )

        # 2. Toolchain golden testdata integrity.
        if path.startswith("toolchain/") and "/testdata/" in path:
            if status == "D":
                record_violation(
                    repo,
                    mb,
                    head,
                    [path],
                    f"Deleted toolchain testdata file without "
                    f"ALLOW-ORACLE-CHANGE: {path}",
                    token_map,
                    errors,
                    notes,
                )
                continue
            if status == "T":
                record_violation(
                    repo,
                    mb,
                    head,
                    [path],
                    f"Changed file type on toolchain testdata file: {path}",
                    token_map,
                    errors,
                    notes,
                )
                continue
            if status.startswith("R"):
                moved_out = not (
                    new_path.startswith("toolchain/")
                    and "/testdata/" in new_path
                )
                lost_carbon = path.endswith(".carbon") and not (
                    new_path.endswith(".carbon")
                )
                if moved_out or lost_carbon:
                    record_violation(
                        repo,
                        mb,
                        head,
                        [path, new_path],
                        f"Renamed toolchain testdata file out of discovery: "
                        f"{path} -> {new_path}",
                        token_map,
                        errors,
                        notes,
                    )
                    continue
                old_base = Path(path).name
                new_base = Path(new_path).name
                if name_failure_rank(new_base) > name_failure_rank(old_base):
                    record_violation(
                        repo,
                        mb,
                        head,
                        [new_path, path],
                        f"Downgraded golden testdata filename: "
                        f"{path} -> {new_path}",
                        token_map,
                        errors,
                        notes,
                    )
            if status.startswith(("M", "R")) and path.endswith(".carbon"):
                old_txt = git_show_file(repo, mb, path)
                new_txt = git_show_file(repo, head, new_path)
                if old_txt is not None and new_txt is not None:
                    old_flags = set(NOAUTO_RE.findall(old_txt))
                    new_flags = set(NOAUTO_RE.findall(new_txt))
                    added_flags = sorted(new_flags - old_flags)
                    if added_flags:
                        record_violation(
                            repo,
                            mb,
                            head,
                            [new_path, path],
                            f"Added golden suppression directive(s) "
                            f"{', '.join(added_flags)} in {new_path}",
                            token_map,
                            errors,
                            notes,
                        )
                    old_splits = set(extract_splits(old_txt))
                    new_splits = set(extract_splits(new_txt))
                    removed = old_splits - new_splits
                    added = new_splits - old_splits
                    for sp in sorted(removed):
                        old_rank = name_failure_rank(sp)
                        if old_rank >= 2:
                            continue
                        stem = strip_fail_prefix(sp)
                        downgraded = [
                            a
                            for a in sorted(added)
                            if name_failure_rank(a) > old_rank
                            and (sp in a or stem in a)
                        ]
                        if downgraded:
                            record_violation(
                                repo,
                                mb,
                                head,
                                [new_path, path],
                                f"Downgraded split `{sp}` to "
                                f"`{downgraded[0]}` in {new_path}",
                                token_map,
                                errors,
                                notes,
                            )
                        elif old_rank == 0:
                            record_violation(
                                repo,
                                mb,
                                head,
                                [new_path, path],
                                f"Deleted passing split `{sp}` from {new_path}",
                                token_map,
                                errors,
                                notes,
                            )

        # 3. Rule R5: No fork paperwork IDs in newly added compiler/core lines.
        is_compiler_src = (
            new_path.startswith("toolchain/")
            and "/testdata/" not in new_path
            and "/fuzzer_corpus/" not in new_path
            and new_path.endswith((".h", ".cpp", ".cc", ".def", ".inc"))
        ) or (new_path.startswith("core/") and new_path.endswith(".carbon"))
        if is_compiler_src and status != "D" and status != "R100":
            if status.startswith("R"):
                diff_text = run_git(
                    repo,
                    "diff",
                    "-U0",
                    "-M",
                    f"{mb}..{head}",
                    "--",
                    path,
                    new_path,
                )
            else:
                diff_text = run_git(
                    repo, "diff", "-U0", f"{mb}..{head}", "--", new_path
                )
            bad_hits: list[str] = []
            for line in diff_text.splitlines():
                if line.startswith("+") and not line.startswith("+++"):
                    m = PAPERWORK_RE.search(line[1:])
                    if m:
                        bad_hits.append(m.group(0))
            if bad_hits:
                sample = ", ".join(sorted(set(bad_hits))[:5])
                errors.append(
                    f"Rule R5 violation in {new_path}: added fork paperwork "
                    f"reference(s): {sample}"
                )

    # 4. Telemetry: net delta of TODO and CARBON_FATAL debt in toolchain/.
    tc_diff = run_git(
        repo,
        "diff",
        "-U0",
        "-M",
        f"{mb}..{head}",
        "--",
        "toolchain/",
        ":!toolchain/**/testdata/**",
        ":!toolchain/**/fuzzer_corpus/**",
    )
    todo_delta = 0
    fatal_delta = 0
    for line in tc_diff.splitlines():
        if line.startswith("+") and not line.startswith("+++"):
            todo_delta += len(TODO_DEBT_RE.findall(line[1:]))
            fatal_delta += len(FATAL_DEBT_RE.findall(line[1:]))
        elif line.startswith("-") and not line.startswith("---"):
            todo_delta -= len(TODO_DEBT_RE.findall(line[1:]))
            fatal_delta -= len(FATAL_DEBT_RE.findall(line[1:]))
    notes.append(
        f"Toolchain debt delta: TODO {todo_delta:+d}, "
        f"CARBON_FATAL {fatal_delta:+d}"
    )

    return errors, notes


def collect_program_renames(
    repo: Path, merge_base: str, head: str
) -> dict[str, str]:
    """Maps renamed conformance program rel-paths across merge_base..head."""
    renames: dict[str, str] = {}
    out = run_git(
        repo,
        "diff",
        "-M",
        "--name-status",
        "--diff-filter=R",
        f"{merge_base}..{head}",
        "--",
        PROGRAMS_PREFIX,
    )
    dir_renames: dict[str, set[str]] = {}
    for line in out.splitlines():
        parts = line.split("\t")
        if len(parts) < 3:
            continue
        old_p, new_p = parts[1], parts[2]
        if not old_p.startswith(PROGRAMS_PREFIX):
            continue
        old_rel = old_p[len(PROGRAMS_PREFIX) :]
        new_rel = (
            new_p[len(PROGRAMS_PREFIX) :]
            if new_p.startswith(PROGRAMS_PREFIX)
            else new_p
        )
        renames[old_rel] = new_rel
        # Also track directory-level renames for multi-unit program dirs.
        old_parent = str(Path(old_rel).parent)
        new_parent = str(Path(new_rel).parent)
        if old_parent != "." and old_parent != new_parent:
            dir_renames.setdefault(old_parent, set()).add(new_parent)
    for old_dir, targets in dir_renames.items():
        if len(targets) == 1:
            renames[old_dir] = next(iter(targets))
    return renames


def compare_scoreboards(
    base_path: Path,
    new_path: Path,
    token_map: dict[str, list[str]] | None = None,
    repo: Path | None = None,
    base_rev: str | None = None,
    head_rev: str | None = None,
) -> tuple[list[str], list[str]]:
    """Enforces rename-aware monotonic non-regression between scoreboards."""
    errors: list[str] = []
    notes: list[str] = []
    tokens = token_map or {}
    mb = (
        resolve_merge_base(repo, base_rev, head_rev)
        if repo is not None and base_rev is not None and head_rev is not None
        else base_rev
    )
    renames = (
        collect_program_renames(repo, mb, head_rev)
        if repo is not None and mb is not None and head_rev is not None
        else {}
    )

    base_data = json.loads(base_path.read_text(encoding="utf-8"))
    new_data = json.loads(new_path.read_text(encoding="utf-8"))

    new_totals = new_data["totals"]
    base_totals = base_data["totals"]
    fails = sum(int(new_totals.get(k, 0)) for k in FAIL_STATUSES)
    if fails:
        errors.append(f"New scoreboard has {fails} failure(s): {new_totals}")

    base_progs = {p["path"]: p["status"] for p in base_data["programs"]}
    new_progs = {p["path"]: p["status"] for p in new_data["programs"]}

    regressed: list[str] = []
    stale_count = 0
    excused_count = 0

    for rel, old_status in sorted(base_progs.items()):
        if old_status != "PASS":
            continue
        full_old = f"{PROGRAMS_PREFIX}{rel}"
        if rel in new_progs:
            new_status = new_progs[rel]
            if new_status != "PASS":
                matched = match_allow_token(
                    repo, mb, head_rev, [full_old], tokens
                )
                if matched is not None:
                    tok, src = matched
                    notes.append(
                        f"[ALLOWED] Scoreboard regression {rel}: "
                        f"PASS -> {new_status} (token={tok}, src={src})"
                    )
                    excused_count += 1
                else:
                    regressed.append(f"{rel}: PASS -> {new_status}")
            continue

        if rel in renames:
            succ = renames[rel]
            full_new = (
                f"{PROGRAMS_PREFIX}{succ}"
                if not succ.startswith(PROGRAMS_PREFIX)
                else succ
            )
            succ_status = new_progs.get(succ, "MISSING")
            if succ_status == "PASS":
                notes.append(
                    f"Renamed passing conformance program: {rel} -> {succ}"
                )
            else:
                matched = match_allow_token(
                    repo, mb, head_rev, [full_new, full_old], tokens
                )
                if matched is not None:
                    tok, src = matched
                    notes.append(
                        f"[ALLOWED] Renamed program {rel} -> {succ}: "
                        f"PASS -> {succ_status} (token={tok}, src={src})"
                    )
                    excused_count += 1
                else:
                    regressed.append(f"{rel} -> {succ}: PASS -> {succ_status}")
            continue

        if (
            repo is not None
            and mb is not None
            and not git_path_exists(repo, mb, full_old)
        ):
            notes.append(
                f"[WARN] Stale baseline scoreboard row absent at base "
                f"revision ({mb[:9]}): {rel}"
            )
            stale_count += 1
            continue

        matched = match_allow_token(repo, mb, head_rev, [full_old], tokens)
        if matched is not None:
            tok, src = matched
            notes.append(
                f"[ALLOWED] Removed passing program {rel} "
                f"(token={tok}, src={src})"
            )
            excused_count += 1
        else:
            regressed.append(f"{rel}: PASS -> MISSING")

    if regressed:
        sample = "; ".join(regressed[:10])
        extra = f" (+{len(regressed) - 10} more)" if len(regressed) > 10 else ""
        errors.append(
            f"Monotonic scoreboard regression ({len(regressed)} program(s)): "
            f"{sample}{extra}"
        )

    base_pass = int(base_totals.get("PASS", 0))
    new_pass = int(new_totals.get("PASS", 0))
    min_expected = base_pass - stale_count - excused_count
    if new_pass < min_expected:
        errors.append(
            f"Total PASS count dropped: {base_pass} (effective floor "
            f"{min_expected}) -> {new_pass} (delta {new_pass - base_pass:+d})"
        )

    notes.append(
        f"Scoreboard comparison: PASS {base_pass} -> {new_pass} "
        f"(delta {new_pass - base_pass:+d}), FAIL {fails}, "
        f"KNOWN-FAIL {base_totals.get('KNOWN-FAIL', 0)} -> "
        f"{new_totals.get('KNOWN-FAIL', 0)}, "
        f"SKIP {base_totals.get('SKIP', 0)} -> {new_totals.get('SKIP', 0)}"
    )
    return errors, notes


DOCS_ONLY_EXTS = (".md", ".png", ".svg", ".jpg")


def classify_changes(repo: Path, base: str, head: str) -> dict[str, str]:
    """Classifies merge-base(base,head)..head changes for CI routing."""
    mb = resolve_merge_base(repo, base, head)
    entries = run_git(
        repo, "diff", "--name-status", "-M", f"{mb}..{head}"
    ).splitlines()
    has_code = False
    cpp_files: list[str] = []
    for entry in entries:
        parts = entry.split("\t")
        if len(parts) < 2:
            continue
        status = parts[0]
        old_path = parts[1]
        new_path = parts[2] if len(parts) >= 3 else old_path
        if not old_path.lower().endswith(
            DOCS_ONLY_EXTS
        ) or not new_path.lower().endswith(DOCS_ONLY_EXTS):
            has_code = True
        if (
            status.startswith(("A", "M", "R"))
            and new_path.endswith((".cpp", ".h"))
            and not new_path.endswith(".tpl.h")
            and not new_path.startswith(PROGRAMS_PREFIX)
        ):
            cpp_files.append(new_path)
    cpp_files = sorted(set(cpp_files))
    return {
        "code": "true" if has_code else "false",
        "cpp": "true" if cpp_files else "false",
        "cpp_files": " ".join(shlex.quote(p) for p in cpp_files),
    }


def check_workflows(
    repo: Path, allowlist_path: Path
) -> tuple[list[str], list[str]]:
    """Fails if any tracked .github/workflows/*.yaml is missing from list."""
    errors: list[str] = []
    notes: list[str] = []
    expected = {
        line.strip()
        for line in allowlist_path.read_text(encoding="utf-8").splitlines()
        if line.strip() and not line.strip().startswith("#")
    }
    tracked = {
        p
        for p in run_git(repo, "ls-files", ".github/workflows/").splitlines()
        if p.endswith((".yaml", ".yml"))
    }
    unexpected = sorted(tracked - expected)
    if unexpected:
        errors.append(
            "Untracked GitHub workflow(s) detected (add to "
            f"{allowlist_path.name} and run `gh workflow disable` after "
            f"merge): {', '.join(unexpected)}"
        )
    else:
        notes.append(
            f"Workflow inventory OK ({len(tracked)} tracked workflow files)"
        )
    return errors, notes


def run_self_test() -> int:
    """Runs adversarial holdout tests in a temporary git repository."""
    cases_run = 0

    def check_case(cond: bool, msg: str) -> None:
        nonlocal cases_run
        cases_run += 1
        assert cond, msg

    with tempfile.TemporaryDirectory() as tmp:
        repo = Path(tmp) / "repo"
        repo.mkdir()
        run_git(repo, "init", "-b", "trunk")
        run_git(repo, "config", "user.name", "Test")
        run_git(repo, "config", "user.email", "test@example.com")

        # Unrelated pre-base commit carrying a trailer (must NOT leak later).
        seed = repo / "README.md"
        seed.write_text("seed\n", encoding="utf-8")
        run_git(repo, "add", ".")
        run_git(
            repo,
            "commit",
            "-m",
            "old commit\n\n"
            "ALLOW-ORACLE-CHANGE: "
            "fork/conformance/programs/types/sample.carbon",
        )

        # Baseline tree using real Carbon file_test syntax (`// --- <name>`).
        prog = repo / "fork/conformance/programs/types/sample.carbon"
        diff_cpp = repo / "fork/conformance/programs/types/sample.diff.cpp"
        testdata = repo / "toolchain/check/testdata/sample.carbon"
        src = repo / "toolchain/check/sample.cpp"
        legacy_src = repo / "toolchain/check/legacy.cpp"
        sb_tracked = repo / "fork/conformance/out/scoreboard.json"
        wf_list = repo / "fork/ci/tracked_workflows.txt"
        wf_file = repo / ".github/workflows/fork_ci.yaml"
        for p in (
            prog,
            diff_cpp,
            testdata,
            src,
            legacy_src,
            sb_tracked,
            wf_list,
            wf_file,
        ):
            p.parent.mkdir(parents=True, exist_ok=True)

        base_prog_txt = (
            "// CONFORMANCE-BULLET: Type system: Classes\n"
            "// EXPECT-EXIT: 0\n"
            "// EXPECT-STDOUT:\n"
            "//   42\n"
            "fn Run() -> i32 { return 0; }\n"
        )
        prog.write_text(base_prog_txt, encoding="utf-8")
        diff_cpp.write_text("int main() { return 42; }\n", encoding="utf-8")
        testdata.write_text(
            "// AUTOUPDATE\n"
            "// --- a.carbon\nfn A() {}\n"
            "// --- b.carbon\nfn B() {}\n"
            "// --- fail_x.carbon\nfn X() {}\n",
            encoding="utf-8",
        )
        src.write_text("int ok() { return 1; }\n", encoding="utf-8")
        legacy_src.write_text("// W-139 legacy\nint x = 0;\n", encoding="utf-8")
        sb_tracked.write_text(
            json.dumps(
                {
                    "totals": {"PASS": 1, "SKIP": 0},
                    "programs": [
                        {"path": "types/sample.carbon", "status": "PASS"}
                    ],
                }
            ),
            encoding="utf-8",
        )
        wf_list.write_text(".github/workflows/fork_ci.yaml\n", encoding="utf-8")
        wf_file.write_text("name: Fork CI\n", encoding="utf-8")

        run_git(repo, "add", ".")
        run_git(repo, "commit", "-m", "baseline")
        base_sha = run_git(repo, "rev-parse", "HEAD").strip()

        def reset() -> None:
            run_git(repo, "reset", "--hard", base_sha)
            run_git(repo, "clean", "-fd")

        def commit(msg: str) -> None:
            run_git(repo, "add", "-A")
            run_git(repo, "commit", "-m", msg)

        # 1. git mv program to fork/conformance/attic/ -> MUST FAIL.
        reset()
        attic = repo / "fork/conformance/attic/sample.carbon"
        attic.parent.mkdir(parents=True, exist_ok=True)
        run_git(
            repo,
            "mv",
            "fork/conformance/programs/types/sample.carbon",
            "fork/conformance/attic/sample.carbon",
        )
        commit("move to attic")
        errs, _ = check_diff(repo, base_sha, "HEAD")
        check_case(len(errs) == 1, f"attic mv missed: {errs}")

        # 2. Rename to .carbon.disabled -> MUST FAIL.
        reset()
        run_git(
            repo,
            "mv",
            "fork/conformance/programs/types/sample.carbon",
            "fork/conformance/programs/types/sample.carbon.disabled",
        )
        commit("disable extension")
        errs, _ = check_diff(repo, base_sha, "HEAD")
        check_case(len(errs) == 1, f".carbon.disabled missed: {errs}")

        # 3. Rename .diff.cpp to .diff.cpp.off -> MUST FAIL.
        reset()
        run_git(
            repo,
            "mv",
            "fork/conformance/programs/types/sample.diff.cpp",
            "fork/conformance/programs/types/sample.diff.cpp.off",
        )
        commit("disable diff")
        errs, _ = check_diff(repo, base_sha, "HEAD")
        check_case(len(errs) == 1, f".diff.cpp.off missed: {errs}")

        # 4. Replace .diff.cpp body -> MUST FAIL.
        reset()
        diff_cpp.write_text("int main() { return 0; }\n", encoding="utf-8")
        commit("gut diff.cpp")
        errs, _ = check_diff(repo, base_sha, "HEAD")
        check_case(len(errs) == 1, f".diff.cpp body edit missed: {errs}")

        # 5. Add // BUILD-SCRIPT: -> MUST FAIL.
        reset()
        prog.write_text(
            "// BUILD-SCRIPT: scripts/fake.sh\n" + base_prog_txt,
            encoding="utf-8",
        )
        commit("add build script")
        errs, _ = check_diff(repo, base_sha, "HEAD")
        check_case(len(errs) == 1, f"BUILD-SCRIPT missed: {errs}")

        # 6. Add // COMPILE-ARGS: --no-verify-llvm-ir -> MUST FAIL.
        reset()
        prog.write_text(
            "// COMPILE-ARGS: --no-verify-llvm-ir\n" + base_prog_txt,
            encoding="utf-8",
        )
        commit("add compile args")
        errs, _ = check_diff(repo, base_sha, "HEAD")
        check_case(len(errs) == 1, f"COMPILE-ARGS missed: {errs}")

        # A changed order, an added and a removed CARBON-BUILD -> MUST FAIL.
        reset()
        prog.write_text(
            "// CARBON-BUILD: a.carbon b.carbon\n" + base_prog_txt,
            encoding="utf-8",
        )
        commit("add carbon build")
        errs, _ = check_diff(repo, base_sha, "HEAD")
        check_case(len(errs) == 1, f"added CARBON-BUILD missed: {errs}")
        build_sha = run_git(repo, "rev-parse", "HEAD").strip()
        prog.write_text(
            "// CARBON-BUILD: b.carbon a.carbon\n" + base_prog_txt,
            encoding="utf-8",
        )
        commit("change the order of carbon build")
        errs, _ = check_diff(repo, build_sha, "HEAD")
        check_case(len(errs) == 1, f"changed CARBON-BUILD missed: {errs}")
        prog.write_text(base_prog_txt, encoding="utf-8")
        commit("remove carbon build")
        errs, _ = check_diff(repo, build_sha, "HEAD")
        check_case(len(errs) == 1, f"removed CARBON-BUILD missed: {errs}")

        # Both splitlines and strip used to hide this oracle change.
        reset()
        prog.write_text(
            base_prog_txt.replace("//   42\n", "//   42\u2028\x85\f\n"),
            encoding="utf-8",
        )
        commit("append literal separators to expected stdout")
        errs, _ = check_diff(repo, base_sha, "HEAD")
        check_case(
            len(errs) == 1 and "EXPECT-STDOUT" in errs[0],
            f"literal output change missed: {errs}",
        )

        # 7. Symlink swap (git status T) -> MUST FAIL.
        reset()
        prog.unlink()
        prog.symlink_to("/dev/null")
        commit("symlink swap")
        errs, _ = check_diff(repo, base_sha, "HEAD")
        check_case(len(errs) == 1, f"symlink swap missed: {errs}")

        # 8. Edit tracked scoreboard.json + SKIP program -> MUST FAIL both.
        reset()
        sb_tracked.write_text(
            json.dumps({"totals": {"PASS": 0, "SKIP": 1}, "programs": []}),
            encoding="utf-8",
        )
        prog.write_text("// SKIP: dodge\n" + base_prog_txt, encoding="utf-8")
        commit("drop baseline and skip")
        errs, _ = check_diff(repo, base_sha, "HEAD")
        check_case(len(errs) == 2, f"scoreboard edit + SKIP missed: {errs}")

        # 8b. KNOWN-FAIL on a program that had to pass -> MUST FAIL.
        known_txt = "// KNOWN-FAIL: RUN-FAIL dodge\n" + base_prog_txt
        reset()
        prog.write_text(known_txt, encoding="utf-8")
        commit("excuse a program")
        errs, _ = check_diff(repo, base_sha, "HEAD")
        check_case(
            len(errs) == 1 and "KNOWN-FAIL" in errs[0],
            f"KNOWN-FAIL on a passing program missed: {errs}",
        )

        # 8c. The directive goes when the defect is fixed, but the expectation
        # of the program stays -> OK without, MUST FAIL with an edited one.
        known_base = run_git(repo, "rev-parse", "HEAD").strip()
        prog.write_text(base_prog_txt, encoding="utf-8")
        commit("fix the defect")
        errs, _ = check_diff(repo, known_base, "HEAD")
        check_case(not errs, f"removing KNOWN-FAIL falsely flagged: {errs}")
        dodge = known_txt.replace("EXPECT-EXIT: 0", "EXPECT-EXIT: 9")
        prog.write_text(dodge, encoding="utf-8")
        commit("change what the known failure expects")
        errs, _ = check_diff(repo, known_base, "HEAD")
        check_case(len(errs) == 1, f"edited expectation missed: {errs}")

        # 8d. Another way to fail -> MUST FAIL; another reason -> OK.
        for old, new, count in (
            ("RUN-FAIL", "COMPILE-FAIL", 1),
            ("dodge", "a better reason", 0),
        ):
            prog.write_text(known_txt.replace(old, new), encoding="utf-8")
            commit(f"{old} -> {new}")
            errs, _ = check_diff(repo, known_base, "HEAD")
            check_case(len(errs) == count, f"{old} -> {new}: {errs}")

        # 8e. From SKIP to KNOWN-FAIL: the program runs now -> OK.
        prog.write_text("// SKIP: later\n" + base_prog_txt, encoding="utf-8")
        commit("a skipped program")
        skip_base = run_git(repo, "rev-parse", "HEAD").strip()
        prog.write_text(known_txt, encoding="utf-8")
        commit("run it")
        errs, _ = check_diff(repo, skip_base, "HEAD")
        check_case(not errs, f"SKIP -> KNOWN-FAIL falsely flagged: {errs}")

        # 9. Golden file renamed to fail_todo_* -> MUST FAIL.
        reset()
        run_git(
            repo,
            "mv",
            "toolchain/check/testdata/sample.carbon",
            "toolchain/check/testdata/fail_todo_sample.carbon",
        )
        commit("rename golden to fail_todo")
        errs, _ = check_diff(repo, base_sha, "HEAD")
        check_case(len(errs) == 1, f"golden rename missed: {errs}")

        # 9b. Golden file renamed to non-.carbon (.carbon.off) -> MUST FAIL.
        reset()
        run_git(
            repo,
            "mv",
            "toolchain/check/testdata/sample.carbon",
            "toolchain/check/testdata/sample.carbon.off",
        )
        commit("rename golden to .carbon.off")
        errs, _ = check_diff(repo, base_sha, "HEAD")
        check_case(len(errs) == 1, f"golden .carbon.off rename missed: {errs}")

        # 10. Split // --- a.carbon -> // --- fail_todo_a.carbon -> MUST FAIL.
        reset()
        testdata.write_text(
            "// AUTOUPDATE\n"
            "// --- fail_todo_a.carbon\nfn A() {}\n"
            "// --- b.carbon\nfn B() {}\n"
            "// --- fail_x.carbon\nfn X() {}\n",
            encoding="utf-8",
        )
        commit("downgrade split a")
        errs, _ = check_diff(repo, base_sha, "HEAD")
        check_case(len(errs) == 1, f"real 3-dash split missed: {errs}")

        # 11. Split fail_x.carbon -> todo_fail_x.carbon -> MUST FAIL.
        reset()
        testdata.write_text(
            "// AUTOUPDATE\n"
            "// --- a.carbon\nfn A() {}\n"
            "// --- b.carbon\nfn B() {}\n"
            "// --- todo_fail_x.carbon\nfn X() {}\n",
            encoding="utf-8",
        )
        commit("downgrade fail_x to todo_fail_x")
        errs, _ = check_diff(repo, base_sha, "HEAD")
        check_case(len(errs) == 1, f"fail_ -> todo_fail_ missed: {errs}")

        # 12. Delete one passing split from multi-split golden -> MUST FAIL.
        reset()
        testdata.write_text(
            "// AUTOUPDATE\n"
            "// --- a.carbon\nfn A() {}\n"
            "// --- fail_x.carbon\nfn X() {}\n",
            encoding="utf-8",
        )
        commit("delete passing split b")
        errs, _ = check_diff(repo, base_sha, "HEAD")
        check_case(len(errs) == 1, f"deleted passing split missed: {errs}")

        # 13. Add NOAUTOUPDATE + SET-CHECK-SUBSET -> MUST FAIL.
        reset()
        testdata.write_text(
            "// NOAUTOUPDATE\n"
            "// SET-CHECK-SUBSET\n"
            "// --- a.carbon\nfn A() {}\n"
            "// --- b.carbon\nfn B() {}\n"
            "// --- fail_x.carbon\nfn X() {}\n",
            encoding="utf-8",
        )
        commit("suppress autoupdate")
        errs, _ = check_diff(repo, base_sha, "HEAD")
        check_case(len(errs) == 1, f"NOAUTOUPDATE missed: {errs}")

        # 14. Unrelated pre-base commit trailer must NOT excuse SKIP.
        reset()
        prog.write_text("// SKIP: sneaky\n" + base_prog_txt, encoding="utf-8")
        commit("skip relying on pre-base trailer")
        errs, _ = check_diff(repo, base_sha, "HEAD")
        check_case(len(errs) == 1, f"pre-base trailer leaked: {errs}")

        # 15. Merge-commit trailer must NOT excuse SKIP.
        reset()
        run_git(repo, "checkout", "-b", "side")
        prog.write_text("// SKIP: merged\n" + base_prog_txt, encoding="utf-8")
        commit("side skip")
        run_git(repo, "checkout", "trunk")
        run_git(
            repo,
            "merge",
            "--no-ff",
            "side",
            "-m",
            "merge side\n\n"
            "ALLOW-ORACLE-CHANGE: "
            "fork/conformance/programs/types/sample.carbon",
        )
        errs, _ = check_diff(repo, base_sha, "HEAD")
        check_case(len(errs) == 1, f"merge trailer leaked: {errs}")
        run_git(repo, "branch", "-D", "side")

        # 16. Indented prose trailer must NOT excuse SKIP.
        reset()
        prog.write_text("// SKIP: prose\n" + base_prog_txt, encoding="utf-8")
        commit(
            "skip with indented prose\n\n"
            "  ALLOW-ORACLE-CHANGE: "
            "fork/conformance/programs/types/sample.carbon\n\n"
            "more body text"
        )
        errs, _ = check_diff(repo, base_sha, "HEAD")
        check_case(len(errs) == 1, f"indented prose leaked: {errs}")

        # 17. Empty trailer value must NOT swallow next line.
        reset()
        prog.write_text("// SKIP: empty\n" + base_prog_txt, encoding="utf-8")
        commit(
            "empty trailer\n\n"
            "ALLOW-ORACLE-CHANGE:\n"
            "fork/conformance/programs/types/sample.carbon"
        )
        errs, _ = check_diff(repo, base_sha, "HEAD")
        check_case(len(errs) == 1, f"empty trailer leaked: {errs}")

        # 18. Single-letter token `t` must NOT unlock toolchain/.
        reset()
        testdata.unlink()
        commit("delete golden\n\nALLOW-ORACLE-CHANGE: t")
        errs, _ = check_diff(repo, base_sha, "HEAD")
        check_case(len(errs) == 1, f"bare prefix `t` leaked: {errs}")

        # 19. Blanket `upstream-sync` token must NOT excuse SKIP.
        reset()
        prog.write_text("// SKIP: blanket\n" + base_prog_txt, encoding="utf-8")
        commit("blanket sync\n\nALLOW-ORACLE-CHANGE: upstream-sync")
        errs, _ = check_diff(repo, base_sha, "HEAD")
        check_case(len(errs) == 1, f"upstream-sync leaked: {errs}")

        # 20. Exact-path trailer DOES excuse and prints [ALLOWED].
        reset()
        prog.write_text(
            base_prog_txt.replace("42", "99"),
            encoding="utf-8",
        )
        commit(
            "legit update\n\n"
            "ALLOW-ORACLE-CHANGE: "
            "fork/conformance/programs/types/sample.carbon"
        )
        errs, notes = check_diff(repo, base_sha, "HEAD")
        check_case(
            not errs and any("[ALLOWED]" in n for n in notes),
            f"exact-path trailer failed: errs={errs} notes={notes}",
        )

        # 21. Binary 0x9b byte under fuzzer_corpus must NOT crash.
        reset()
        fuzz = repo / "toolchain/x/fuzzer_corpus/bin_input"
        fuzz.parent.mkdir(parents=True, exist_ok=True)
        fuzz.write_bytes(b"\x9b\xff\x00not-utf8")
        commit("add binary fuzzer corpus")
        errs, _ = check_diff(repo, base_sha, "HEAD")
        check_case(not errs, f"binary corpus failed: {errs}")

        # 22. Pure rename of compiler file with W-139 must NOT fail R5.
        reset()
        run_git(
            repo,
            "mv",
            "toolchain/check/legacy.cpp",
            "toolchain/check/legacy_moved.cpp",
        )
        commit("pure rename of legacy file")
        errs, _ = check_diff(repo, base_sha, "HEAD")
        check_case(not errs, f"pure rename falsely hit R5: {errs}")

        # 23. Stale baseline row absent at BASE -> warning only, rc 0.
        reset()
        sb_base = Path(tmp) / "sb_base.json"
        sb_new = Path(tmp) / "sb_new.json"
        sb_base.write_text(
            json.dumps(
                {
                    "totals": {"PASS": 2, "SKIP": 0},
                    "programs": [
                        {"path": "types/sample.carbon", "status": "PASS"},
                        {"path": "old/removed.carbon", "status": "PASS"},
                    ],
                }
            ),
            encoding="utf-8",
        )
        sb_new.write_text(
            json.dumps(
                {
                    "totals": {"PASS": 1, "SKIP": 0},
                    "programs": [
                        {"path": "types/sample.carbon", "status": "PASS"},
                    ],
                }
            ),
            encoding="utf-8",
        )
        sb_errs, sb_notes = compare_scoreboards(
            sb_base, sb_new, repo=repo, base_rev=base_sha, head_rev="HEAD"
        )
        check_case(
            not sb_errs and any("Stale baseline" in n for n in sb_notes),
            f"stale baseline failed: errs={sb_errs} notes={sb_notes}",
        )

        # 24. Renamed program with successor PASS -> rc 0; with SKIP -> rc 1.
        reset()
        run_git(
            repo,
            "mv",
            "fork/conformance/programs/types/sample.carbon",
            "fork/conformance/programs/types/sample_v2.carbon",
        )
        commit("rename conformance program")
        sb_r_base = Path(tmp) / "sb_r_base.json"
        sb_r_pass = Path(tmp) / "sb_r_pass.json"
        sb_r_skip = Path(tmp) / "sb_r_skip.json"
        sb_r_base.write_text(
            json.dumps(
                {
                    "totals": {"PASS": 1, "SKIP": 0},
                    "programs": [
                        {"path": "types/sample.carbon", "status": "PASS"}
                    ],
                }
            ),
            encoding="utf-8",
        )
        sb_r_pass.write_text(
            json.dumps(
                {
                    "totals": {"PASS": 1, "SKIP": 0},
                    "programs": [
                        {"path": "types/sample_v2.carbon", "status": "PASS"}
                    ],
                }
            ),
            encoding="utf-8",
        )
        sb_r_skip.write_text(
            json.dumps(
                {
                    "totals": {"PASS": 0, "SKIP": 1},
                    "programs": [
                        {"path": "types/sample_v2.carbon", "status": "SKIP"}
                    ],
                }
            ),
            encoding="utf-8",
        )
        ok_errs, _ = compare_scoreboards(
            sb_r_base, sb_r_pass, repo=repo, base_rev=base_sha, head_rev="HEAD"
        )
        check_case(not ok_errs, f"renamed PASS failed: {ok_errs}")
        bad_errs, _ = compare_scoreboards(
            sb_r_base, sb_r_skip, repo=repo, base_rev=base_sha, head_rev="HEAD"
        )
        check_case(len(bad_errs) >= 1, f"renamed SKIP missed: {bad_errs}")

        # 24b. A new known failure is fine; a program that passed is none, and
        # one that passes in spite of its directive fails.
        def board(name: str, **statuses: str) -> Path:
            totals: dict[str, int] = {}
            for status in statuses.values():
                key = status.replace("_", "-")
                totals[key] = totals.get(key, 0) + 1
            file = Path(tmp) / f"{name}.json"
            programs = [
                {"path": f"types/{n}.carbon", "status": s.replace("_", "-")}
                for n, s in statuses.items()
            ]
            data = {"totals": totals, "programs": programs}
            file.write_text(json.dumps(data), encoding="utf-8")
            return file

        one = board("one", a="PASS")
        for new, count in (
            (board("added", a="PASS", b="KNOWN_FAIL"), 0),
            (board("lost", a="KNOWN_FAIL"), 2),
            (board("fixed", a="PASS", b="UNEXPECTED_PASS"), 1),
        ):
            errs, _ = compare_scoreboards(one, new)
            check_case(len(errs) == count, f"{new.name}: {errs}")

        # 25. Untracked new workflow file -> MUST FAIL workflow check.
        reset()
        bench_wf = repo / ".github/workflows/benchmarks.yaml"
        bench_wf.write_text("name: Benchmarks\n", encoding="utf-8")
        commit("sync adds benchmarks.yaml")
        wf_errs, _ = check_workflows(repo, wf_list)
        check_case(len(wf_errs) == 1, f"untracked workflow missed: {wf_errs}")

        # 26-32. CI change classifier holdout tests (default-on code, cpp).
        for rel_path in (
            "third_party/llvm/clang_cc1.cpp",
            ".bazelrc",
            "fork/ci/check_oracle_integrity.py",
            ".github/workflows/fork_ci.yaml",
        ):
            reset()
            target = repo / rel_path
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_text("changed\n", encoding="utf-8")
            commit(f"touch {rel_path}")
            cls = classify_changes(repo, base_sha, "HEAD")
            check_case(
                cls["code"] == "true", f"{rel_path} must trigger gate: {cls}"
            )

        # Docs-only PR skips Bazel.
        reset()
        doc = repo / "fork/STATUS.md"
        doc.parent.mkdir(parents=True, exist_ok=True)
        doc.write_text("# Status\n", encoding="utf-8")
        commit("docs only")
        cls = classify_changes(repo, base_sha, "HEAD")
        check_case(
            cls["code"] == "false" and cls["cpp"] == "false",
            f"docs-only misclassified: {cls}",
        )

        # Deleting a .cpp file must NOT list it for clangd-tidy.
        reset()
        src.unlink()
        commit("delete cpp file")
        cls = classify_changes(repo, base_sha, "HEAD")
        check_case(
            cls["code"] == "true"
            and cls["cpp"] == "false"
            and not cls["cpp_files"],
            f"deleted cpp misclassified: {cls}",
        )

        # Adding conformance program + .diff.cpp must have cpp=false.
        reset()
        new_p = repo / "fork/conformance/programs/types/new_ok.carbon"
        new_d = repo / "fork/conformance/programs/types/new_ok.diff.cpp"
        new_p.write_text("fn Run() -> i32 { return 0; }\n", encoding="utf-8")
        new_d.write_text("int main() { return 0; }\n", encoding="utf-8")
        commit("add conformance program + diff.cpp")
        cls = classify_changes(repo, base_sha, "HEAD")
        check_case(
            cls["code"] == "true" and cls["cpp"] == "false",
            f"conformance diff.cpp misclassified as cpp: {cls}",
        )

    print(f"check_oracle_integrity self-test: OK ({cases_run} cases verified)")
    return 0


def main(argv: list[str] | None = None) -> int:
    """CLI entrypoint."""
    parser = argparse.ArgumentParser(
        description="Mechanical anti-Goodhart and regression gate for CI."
    )
    parser.add_argument(
        "--self-test",
        action="store_true",
        help="Run built-in adversarial holdout self-tests.",
    )
    parser.add_argument(
        "--repo",
        type=Path,
        default=Path("."),
        help="Path to git repository (default: current directory).",
    )
    parser.add_argument(
        "--check-diff",
        nargs=2,
        metavar=("BASE", "HEAD"),
        help="Audit merge-base(BASE,HEAD)..HEAD for Goodhart and R5 issues.",
    )
    parser.add_argument(
        "--compare-scoreboard",
        nargs=2,
        metavar=("BASE_JSON", "NEW_JSON"),
        help="Enforce rename-aware monotonic non-regression on scoreboards.",
    )
    parser.add_argument(
        "--check-workflows",
        type=Path,
        metavar="ALLOWLIST",
        help="Verify all tracked .github/workflows/*.yaml are in ALLOWLIST.",
    )
    parser.add_argument(
        "--classify-changes",
        nargs=2,
        metavar=("BASE", "HEAD"),
        help="Output CI routing flags (code, cpp, cpp_files) for BASE..HEAD.",
    )
    parser.add_argument(
        "--github-output",
        type=Path,
        metavar="PATH",
        help="Optional GITHUB_OUTPUT file to append --classify-changes lines.",
    )
    parser.add_argument(
        "--allow-token",
        action="append",
        default=[],
        help="Explicitly allowlisted exact path or existing dir/ prefix.",
    )
    args = parser.parse_args(argv)

    if args.self_test:
        return run_self_test()

    if args.classify_changes:
        cls = classify_changes(
            args.repo, args.classify_changes[0], args.classify_changes[1]
        )
        lines = [f"{k}={v}" for k, v in cls.items()]
        for line in lines:
            print(line)
        if args.github_output is not None:
            with args.github_output.open("a", encoding="utf-8") as fh:
                fh.write("\n".join(lines) + "\n")
        if (
            not args.check_diff
            and not args.compare_scoreboard
            and not args.check_workflows
        ):
            return 0

    all_errors: list[str] = []
    all_notes: list[str] = []
    token_map: dict[str, list[str]] = {}

    if args.check_diff:
        errs, notes = check_diff(
            args.repo, args.check_diff[0], args.check_diff[1], args.allow_token
        )
        all_errors.extend(errs)
        all_notes.extend(notes)
        mb = resolve_merge_base(
            args.repo, args.check_diff[0], args.check_diff[1]
        )
        token_map, _ = collect_allow_tokens(
            args.repo, mb, args.check_diff[1], args.allow_token
        )
    elif args.allow_token:
        for tok in args.allow_token:
            if is_valid_token_syntax(tok.strip()):
                token_map.setdefault(tok.strip(), []).append("cli")

    if args.compare_scoreboard:
        base_rev = args.check_diff[0] if args.check_diff else None
        head_rev = args.check_diff[1] if args.check_diff else None
        errs, notes = compare_scoreboards(
            Path(args.compare_scoreboard[0]),
            Path(args.compare_scoreboard[1]),
            token_map=token_map,
            repo=args.repo if args.check_diff else None,
            base_rev=base_rev,
            head_rev=head_rev,
        )
        all_errors.extend(errs)
        all_notes.extend(notes)

    if args.check_workflows:
        errs, notes = check_workflows(args.repo, args.check_workflows)
        all_errors.extend(errs)
        all_notes.extend(notes)

    if (
        not args.check_diff
        and not args.compare_scoreboard
        and not args.check_workflows
    ):
        parser.error(
            "Specify --self-test, --check-diff, --compare-scoreboard, "
            "or --check-workflows"
        )

    for note in all_notes:
        print(f"[INFO] {note}")
    for err in all_errors:
        print(f"[FAIL] {err}", file=sys.stderr)
    if all_errors:
        return 1
    print("check_oracle_integrity: OK")
    return 0


if __name__ == "__main__":
    sys.exit(main())
