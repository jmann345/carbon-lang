#!/usr/bin/env python3
"""Mechanical anti-Goodhart and monotonic regression verifier for CI."""

__copyright__ = """
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
"""

import argparse
import json
import re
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
)

PAPERWORK_RE = re.compile(
    r"\b(?:D-[A-Z][A-Z0-9]*-\d+|W-\d{3}|F-\d{3})\b|fork/[A-Za-z0-9_-]+/plan\.md"
)
SPLIT_RE = re.compile(r"^//\s*-----\s*(\S+)")
ALLOW_TRAILER_RE = re.compile(r"^\s*ALLOW-ORACLE-CHANGE:\s*(\S+)", re.M)


def run_git(repo: Path, *args: str, check: bool = True) -> str:
    """Runs git in repo and returns stdout."""
    proc = subprocess.run(
        ["git", "-C", str(repo), *args],
        capture_output=True,
        text=True,
        check=check,
    )
    return proc.stdout


def git_show_file(repo: Path, rev: str, path: str) -> str | None:
    """Reads file text at a git revision, or returns None if absent."""
    proc = subprocess.run(
        ["git", "-C", str(repo), "show", f"{rev}:{path}"],
        capture_output=True,
        text=True,
        check=False,
    )
    if proc.returncode != 0:
        return None
    return proc.stdout


def parse_conformance_oracle(text: str) -> dict[str, object]:
    """Extracts leading SKIP / EXPECT-EXIT / EXPECT-STDOUT oracle metadata."""
    skip = False
    expect_exit = "0"
    stdout_lines: list[str] | None = None
    in_stdout = False
    for line in text.splitlines():
        stripped = line.strip()
        if not stripped:
            in_stdout = False
            continue
        if not stripped.startswith("//"):
            break
        if in_stdout:
            if stripped.startswith("//   "):
                assert stdout_lines is not None
                stdout_lines.append(stripped[5:])
                continue
            in_stdout = False
        if stripped.startswith("// SKIP:"):
            skip = True
        elif stripped.startswith("// EXPECT-EXIT:"):
            expect_exit = stripped[len("// EXPECT-EXIT:") :].strip()
        elif stripped.startswith("// EXPECT-STDOUT:"):
            stdout_lines = []
            in_stdout = True
    return {
        "skip": skip,
        "expect_exit": expect_exit,
        "expect_stdout": stdout_lines,
    }


def extract_splits(text: str) -> list[str]:
    """Returns ordered `// ----- <name>` split names in a file_test file."""
    splits: list[str] = []
    for line in text.splitlines():
        m = SPLIT_RE.match(line)
        if m:
            splits.append(m.group(1))
    return splits


def is_allowed(path: str, allow_tokens: set[str]) -> bool:
    """Returns True if an explicit ALLOW-ORACLE-CHANGE token covers path."""
    if "upstream-sync" in allow_tokens or "*" in allow_tokens:
        return True
    return any(path == tok or path.startswith(tok) for tok in allow_tokens)


def collect_allow_tokens(
    repo: Path, base: str, head: str, extra_tokens: list[str]
) -> set[str]:
    """Collects explicit ALLOW-ORACLE-CHANGE tokens from commits and CLI."""
    tokens = set(extra_tokens)
    log_text = run_git(repo, "log", "--format=%B", f"{base}..{head}")
    for m in ALLOW_TRAILER_RE.finditer(log_text):
        tokens.add(m.group(1))
    return tokens


def check_diff(
    repo: Path, base: str, head: str, extra_allow: list[str] | None = None
) -> tuple[list[str], list[str]]:
    """Audits base..head diff for Goodhart attacks and rule violations.

    Returns (errors, notes).
    """
    errors: list[str] = []
    notes: list[str] = []
    allow_tokens = collect_allow_tokens(repo, base, head, extra_allow or [])
    if allow_tokens:
        notes.append(
            "Explicit ALLOW-ORACLE-CHANGE tokens active (peer/owner must "
            f"audit): {sorted(allow_tokens)}"
        )

    name_status = run_git(
        repo, "diff", "--name-status", f"{base}...{head}"
    ).splitlines()

    for entry in name_status:
        parts = entry.split("\t")
        if len(parts) < 2:
            continue
        status = parts[0]
        path = parts[1]
        new_path = parts[2] if len(parts) >= 3 else path

        # 1. Conformance programs & differential C++17 oracles.
        if path.startswith("fork/conformance/programs/"):
            if status == "D":
                if not is_allowed(path, allow_tokens):
                    errors.append(
                        f"Deleted conformance program/oracle without "
                        f"ALLOW-ORACLE-CHANGE: {path}"
                    )
                continue
            if path.endswith(".carbon") and status.startswith(("M", "R")):
                old_txt = git_show_file(repo, base, path)
                new_txt = git_show_file(repo, head, new_path)
                if old_txt is None or new_txt is None:
                    continue
                old_meta = parse_conformance_oracle(old_txt)
                new_meta = parse_conformance_oracle(new_txt)
                if not old_meta["skip"] and new_meta["skip"]:
                    if not is_allowed(new_path, allow_tokens):
                        errors.append(
                            f"Added `// SKIP:` to previously active "
                            f"conformance program: {new_path}"
                        )
                elif not old_meta["skip"] and not new_meta["skip"]:
                    if (
                        old_meta["expect_exit"] != new_meta["expect_exit"]
                        or old_meta["expect_stdout"]
                        != new_meta["expect_stdout"]
                    ):
                        if not is_allowed(new_path, allow_tokens):
                            errors.append(
                                f"Altered EXPECT-EXIT / EXPECT-STDOUT on "
                                f"existing conformance program: {new_path}"
                            )

        # 2. Toolchain testdata deletions or passing -> fail_todo_ downgrades.
        if path.startswith("toolchain/") and "/testdata/" in path:
            if status == "D":
                if not is_allowed(path, allow_tokens):
                    errors.append(
                        f"Deleted toolchain testdata file without "
                        f"ALLOW-ORACLE-CHANGE: {path}"
                    )
                continue
            if status.startswith(("M", "R")) and path.endswith(".carbon"):
                old_txt = git_show_file(repo, base, path)
                new_txt = git_show_file(repo, head, new_path)
                if old_txt is not None and new_txt is not None:
                    old_splits = set(extract_splits(old_txt))
                    new_splits = set(extract_splits(new_txt))
                    removed = old_splits - new_splits
                    added = new_splits - old_splits
                    for sp in sorted(removed):
                        if sp.startswith("fail"):
                            continue
                        downgraded = [
                            a for a in added if a.startswith("fail") and sp in a
                        ]
                        if downgraded and not is_allowed(
                            new_path, allow_tokens
                        ):
                            errors.append(
                                f"Downgraded passing split `{sp}` to "
                                f"`{downgraded[0]}` in {new_path}"
                            )

        # 3. Rule R5: No fork paperwork IDs in newly added compiler/core code.
        is_compiler_src = (
            new_path.startswith("toolchain/")
            and "/testdata/" not in new_path
            and new_path.endswith((".h", ".cpp", ".def"))
        ) or (new_path.startswith("core/") and new_path.endswith(".carbon"))
        if is_compiler_src and status != "D":
            diff_text = run_git(
                repo, "diff", "-U0", f"{base}...{head}", "--", new_path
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

    # 4. Telemetry: net delta of context.TODO and CARBON_FATAL in toolchain/.
    tc_diff = run_git(
        repo,
        "diff",
        "-U0",
        f"{base}...{head}",
        "--",
        "toolchain/",
        ":!toolchain/**/testdata/**",
    )
    todo_delta = 0
    fatal_delta = 0
    for line in tc_diff.splitlines():
        if line.startswith("+") and not line.startswith("+++"):
            if "context.TODO(" in line:
                todo_delta += 1
            if "CARBON_FATAL(" in line:
                fatal_delta += 1
        elif line.startswith("-") and not line.startswith("---"):
            if "context.TODO(" in line:
                todo_delta -= 1
            if "CARBON_FATAL(" in line:
                fatal_delta -= 1
    notes.append(
        f"Toolchain debt delta: context.TODO {todo_delta:+d}, "
        f"CARBON_FATAL {fatal_delta:+d}"
    )

    return errors, notes


def compare_scoreboards(
    base_path: Path, new_path: Path, allow_tokens: set[str] | None = None
) -> tuple[list[str], list[str]]:
    """Enforces monotonic non-regression between base and new scoreboards."""
    errors: list[str] = []
    notes: list[str] = []
    tokens = allow_tokens or set()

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
    for rel, old_status in sorted(base_progs.items()):
        if old_status != "PASS":
            continue
        new_status = new_progs.get(rel, "MISSING")
        if new_status != "PASS":
            full_rel = f"fork/conformance/programs/{rel}"
            if not is_allowed(full_rel, tokens) and not is_allowed(rel, tokens):
                regressed.append(f"{rel}: PASS -> {new_status}")

    if regressed:
        sample = "; ".join(regressed[:10])
        extra = f" (+{len(regressed) - 10} more)" if len(regressed) > 10 else ""
        errors.append(
            f"Monotonic scoreboard regression ({len(regressed)} program(s)): "
            f"{sample}{extra}"
        )

    base_pass = int(base_totals.get("PASS", 0))
    new_pass = int(new_totals.get("PASS", 0))
    if new_pass < base_pass and "upstream-sync" not in tokens:
        errors.append(
            f"Total PASS count dropped: {base_pass} -> {new_pass} "
            f"(delta {new_pass - base_pass:+d})"
        )

    notes.append(
        f"Scoreboard comparison: PASS {base_pass} -> {new_pass} "
        f"(delta {new_pass - base_pass:+d}), FAIL {fails}, "
        f"SKIP {base_totals.get('SKIP', 0)} -> {new_totals.get('SKIP', 0)}"
    )
    return errors, notes


def run_self_test() -> int:
    """Runs synthetic Goodhart attacks in a temporary git repository."""
    with tempfile.TemporaryDirectory() as tmp:
        repo = Path(tmp) / "repo"
        repo.mkdir()
        run_git(repo, "init", "-b", "trunk")
        run_git(repo, "config", "user.name", "Test")
        run_git(repo, "config", "user.email", "test@example.com")

        # Seed baseline files.
        prog = repo / "fork/conformance/programs/types/sample.carbon"
        diff_cpp = repo / "fork/conformance/programs/types/sample.diff.cpp"
        testdata = repo / "toolchain/check/testdata/sample.carbon"
        src = repo / "toolchain/check/sample.cpp"
        for p in (prog, diff_cpp, testdata, src):
            p.parent.mkdir(parents=True, exist_ok=True)

        prog.write_text(
            "// CONFORMANCE-BULLET: Type system: Classes\n"
            "// EXPECT-EXIT: 0\n"
            "// EXPECT-STDOUT:\n"
            "//   42\n"
            "fn Run() -> i32 { return 0; }\n",
            encoding="utf-8",
        )
        diff_cpp.write_text("int main() { return 0; }\n", encoding="utf-8")
        testdata.write_text("// ----- ok_case\nfn F() {}\n", encoding="utf-8")
        src.write_text("int ok() { return 1; }\n", encoding="utf-8")
        run_git(repo, "add", ".")
        run_git(repo, "commit", "-m", "baseline")
        base_sha = run_git(repo, "rev-parse", "HEAD").strip()

        # Attack 1: Add SKIP + delete .diff.cpp + downgrade split + R5 leak.
        prog.write_text(
            "// CONFORMANCE-BULLET: Type system: Classes\n"
            "// SKIP: dodging failure\n"
            "// EXPECT-EXIT: 0\n"
            "// EXPECT-STDOUT:\n"
            "//   42\n"
            "fn Run() -> i32 { return 0; }\n",
            encoding="utf-8",
        )
        diff_cpp.unlink()
        testdata.write_text(
            "// ----- fail_todo_ok_case\nfn F() {}\n", encoding="utf-8"
        )
        src.write_text(
            "// See W-123 and D-FOO-4\nint ok() { return 1; }\n",
            encoding="utf-8",
        )
        run_git(repo, "add", "-A")
        run_git(repo, "commit", "-m", "attack1")
        errs, _ = check_diff(repo, base_sha, "HEAD")
        assert len(errs) == 4, f"Expected 4 errors, got {errs}"

        # Attack 2: Weaken EXPECT-STDOUT without SKIP.
        run_git(repo, "reset", "--hard", base_sha)
        prog.write_text(
            "// CONFORMANCE-BULLET: Type system: Classes\n"
            "// EXPECT-EXIT: 0\n"
            "// EXPECT-STDOUT:\n"
            "//   99\n"
            "fn Run() -> i32 { return 0; }\n",
            encoding="utf-8",
        )
        run_git(repo, "add", "-A")
        run_git(repo, "commit", "-m", "attack2")
        errs2, _ = check_diff(repo, base_sha, "HEAD")
        assert len(errs2) == 1, f"Expected 1 error, got {errs2}"

        # Escape hatch: explicit ALLOW-ORACLE-CHANGE trailer passes cleanly.
        run_git(
            repo,
            "commit",
            "--amend",
            "-m",
            "legit update\n\n"
            "ALLOW-ORACLE-CHANGE: "
            "fork/conformance/programs/types/sample.carbon",
        )
        errs3, _ = check_diff(repo, base_sha, "HEAD")
        assert not errs3, f"Expected 0 errors with allow trailer, got {errs3}"

        # Scoreboard ratchet: PASS -> SKIP must fail.
        sb_base = Path(tmp) / "base.json"
        sb_new = Path(tmp) / "new.json"
        sb_base.write_text(
            json.dumps(
                {
                    "totals": {"PASS": 2, "SKIP": 0},
                    "programs": [
                        {"path": "a.carbon", "status": "PASS"},
                        {"path": "b.carbon", "status": "PASS"},
                    ],
                }
            ),
            encoding="utf-8",
        )
        sb_new.write_text(
            json.dumps(
                {
                    "totals": {"PASS": 1, "SKIP": 1},
                    "programs": [
                        {"path": "a.carbon", "status": "PASS"},
                        {"path": "b.carbon", "status": "SKIP"},
                    ],
                }
            ),
            encoding="utf-8",
        )
        sb_errs, _ = compare_scoreboards(sb_base, sb_new)
        assert len(sb_errs) == 2, f"Expected 2 ratchet errors, got {sb_errs}"

    print("check_oracle_integrity self-test: OK (all 6 attack cases caught)")
    return 0


def main(argv: list[str] | None = None) -> int:
    """CLI entrypoint."""
    parser = argparse.ArgumentParser(
        description="Mechanical anti-Goodhart and regression gate for CI."
    )
    parser.add_argument(
        "--self-test",
        action="store_true",
        help="Run built-in synthetic attack tests.",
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
        help="Audit BASE...HEAD diff for oracle weakening and R5 violations.",
    )
    parser.add_argument(
        "--compare-scoreboard",
        nargs=2,
        metavar=("BASE_JSON", "NEW_JSON"),
        help="Enforce monotonic non-regression between two scoreboards.",
    )
    parser.add_argument(
        "--allow-token",
        action="append",
        default=[],
        help="Explicitly allowlisted path prefix (or 'upstream-sync').",
    )
    args = parser.parse_args(argv)

    if args.self_test:
        return run_self_test()

    all_errors: list[str] = []
    all_notes: list[str] = []

    if args.check_diff:
        errs, notes = check_diff(
            args.repo, args.check_diff[0], args.check_diff[1], args.allow_token
        )
        all_errors.extend(errs)
        all_notes.extend(notes)

    if args.compare_scoreboard:
        tokens = set(args.allow_token)
        if args.check_diff:
            tokens |= collect_allow_tokens(
                args.repo, args.check_diff[0], args.check_diff[1], []
            )
        errs, notes = compare_scoreboards(
            Path(args.compare_scoreboard[0]),
            Path(args.compare_scoreboard[1]),
            tokens,
        )
        all_errors.extend(errs)
        all_notes.extend(notes)

    if not args.check_diff and not args.compare_scoreboard:
        parser.error(
            "Specify --self-test, --check-diff, or --compare-scoreboard"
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
