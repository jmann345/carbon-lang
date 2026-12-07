#!/usr/bin/env python3
"""Deterministic blockers-first & dependency-order enforcement hook.

Enforces two invariants before agents start or promote new feature work in
carbon-lang:
  1. Unresolved repository-wide blockers (`repo_blockers` in `blockers.json`)
     must be resolved in priority/dependency order before branching, pushing,
     opening PRs, or dispatching CI for unrelated features.
  2. Features with prerequisites (`feature_dag` in `blockers.json`) must be
     completed in topological dependency order rather than routed around.

Every node's resolved state is computed deterministically from git history and
tracked files on `origin/trunk` (no manually toggled status flags).

Supports:
  --hook=antigravity   PreToolUse / SessionStart JSON hook contract
  --hook=claude        PreToolUse Bash hook (exit 2 to block)
  --status             Print live resolved/blocked status and next logical work
  --check-branch NAME  Exit 0 if branch NAME is allowed, 1 with reason if not
  --self-test          Run deterministic unit tests over a temp git repo
"""

from __future__ import annotations

__copyright__ = """
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
"""

import argparse
import fnmatch
import json
import re
import shlex
import subprocess
import sys
import tempfile
from collections import deque
from pathlib import Path
from typing import Any

ALWAYS_ALLOWED_BRANCH_GLOBS = ("dev/blocker-first-hook*",)
DESIGN_GATE_EXEMPT_BRANCH_GLOBS = (
    "dev/blocker-first-hook*",
    "dev/upstream-sync-*",
)
DESIGN_GATE_REQUIRED_PREFIXES = ("toolchain/", "core/")
DEFAULT_WIP_EXEMPT_GLOBS = (
    "dev/blocker-first-hook*",
    "dev/fix-*",
    "dev/upstream-sync-*",
)
VALID_CHECK_KINDS = frozenset(
    {
        "git_ancestor",
        "conformance_unskipped",
        "file_exists",
        "file_absent",
        "file_contains",
        "file_not_contains",
        "all_of",
    }
)
DESIGN_GATE_TAG_RE = re.compile(
    r"<!--\s*design-gate:\s*verdict="
    r"(APPROVE|SPLIT_INTO_PREREQUISITES|REDESIGN_FROM_SCRATCH)\s*-->"
)
REVIEW_TAG_RE = re.compile(
    r"<!--\s*review:\s*verdict="
    r"(PASS|REVISE|CHANGES_REQUESTED|SPLIT_INTO_PREREQUISITES|"
    r"REDESIGN_FROM_SCRATCH)\s*-->"
)
GROUNDING_REF_RE = re.compile(
    r"(?:docs/design/|proposals/|toolchain/|core/)[A-Za-z0-9_./-]+"
)


def detect_default_repo() -> Path:
    """Resolve the carbon-lang git repository root automatically."""
    here = Path(__file__).resolve()
    for parent in here.parents:
        if (parent / ".git").exists() and (parent / "fork").is_dir():
            return parent
    return Path("/home/jerbot/projects/carbon-lang")


def _git(repo: Path, args: list[str]) -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        ["git", "-C", str(repo), *args],
        capture_output=True,
        text=True,
        check=False,
    )


def load_config(
    repo: Path,
    manifest: Path | None = None,
    fallback_manifest: Path | None = None,
) -> dict[str, Any]:
    """Load `fork/blockers.json` from explicit path, repo, or fallback."""
    candidates: list[Path] = []
    if manifest is not None:
        candidates.append(manifest)
    else:
        candidates.append(repo / "fork" / "blockers.json")
        if fallback_manifest is not None:
            candidates.append(fallback_manifest)
    for path in candidates:
        if path.is_file():
            data = json.loads(path.read_text(encoding="utf-8"))
            validate_config(data)
            return data
    raise FileNotFoundError(
        f"Could not find blockers.json in {[str(c) for c in candidates]}"
    )


def _validate_resolution_check(node_id: str, check: Any) -> None:
    if (
        not isinstance(check, dict)
        or check.get("kind") not in VALID_CHECK_KINDS
    ):
        raise ValueError(
            f"blockers.json: invalid resolution_check on {node_id!r}"
        )
    if check["kind"] == "all_of":
        subchecks = check.get("checks")
        if not isinstance(subchecks, list) or not subchecks:
            raise ValueError(
                "blockers.json: all_of requires non-empty checks on "
                f"{node_id!r}"
            )
        for sub in subchecks:
            _validate_resolution_check(node_id, sub)


def validate_config(config: dict[str, Any]) -> list[str]:
    """Validate schema and verify the combined dependency DAG is acyclic.

    Returns the deterministic topological ordering of all node IDs.
    """
    if config.get("schema_version") != 1:
        raise ValueError("blockers.json: schema_version must be 1")

    nodes: dict[str, dict[str, Any]] = {}
    for section in ("repo_blockers", "feature_dag"):
        entries = config.get(section, [])
        if not isinstance(entries, list):
            raise ValueError(f"blockers.json: {section} must be a list")
        for entry in entries:
            node_id = entry.get("id")
            if not isinstance(node_id, str) or not node_id:
                raise ValueError(f"blockers.json: missing id in {section}")
            if node_id in nodes:
                raise ValueError(
                    f"blockers.json: duplicate node id {node_id!r}"
                )
            _validate_resolution_check(node_id, entry.get("resolution_check"))
            nodes[node_id] = entry

    in_degree: dict[str, int] = {nid: 0 for nid in nodes}
    dependents: dict[str, list[str]] = {nid: [] for nid in nodes}
    for nid, entry in nodes.items():
        for dep in entry.get("depends_on", []):
            if dep not in nodes:
                raise ValueError(
                    f"blockers.json: {nid!r} depends on unknown node {dep!r}"
                )
            in_degree[nid] += 1
            dependents[dep].append(nid)

    queue: deque[str] = deque(
        sorted(nid for nid, deg in in_degree.items() if deg == 0)
    )
    topo: list[str] = []
    while queue:
        cur = queue.popleft()
        topo.append(cur)
        for nxt in sorted(dependents[cur]):
            in_degree[nxt] -= 1
            if in_degree[nxt] == 0:
                queue.append(nxt)

    if len(topo) != len(nodes):
        cyclic = sorted(nid for nid, deg in in_degree.items() if deg > 0)
        raise ValueError(f"blockers.json: dependency cycle detected: {cyclic}")
    return topo


def evaluate_resolution_check(
    repo: Path, check: dict[str, Any], base_ref: str
) -> bool:
    """Deterministically evaluate whether a node is satisfied on `base_ref`."""
    kind = check["kind"]
    if kind == "git_ancestor":
        res = _git(
            repo, ["merge-base", "--is-ancestor", check["commit"], base_ref]
        )
        return res.returncode == 0

    if kind == "all_of":
        return all(
            evaluate_resolution_check(repo, sub, base_ref)
            for sub in check["checks"]
        )

    path = check["path"]
    if kind == "file_exists":
        res = _git(repo, ["cat-file", "-e", f"{base_ref}:{path}"])
        return res.returncode == 0

    if kind == "file_absent":
        res = _git(repo, ["cat-file", "-e", f"{base_ref}:{path}"])
        return res.returncode != 0

    if kind == "conformance_unskipped":
        res = _git(repo, ["show", f"{base_ref}:{path}"])
        if res.returncode != 0:
            return False
        for line in res.stdout.splitlines():
            if line.lstrip().startswith("// SKIP:"):
                return False
        return True

    if kind == "file_contains":
        res = _git(repo, ["show", f"{base_ref}:{path}"])
        if res.returncode != 0:
            return False
        return check["substring"] in res.stdout

    if kind == "file_not_contains":
        res = _git(repo, ["show", f"{base_ref}:{path}"])
        if res.returncode != 0:
            return False
        return check["substring"] not in res.stdout

    raise ValueError(f"Unknown resolution_check kind: {kind!r}")


def resolve_base_ref(repo: Path, preferred: str = "origin/trunk") -> str:
    """Choose `origin/trunk` when present, else `trunk`, else `HEAD`."""
    for candidate in (preferred, "trunk", "main", "HEAD"):
        if (
            _git(
                repo, ["rev-parse", "--verify", "--quiet", candidate]
            ).returncode
            == 0
        ):
            return candidate
    return "HEAD"


def compute_state(
    repo: Path, config: dict[str, Any], base_ref: str | None = None
) -> dict[str, Any]:
    """Compute live resolved/unresolved status and active frontier."""
    topo = validate_config(config)
    ref = base_ref or resolve_base_ref(repo)

    all_nodes: dict[str, dict[str, Any]] = {}
    for entry in config.get("repo_blockers", []):
        all_nodes[entry["id"]] = {**entry, "_section": "repo_blockers"}
    for entry in config.get("feature_dag", []):
        all_nodes[entry["id"]] = {**entry, "_section": "feature_dag"}

    resolved: dict[str, bool] = {
        nid: evaluate_resolution_check(repo, node["resolution_check"], ref)
        for nid, node in all_nodes.items()
    }

    unresolved_blockers = [
        entry
        for entry in config.get("repo_blockers", [])
        if not resolved[entry["id"]]
    ]
    unresolved_blockers.sort(key=lambda e: (e.get("priority", 999), e["id"]))

    unblocked_blockers = [
        b
        for b in unresolved_blockers
        if all(resolved[dep] for dep in b.get("depends_on", []))
    ]
    active_blockers: list[dict[str, Any]] = []
    if unblocked_blockers:
        min_prio = min(b.get("priority", 999) for b in unblocked_blockers)
        active_blockers = [
            b for b in unblocked_blockers if b.get("priority", 999) == min_prio
        ]

    unblocked_features = [
        f
        for f in config.get("feature_dag", [])
        if not resolved[f["id"]]
        and all(resolved[dep] for dep in f.get("depends_on", []))
    ]

    return {
        "base_ref": ref,
        "topo": topo,
        "all_nodes": all_nodes,
        "resolved": resolved,
        "unresolved_blockers": unresolved_blockers,
        "active_blockers": active_blockers,
        "unblocked_features": unblocked_features,
    }


def _matches_any(name: str, globs: list[str] | tuple[str, ...]) -> bool:
    return any(fnmatch.fnmatch(name, pattern) for pattern in globs)


def _transitive_unmet_deps(
    node_id: str,
    all_nodes: dict[str, dict[str, Any]],
    resolved: dict[str, bool],
    topo: list[str],
) -> list[str]:
    needed: set[str] = set()
    stack = list(all_nodes[node_id].get("depends_on", []))
    while stack:
        dep = stack.pop()
        if dep in needed or resolved[dep]:
            continue
        needed.add(dep)
        stack.extend(all_nodes[dep].get("depends_on", []))
    return [nid for nid in topo if nid in needed]


def evaluate_branch(
    repo: Path, config: dict[str, Any], branch: str, base_ref: str | None = None
) -> tuple[bool, str]:
    """Return `(allowed, reason)` for starting/pushing/promoting `branch`."""
    if not branch or branch in ("trunk", "main", "HEAD"):
        return True, "non-feature ref"
    if _matches_any(branch, ALWAYS_ALLOWED_BRANCH_GLOBS):
        return True, "blocker-hook maintenance branch is always allowed"

    state = compute_state(repo, config, base_ref=base_ref)
    active_blockers = state["active_blockers"]

    # 1. Repository-wide blockers take absolute precedence.
    if active_blockers:
        for blocker in active_blockers:
            if _matches_any(branch, blocker.get("allowed_branch_globs", [])):
                return True, f"resolves active blocker {blocker['id']}"
        lines = [
            f"BLOCKED (blockers-first policy): cannot start or advance "
            f"branch `{branch}` while repository blocker(s) remain "
            f"unresolved on `{state['base_ref']}`:",
        ]
        for b in active_blockers:
            globs = ", ".join(b.get("allowed_branch_globs", []))
            lines.append(
                f"  - [{b['id']}] (P{b.get('priority', '?')}): {b['summary']}"
            )
            lines.append(f"    Allowed branches: {globs}")
        lines.append(
            "Resolve the active blocker(s) first (nothing is out of scope) "
            "before starting or advancing other features."
        )
        return False, "\n".join(lines)

    # 2. Enforce logical prerequisite order across the feature DAG.
    all_nodes = state["all_nodes"]
    resolved = state["resolved"]
    topo = state["topo"]

    for feature in config.get("feature_dag", []):
        if _matches_any(branch, feature.get("branch_globs", [])):
            unmet = _transitive_unmet_deps(
                feature["id"], all_nodes, resolved, topo
            )
            if unmet:
                ready = [
                    dep
                    for dep in unmet
                    if all(
                        resolved[p]
                        for p in all_nodes[dep].get("depends_on", [])
                    )
                ]
                lines = [
                    f"BLOCKED (logical dependency order): branch `{branch}` "
                    f"implements `{feature['id']}`, which has {len(unmet)} "
                    f"unresolved prerequisite(s) on `{state['base_ref']}` "
                    "(in completion order):",
                ]
                for dep in unmet:
                    marker = " [NEXT UNBLOCKED]" if dep in ready else ""
                    lines.append(
                        f"  - {dep}{marker}: {all_nodes[dep]['summary']}"
                    )
                lines.append(
                    "Complete the prerequisite feature(s) in topological "
                    "order instead of working around them."
                )
                return False, "\n".join(lines)
            return True, f"all prerequisites for {feature['id']} are resolved"

    return (
        True,
        "all repo blockers resolved and no unmet feature prerequisites",
    )


def _split_shell_segments(command: str) -> list[str]:
    """Split a shell command on `&&`, `||`, `;`, and newlines outside quotes."""
    segments: list[str] = []
    buf: list[str] = []
    in_single = False
    in_double = False
    escape = False
    i = 0
    n = len(command)
    while i < n:
        ch = command[i]
        if escape:
            buf.append(ch)
            escape = False
            i += 1
            continue
        if ch == "\\" and not in_single:
            buf.append(ch)
            escape = True
            i += 1
            continue
        if ch == "'" and not in_double:
            in_single = not in_single
            buf.append(ch)
            i += 1
            continue
        if ch == '"' and not in_single:
            in_double = not in_double
            buf.append(ch)
            i += 1
            continue
        if not in_single and not in_double:
            if ch in (";", "\n"):
                seg = "".join(buf).strip()
                if seg:
                    segments.append(seg)
                buf = []
                i += 1
                continue
            if command[i : i + 2] in ("&&", "||"):
                seg = "".join(buf).strip()
                if seg:
                    segments.append(seg)
                buf = []
                i += 2
                continue
        buf.append(ch)
        i += 1
    tail = "".join(buf).strip()
    if tail:
        segments.append(tail)
    return segments


def _current_branch(repo: Path) -> str:
    res = _git(repo, ["rev-parse", "--abbrev-ref", "HEAD"])
    return res.stdout.strip() if res.returncode == 0 else ""


def _parse_git_segment(tokens: list[str]) -> tuple[str | None, Path | None]:
    """Return `(branch, explicit_repo)` if git creates/pushes a branch."""
    if not tokens or tokens[0] != "git":
        return None, None
    i = 1
    repo_override: Path | None = None
    while i < len(tokens):
        tok = tokens[i]
        if tok == "-C" and i + 1 < len(tokens):
            repo_override = Path(tokens[i + 1])
            i += 2
            continue
        if tok in ("-c", "--git-dir", "--work-tree") and i + 1 < len(tokens):
            i += 2
            continue
        if tok.startswith("-"):
            i += 1
            continue
        break
    if i >= len(tokens):
        return None, repo_override

    sub = tokens[i]
    rest = tokens[i + 1 :]

    if sub == "checkout":
        for idx, tok in enumerate(rest):
            if tok in ("-b", "-B") and idx + 1 < len(rest):
                return rest[idx + 1], repo_override
            if tok.startswith("-b") and len(tok) > 2:
                return tok[2:], repo_override
            if tok.startswith("-B") and len(tok) > 2:
                return tok[2:], repo_override
        return None, repo_override

    if sub == "switch":
        for idx, tok in enumerate(rest):
            if tok in (
                "-c",
                "-C",
                "--create",
                "--force-create",
            ) and idx + 1 < len(rest):
                return rest[idx + 1], repo_override
        return None, repo_override

    if sub == "branch":
        readonly_or_delete = {
            "-a",
            "--all",
            "-r",
            "--remotes",
            "-v",
            "-vv",
            "--list",
            "--show-current",
            "-d",
            "-D",
            "--delete",
            "-m",
            "-M",
            "--move",
            "--contains",
            "--no-contains",
            "--merged",
            "--no-merged",
        }
        if any(tok in readonly_or_delete for tok in rest):
            return None, repo_override
        positional = [tok for tok in rest if not tok.startswith("-")]
        if positional:
            return positional[0], repo_override
        return None, repo_override

    if sub == "push":
        if any(tok in ("-d", "--delete") for tok in rest):
            return None, repo_override
        positional = []
        skip_next = False
        for tok in rest:
            if skip_next:
                skip_next = False
                continue
            if tok in ("-o", "--push-option", "--repo"):
                skip_next = True
                continue
            if tok.startswith("-"):
                continue
            positional.append(tok)
        if len(positional) >= 2:
            refspec = positional[1]
            if refspec.startswith(":"):
                return None, repo_override
            target = refspec.split(":")[-1]
            target = re.sub(r"^refs/heads/", "", target)
            return target, repo_override
        return "__CURRENT_BRANCH__", repo_override

    return None, repo_override


def _parse_gh_segment(tokens: list[str]) -> tuple[str | None, bool]:
    """Return `(branch_or_sentinel, targets_carbon_repo)` for gated `gh`."""
    if len(tokens) < 3 or tokens[0] != "gh":
        return None, False

    targets_carbon = any("carbon-lang" in tok for tok in tokens)
    sub1, sub2 = tokens[1], tokens[2]
    rest = tokens[3:]

    if sub1 == "pr" and sub2 == "create":
        for idx, tok in enumerate(rest):
            if tok in ("--head", "-H") and idx + 1 < len(rest):
                return rest[idx + 1], targets_carbon
            if tok.startswith("--head="):
                return tok.split("=", 1)[1], targets_carbon
        return "__CURRENT_BRANCH__", targets_carbon

    if sub1 == "pr" and sub2 == "ready":
        return "__PR_READY__", targets_carbon

    if sub1 == "workflow" and sub2 == "run":
        for idx, tok in enumerate(rest):
            if tok in ("--ref", "-r") and idx + 1 < len(rest):
                return rest[idx + 1], targets_carbon
            if tok.startswith("--ref="):
                return tok.split("=", 1)[1], targets_carbon
        return "__CURRENT_BRANCH__", targets_carbon

    return None, targets_carbon


def _is_in_repo(path: Path, repo: Path) -> bool:
    try:
        return path.resolve().is_relative_to(repo.resolve())
    except OSError:
        return str(path).startswith(str(repo))


def _command_touches_repo(command: str, cwd: Path, repo: Path) -> bool:
    if _is_in_repo(cwd, repo):
        return True
    return str(repo) in command or "jmann345/carbon-lang" in command


def evaluate_command(
    command: str,
    cwd: Path,
    repo: Path,
    config: dict[str, Any],
    base_ref: str | None = None,
) -> tuple[bool, str]:
    """Inspect a shell command string and return `(allowed, reason)`."""
    if not _command_touches_repo(command, cwd, repo):
        return True, "command does not target carbon-lang"

    effective_cwd = cwd
    for segment in _split_shell_segments(command):
        try:
            tokens = shlex.split(segment)
        except ValueError:
            tokens = segment.split()
        if not tokens:
            continue

        if tokens[0] == "cd" and len(tokens) >= 2:
            target_dir = Path(tokens[1]).expanduser()
            effective_cwd = (
                target_dir
                if target_dir.is_absolute()
                else effective_cwd / target_dir
            )
            continue

        while tokens and "=" in tokens[0] and not tokens[0].startswith("-"):
            tokens = tokens[1:]
        if not tokens:
            continue

        branch, repo_override = _parse_git_segment(tokens)
        if branch is not None:
            target_repo = repo_override or (
                effective_cwd if _is_in_repo(effective_cwd, repo) else repo
            )
            if not _is_in_repo(target_repo, repo):
                continue
            resolved_branch = (
                _current_branch(repo)
                if branch == "__CURRENT_BRANCH__"
                else branch
            )
            allowed, reason = evaluate_branch(
                repo, config, resolved_branch, base_ref
            )
            if not allowed:
                return False, reason
            continue

        gh_target, targets_carbon = _parse_gh_segment(tokens)
        if gh_target is not None:
            if not (targets_carbon or _is_in_repo(effective_cwd, repo)):
                continue
            if gh_target == "__PR_READY__":
                state = compute_state(repo, config, base_ref=base_ref)
                if state["active_blockers"]:
                    cur = _current_branch(repo)
                    allowed, reason = evaluate_branch(
                        repo, config, cur, base_ref
                    )
                    if not allowed:
                        return False, reason
                continue
            resolved_branch = (
                _current_branch(repo)
                if gh_target == "__CURRENT_BRANCH__"
                else gh_target
            )
            allowed, reason = evaluate_branch(
                repo, config, resolved_branch, base_ref
            )
            if not allowed:
                return False, reason

    return True, "allowed"


def format_status(
    repo: Path, config: dict[str, Any], base_ref: str | None = None
) -> str:
    state = compute_state(repo, config, base_ref=base_ref)
    resolved = state["resolved"]
    lines = [f"Blockers-First Status (against `{state['base_ref']}`):"]

    if state["active_blockers"]:
        lines.append("ACTIVE REPO BLOCKERS (must resolve before new features):")
        for b in state["active_blockers"]:
            lines.append(
                f"  * [P{b.get('priority', '?')}] {b['id']}: {b['summary']}"
            )
        blocked_blockers = [
            b
            for b in state["unresolved_blockers"]
            if b not in state["active_blockers"]
        ]
        if blocked_blockers:
            lines.append("QUEUED REPO BLOCKERS (waiting on earlier blockers):")
            for b in blocked_blockers:
                deps = ", ".join(b.get("depends_on", []))
                lines.append(
                    f"  - [P{b.get('priority', '?')}] {b['id']} (after {deps})"
                )
    else:
        lines.append("REPO BLOCKERS: ALL RESOLVED")
        if state["unblocked_features"]:
            lines.append(
                "NEXT UNBLOCKED FEATURES (logical topological frontier):"
            )
            for f in state["unblocked_features"]:
                lines.append(f"  * {f['id']}: {f['summary']}")
        else:
            lines.append("All tracked feature_dag items are resolved!")

    done = [nid for nid in state["topo"] if resolved[nid]]
    lines.append(
        f"Progress: {len(done)}/{len(state['topo'])} tracked nodes resolved."
    )
    return "\n".join(lines)


def handle_antigravity_hook(repo: Path, fallback_manifest: Path | None) -> int:
    raw = sys.stdin.read().strip()
    payload = json.loads(raw) if raw else {}
    event = payload.get("hookEventName", "")

    try:
        config = load_config(repo, fallback_manifest=fallback_manifest)
    except Exception as exc:  # noqa: BLE001
        if event == "PreToolUse":
            reason = f"blockers-first hook failed to load blockers.json: {exc}"
            print(json.dumps({"decision": "deny", "reason": reason}))
            return 0
        print(json.dumps({}))
        return 0

    if event == "SessionStart":
        summary = format_status(repo, config)
        msg = (
            "[Blockers-First & Design-Gate Hook Active]\n"
            + summary
            + "\nMandatory engineering workflow:\n"
            "  1. Resolve active blockers and prerequisites in logical order "
            "before starting downstream features.\n"
            "  2. Treat fork/conformance/ as a regression net ONLY — scope "
            "work from docs/design/, proposals/, and compiler invariants.\n"
            "  3. Before editing toolchain/ or core/, run an independent "
            "hostile Design Gate executing "
            ".agents/skills/upstream_maintainer_review/SKILL.md "
            "(mode=design-gate) and record "
            "`<!-- design-gate: verdict=APPROVE -->` with Pass 0 checks A1-A8 "
            "on the Draft PR."
        )
        print(
            json.dumps(
                {"injectSteps": [{"systemMessage": {"systemMessage": msg}}]}
            )
        )
        return 0

    if event == "PreToolUse":
        tool_call = payload.get("toolCall", {})
        if tool_call.get("name") != "run_command":
            print(json.dumps({"decision": "allow"}))
            return 0
        args = tool_call.get("args", {})
        command = args.get("CommandLine", "")
        cwd = Path(payload.get("cwd") or ".")
        allowed, reason = evaluate_command(command, cwd, repo, config)
        if allowed:
            print(json.dumps({"decision": "allow"}))
        else:
            print(json.dumps({"decision": "deny", "reason": reason}))
        return 0

    print(json.dumps({}))
    return 0


def handle_claude_hook(repo: Path, fallback_manifest: Path | None) -> int:
    raw = sys.stdin.read().strip()
    payload = json.loads(raw) if raw else {}
    tool_name = payload.get("tool_name", "")
    if tool_name != "Bash":
        return 0

    command = payload.get("tool_input", {}).get("command", "")
    cwd = Path(payload.get("cwd") or repo)
    config = load_config(repo, fallback_manifest=fallback_manifest)
    allowed, reason = evaluate_command(command, cwd, repo, config)
    if not allowed:
        print(reason, file=sys.stderr)
        return 2
    return 0


def _has_manifest_allow_trailer(
    repo: Path, base_ref: str, head_ref: str
) -> bool:
    """Return True if a non-merge commit authorizes manifest weakening."""
    res = _git(
        repo,
        ["log", "--no-merges", "--format=%B", f"{base_ref}..{head_ref}"],
    )
    if res.returncode != 0:
        return False
    for line in res.stdout.splitlines():
        if line.strip() == "ALLOW-ORACLE-CHANGE: fork/blockers.json":
            return True
    return False


def check_manifest_diff(
    repo: Path, base_ref: str, head_ref: str
) -> tuple[bool, str]:
    """Ensure `fork/blockers.json` edits do not delete/weaken unresolved nodes.

    Adding new blockers or dependencies is always allowed. Deleting an
    unresolved blocker/feature, changing its `resolution_check`, or removing
    any `depends_on` edge on an unresolved node requires an explicit
    `ALLOW-ORACLE-CHANGE: fork/blockers.json` trailer on a non-merge commit.
    """
    head_show = _git(repo, ["show", f"{head_ref}:fork/blockers.json"])
    if head_show.returncode != 0:
        return False, "fork/blockers.json is missing at head"
    head_cfg = json.loads(head_show.stdout)
    validate_config(head_cfg)

    base_show = _git(repo, ["show", f"{base_ref}:fork/blockers.json"])
    if base_show.returncode != 0:
        return True, "fork/blockers.json newly added (valid DAG)"

    base_cfg = json.loads(base_show.stdout)
    base_state = compute_state(repo, base_cfg, base_ref=base_ref)
    head_nodes: dict[str, dict[str, Any]] = {}
    for sec in ("repo_blockers", "feature_dag"):
        for entry in head_cfg.get(sec, []):
            head_nodes[entry["id"]] = entry

    violations: list[str] = []
    for nid, base_node in base_state["all_nodes"].items():
        if base_state["resolved"][nid]:
            continue
        if nid not in head_nodes:
            violations.append(
                f"Removed unresolved node `{nid}` from fork/blockers.json"
            )
            continue
        head_node = head_nodes[nid]
        if head_node.get("resolution_check") != base_node.get(
            "resolution_check"
        ):
            violations.append(
                f"Altered `resolution_check` on unresolved node `{nid}`"
            )
        base_deps = set(base_node.get("depends_on", []))
        head_deps = set(head_node.get("depends_on", []))
        dropped = sorted(base_deps - head_deps)
        if dropped:
            violations.append(
                f"Removed prerequisite(s) {dropped} from unresolved `{nid}`"
            )
        if base_node.get("_section") == "repo_blockers":
            base_globs = set(base_node.get("allowed_branch_globs", []))
            head_globs = set(head_node.get("allowed_branch_globs", []))
            added_globs = sorted(head_globs - base_globs)
            if added_globs:
                violations.append(
                    f"Widened allowed_branch_globs ({added_globs}) on "
                    f"unresolved repo blocker `{nid}`"
                )

    if violations and not _has_manifest_allow_trailer(repo, base_ref, head_ref):
        lines = [
            "BLOCKED (anti-Goodhart manifest guard): fork/blockers.json "
            "weakened unresolved blocker/dependency rules without "
            "`ALLOW-ORACLE-CHANGE: fork/blockers.json`:"
        ]
        lines.extend(f"  - {v}" for v in violations)
        return False, "\n".join(lines)

    return True, "fork/blockers.json manifest diff: OK"


def check_design_gate(
    repo: Path,
    base_ref: str,
    head_ref: str,
    branch: str,
    discussion: list[dict[str, Any]],
) -> tuple[bool, str]:
    """Verify compiler/stdlib PRs passed the hostile Design Gate (Pass 0).

    Requires:
      - Latest `<!-- design-gate: verdict=... -->` is `APPROVE`.
      - Approved Design Gate entry evaluates all 8 Pass 0 checks (A1-A8) as
        `PASS` with zero `FAIL`.
      - Discussion grounds the work in at least one upstream spec or code path
        (`docs/design/`, `proposals/`, `toolchain/`, or `core/`).
      - No subsequent `<!-- review: verdict=REDESIGN_FROM_SCRATCH -->` or
        `SPLIT_INTO_PREREQUISITES` veto occurred after the approved Design Gate.
    """
    if _matches_any(branch, DESIGN_GATE_EXEMPT_BRANCH_GLOBS):
        return True, f"design-gate exempt branch `{branch}`"

    diff_res = _git(repo, ["diff", "--name-only", base_ref, head_ref])
    if diff_res.returncode != 0:
        err = diff_res.stderr.strip()
        return False, f"design-gate failed to inspect git diff: {err}"
    changed = [p.strip() for p in diff_res.stdout.splitlines() if p.strip()]
    code_files = [
        p for p in changed if p.startswith(DESIGN_GATE_REQUIRED_PREFIXES)
    ]
    if not code_files:
        return True, "design-gate exempt: no toolchain/ or core/ changes"

    timeline: list[tuple[int, str, str, str]] = []
    full_text_parts: list[str] = []
    seq = 0
    for entry in discussion:
        body = str(entry.get("body") or "")
        full_text_parts.append(body)
        # Preserve in-entry tag ordering as well as cross-entry ordering.
        tags: list[tuple[int, str, str]] = []
        for m in DESIGN_GATE_TAG_RE.finditer(body):
            tags.append((m.start(), "design-gate", m.group(1)))
        for m in REVIEW_TAG_RE.finditer(body):
            tags.append((m.start(), "review", m.group(1)))
        tags.sort(key=lambda item: item[0])
        for _, kind, verdict in tags:
            timeline.append((seq, kind, verdict, body))
            seq += 1

    dg_events = [ev for ev in timeline if ev[1] == "design-gate"]
    if not dg_events:
        return (
            False,
            "BLOCKED (design gate required): PR modifies compiler/stdlib files "
            f"({len(code_files)} file(s) under toolchain/ or core/) without a "
            "recorded `<!-- design-gate: verdict=APPROVE -->` from an "
            "independent hostile review executing "
            "`.agents/skills/upstream_maintainer_review/SKILL.md` "
            "(mode=design-gate).",
        )

    latest_dg_seq, _, latest_dg_verdict, approved_body = dg_events[-1]
    if latest_dg_verdict != "APPROVE":
        return (
            False,
            "BLOCKED (design gate rejected): latest Design Gate verdict is "
            f"`{latest_dg_verdict}`. Re-approach from the ground up or split "
            "prerequisites into `fork/blockers.json` before obtaining a new "
            "`<!-- design-gate: verdict=APPROVE -->`.",
        )

    # Check for subsequent hard architectural vetoes during code review.
    later_reviews = [
        ev for ev in timeline if ev[1] == "review" and ev[0] > latest_dg_seq
    ]
    if later_reviews:
        latest_rev_verdict = later_reviews[-1][2]
        if latest_rev_verdict in (
            "REDESIGN_FROM_SCRATCH",
            "SPLIT_INTO_PREREQUISITES",
        ):
            return (
                False,
                "BLOCKED (hostile code review veto): latest review verdict is "
                f"`{latest_rev_verdict}`. Discard this approach, redesign from "
                "the ground up, and obtain a fresh Design Gate approval.",
            )

    missing_checks: list[str] = []
    failed_checks: list[str] = []
    for idx in range(1, 9):
        aid = f"A{idx}"
        fail_pat = re.compile(
            rf"\|\s*{aid}\s*\|[^\n]*\|\s*FAIL\s*\|", re.IGNORECASE
        )
        pass_pat = re.compile(
            rf"\|\s*{aid}\s*\|[^\n]*\|\s*PASS\s*\|", re.IGNORECASE
        )
        if fail_pat.search(approved_body):
            failed_checks.append(aid)
        elif not pass_pat.search(approved_body):
            missing_checks.append(aid)

    if failed_checks or missing_checks:
        problems = []
        if failed_checks:
            problems.append(f"FAIL on {failed_checks}")
        if missing_checks:
            problems.append(f"missing PASS rows for {missing_checks}")
        return (
            False,
            "BLOCKED (incomplete Pass 0 audit): approved Design Gate entry "
            f"must explicitly evaluate A1-A8 as PASS ({'; '.join(problems)}).",
        )

    if not GROUNDING_REF_RE.search("\n".join(full_text_parts)):
        return (
            False,
            "BLOCKED (ungrounded design): PR discussion must cite at least "
            "one upstream spec or source path (`docs/design/`, `proposals/`, "
            "`toolchain/`, or `core/`).",
        )

    return (
        True,
        f"design gate: OK ({len(code_files)} toolchain/core file(s), "
        "Pass 0 A1-A8 verified)",
    )


def check_wip_limit(
    branch: str, config: dict[str, Any], open_prs: list[dict[str, Any]]
) -> tuple[bool, str]:
    """Enforce cap on active non-draft feature PRs."""
    exempt_globs = tuple(
        config.get("wip_exempt_branch_globs", DEFAULT_WIP_EXEMPT_GLOBS)
    )
    if _matches_any(branch, exempt_globs):
        return True, f"WIP-limit exempt branch `{branch}`"

    limit = int(config.get("max_active_feature_prs", 2))
    active = [
        pr
        for pr in open_prs
        if not pr.get("isDraft", False)
        and not _matches_any(str(pr.get("headRefName", "")), exempt_globs)
    ]
    if len(active) > limit:
        listing = ", ".join(
            f"#{pr.get('number')} ({pr.get('headRefName')})" for pr in active
        )
        return (
            False,
            f"BLOCKED (WIP limit {limit}): {len(active)} non-draft feature PRs "
            f"are active ({listing}). Merge, close, or convert excess PRs to "
            "Draft so at most "
            f"{limit} active feature PRs run at once.",
        )
    return (
        True,
        f"WIP limit: OK ({len(active)}/{limit} active non-draft feature PRs)",
    )


def run_self_test() -> int:
    """Deterministic unit tests for schema, cycles, and hook gating."""
    cyclic_cfg = {
        "schema_version": 1,
        "repo_blockers": [],
        "feature_dag": [
            {
                "id": "a",
                "summary": "A",
                "branch_globs": ["dev/a*"],
                "depends_on": ["b"],
                "resolution_check": {"kind": "file_exists", "path": "a"},
            },
            {
                "id": "b",
                "summary": "B",
                "branch_globs": ["dev/b*"],
                "depends_on": ["a"],
                "resolution_check": {"kind": "file_exists", "path": "b"},
            },
        ],
    }
    try:
        validate_config(cyclic_cfg)
        raise AssertionError("Expected cycle detection failure")
    except ValueError as exc:
        assert "cycle" in str(exc), f"Unexpected error: {exc}"

    with tempfile.TemporaryDirectory() as tmp:
        repo = Path(tmp) / "carbon-lang"
        repo.mkdir()
        assert _git(repo, ["init", "-b", "trunk"]).returncode == 0
        assert (
            _git(repo, ["config", "user.email", "test@example.com"]).returncode
            == 0
        )
        assert _git(repo, ["config", "user.name", "Test"]).returncode == 0

        (repo / "fail_todo.carbon").write_text("// TODO\n", encoding="utf-8")
        (repo / "prog.carbon").write_text(
            "// SKIP: blocked\nfn Run() -> i32 { return 0; }\n",
            encoding="utf-8",
        )
        assert _git(repo, ["add", "."]).returncode == 0
        assert _git(repo, ["commit", "-m", "base"]).returncode == 0
        base_sha = _git(repo, ["rev-parse", "HEAD"]).stdout.strip()

        assert _git(repo, ["checkout", "-b", "upstream-tip"]).returncode == 0
        (repo / "upstream.txt").write_text("upstream\n", encoding="utf-8")
        assert _git(repo, ["add", "upstream.txt"]).returncode == 0
        assert _git(repo, ["commit", "-m", "upstream commit"]).returncode == 0
        upstream_sha = _git(repo, ["rev-parse", "HEAD"]).stdout.strip()
        assert _git(repo, ["checkout", "trunk"]).returncode == 0
        assert (
            _git(
                repo, ["update-ref", "refs/remotes/origin/trunk", base_sha]
            ).returncode
            == 0
        )

        cfg = {
            "schema_version": 1,
            "repo_blockers": [
                {
                    "id": "sync-1",
                    "priority": 1,
                    "summary": "Merge upstream commit",
                    "allowed_branch_globs": ["dev/sync-1*"],
                    "resolution_check": {
                        "kind": "git_ancestor",
                        "commit": upstream_sha,
                    },
                }
            ],
            "feature_dag": [
                {
                    "id": "prereq-a",
                    "summary": "Remove fail_todo.carbon",
                    "branch_globs": ["dev/prereq-a*"],
                    "depends_on": ["sync-1"],
                    "resolution_check": {
                        "kind": "file_absent",
                        "path": "fail_todo.carbon",
                    },
                },
                {
                    "id": "downstream-b",
                    "summary": "Un-skip prog.carbon",
                    "branch_globs": ["dev/downstream-b*"],
                    "depends_on": ["prereq-a"],
                    "resolution_check": {
                        "kind": "conformance_unskipped",
                        "path": "prog.carbon",
                    },
                },
            ],
        }

        ok, reason = evaluate_command(
            "git checkout -b dev/downstream-b", repo, repo, cfg
        )
        assert not ok and "sync-1" in reason, (ok, reason)

        ok, reason = evaluate_command(
            "echo sneaky && git switch -c dev/prereq-a", repo, repo, cfg
        )
        assert not ok and "sync-1" in reason, (ok, reason)

        ok, reason = evaluate_command(
            "gh workflow run fork_ci.yaml --ref dev/downstream-b",
            repo,
            repo,
            cfg,
        )
        assert not ok and "sync-1" in reason, (ok, reason)

        ok, reason = evaluate_command(
            "git checkout -b dev/sync-1-fix && git push origin dev/sync-1-fix",
            repo,
            repo,
            cfg,
        )
        assert ok, reason

        ok, reason = evaluate_command(
            "git checkout -b dev/anything", Path("/tmp"), repo, cfg
        )
        assert ok, reason

        assert (
            _git(
                repo, ["merge", "--no-ff", upstream_sha, "-m", "merge sync-1"]
            ).returncode
            == 0
        )
        merged_sha = _git(repo, ["rev-parse", "HEAD"]).stdout.strip()
        assert (
            _git(
                repo, ["update-ref", "refs/remotes/origin/trunk", merged_sha]
            ).returncode
            == 0
        )

        ok, reason = evaluate_command(
            "git checkout -b dev/prereq-a", repo, repo, cfg
        )
        assert ok, reason

        ok, reason = evaluate_command(
            "git checkout -b dev/downstream-b", repo, repo, cfg
        )
        assert not ok and "prereq-a" in reason, (ok, reason)

        (repo / "fail_todo.carbon").unlink()
        assert _git(repo, ["add", "-A"]).returncode == 0
        assert _git(repo, ["commit", "-m", "resolve prereq-a"]).returncode == 0
        sha2 = _git(repo, ["rev-parse", "HEAD"]).stdout.strip()
        assert (
            _git(
                repo, ["update-ref", "refs/remotes/origin/trunk", sha2]
            ).returncode
            == 0
        )

        ok, reason = evaluate_command(
            "git checkout -b dev/downstream-b", repo, repo, cfg
        )
        assert ok, reason

        (repo / "fork").mkdir(exist_ok=True)
        cfg_open = {
            "schema_version": 1,
            "repo_blockers": [
                {
                    "id": "open-blk",
                    "priority": 1,
                    "summary": "Still open",
                    "allowed_branch_globs": ["dev/open-blk*"],
                    "resolution_check": {
                        "kind": "file_exists",
                        "path": "never_created.txt",
                    },
                }
            ],
            "feature_dag": [
                {
                    "id": "feat-x",
                    "summary": "X",
                    "branch_globs": ["dev/feat-x*"],
                    "depends_on": ["open-blk"],
                    "resolution_check": {
                        "kind": "file_exists",
                        "path": "never_x.txt",
                    },
                }
            ],
        }
        (repo / "fork" / "blockers.json").write_text(
            json.dumps(cfg_open), encoding="utf-8"
        )
        assert _git(repo, ["add", "fork/blockers.json"]).returncode == 0
        assert _git(repo, ["commit", "-m", "add blockers"]).returncode == 0
        m_base = _git(repo, ["rev-parse", "HEAD"]).stdout.strip()

        weakened = json.loads(json.dumps(cfg_open))
        weakened["feature_dag"][0]["depends_on"] = []
        (repo / "fork" / "blockers.json").write_text(
            json.dumps(weakened), encoding="utf-8"
        )
        assert _git(repo, ["add", "fork/blockers.json"]).returncode == 0
        assert _git(repo, ["commit", "-m", "drop dep"]).returncode == 0
        ok, reason = check_manifest_diff(repo, m_base, "HEAD")
        assert not ok and "feat-x" in reason, (ok, reason)

        trailer_msg = (
            "Authorize edit\n\nALLOW-ORACLE-CHANGE: fork/blockers.json"
        )
        assert (
            _git(
                repo, ["commit", "--allow-empty", "-m", trailer_msg]
            ).returncode
            == 0
        )
        ok, reason = check_manifest_diff(repo, m_base, "HEAD")
        assert ok, reason

        # Test file_not_contains and all_of resolution checks.
        (repo / "toolchain").mkdir(exist_ok=True)
        (repo / "toolchain" / "bug.cpp").write_text(
            "bad_pattern();\n", encoding="utf-8"
        )
        assert _git(repo, ["add", "toolchain/bug.cpp"]).returncode == 0
        assert _git(repo, ["commit", "-m", "add buggy cpp"]).returncode == 0
        bug_sha = _git(repo, ["rev-parse", "HEAD"]).stdout.strip()

        not_contains_chk = {
            "kind": "all_of",
            "checks": [
                {
                    "kind": "file_not_contains",
                    "path": "toolchain/bug.cpp",
                    "substring": "bad_pattern()",
                }
            ],
        }
        assert not evaluate_resolution_check(repo, not_contains_chk, bug_sha)
        (repo / "toolchain" / "bug.cpp").write_text(
            "good_pattern();\n", encoding="utf-8"
        )
        assert _git(repo, ["add", "toolchain/bug.cpp"]).returncode == 0
        assert _git(repo, ["commit", "-m", "fix buggy cpp"]).returncode == 0
        fix_sha = _git(repo, ["rev-parse", "HEAD"]).stdout.strip()
        assert evaluate_resolution_check(repo, not_contains_chk, fix_sha)

        # Test Design Gate enforcement.
        ok, reason = check_design_gate(
            repo, bug_sha, fix_sha, "dev/fix-bug", []
        )
        assert not ok and "design gate required" in reason, (ok, reason)

        ok, reason = check_design_gate(
            repo, bug_sha, fix_sha, "dev/upstream-sync-123", []
        )
        assert ok and "exempt" in reason, (ok, reason)

        good_table = "\n".join(
            f"| A{i} | Check {i} | PASS | verified |" for i in range(1, 9)
        )
        good_approve = (
            "<!-- design-gate: verdict=APPROVE -->\n"
            "Grounded in toolchain/bug.cpp.\n"
            f"{good_table}\n"
        )
        ok, reason = check_design_gate(
            repo,
            bug_sha,
            fix_sha,
            "dev/fix-bug",
            [{"body": good_approve}],
        )
        assert ok, reason

        incomplete_approve = (
            "<!-- design-gate: verdict=APPROVE -->\n"
            "Grounded in toolchain/bug.cpp.\n"
            "| A1 | Check 1 | PASS | ok |\n"
        )
        ok, reason = check_design_gate(
            repo,
            bug_sha,
            fix_sha,
            "dev/fix-bug",
            [{"body": incomplete_approve}],
        )
        assert not ok and "A2" in reason, (ok, reason)

        ok, reason = check_design_gate(
            repo,
            bug_sha,
            fix_sha,
            "dev/fix-bug",
            [
                {"body": good_approve},
                {"body": "<!-- review: verdict=REDESIGN_FROM_SCRATCH -->"},
            ],
        )
        assert not ok and "REDESIGN_FROM_SCRATCH" in reason, (ok, reason)

        ok, reason = check_design_gate(
            repo,
            bug_sha,
            fix_sha,
            "dev/fix-bug",
            [
                {"body": good_approve},
                {"body": "<!-- review: verdict=REDESIGN_FROM_SCRATCH -->"},
                {"body": good_approve},
            ],
        )
        assert ok, reason

        # Test WIP limit enforcement.
        wip_cfg: dict[str, Any] = {
            "max_active_feature_prs": 2,
            "wip_exempt_branch_globs": [
                "dev/blocker-first-hook*",
                "dev/fix-*",
                "dev/upstream-sync-*",
            ],
        }
        prs = [
            {"number": 1, "isDraft": False, "headRefName": "dev/feat-1"},
            {"number": 2, "isDraft": False, "headRefName": "dev/feat-2"},
            {"number": 3, "isDraft": True, "headRefName": "dev/feat-3"},
            {"number": 4, "isDraft": False, "headRefName": "dev/fix-asan"},
        ]
        ok, reason = check_wip_limit("dev/feat-2", wip_cfg, prs)
        assert ok, reason
        prs.append({"number": 5, "isDraft": False, "headRefName": "dev/feat-5"})
        ok, reason = check_wip_limit("dev/feat-5", wip_cfg, prs)
        assert not ok and "WIP limit 2" in reason, (ok, reason)
        ok, reason = check_wip_limit("dev/fix-asan", wip_cfg, prs)
        assert ok and "exempt" in reason, (ok, reason)

    print("check_blockers_first self-test: OK (all assertions passed)")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--repo", type=Path, default=detect_default_repo())
    parser.add_argument("--manifest", type=Path, default=None)
    parser.add_argument(
        "--fallback-manifest",
        type=Path,
        default=Path(__file__).resolve().parent / "blockers.json",
    )
    parser.add_argument("--base-ref", default=None)
    parser.add_argument(
        "--hook", choices=("antigravity", "claude"), default=None
    )
    parser.add_argument("--status", action="store_true")
    parser.add_argument("--check-branch", default=None)
    parser.add_argument(
        "--check-manifest-diff", nargs=2, metavar=("BASE", "HEAD")
    )
    parser.add_argument(
        "--check-design-gate",
        nargs=4,
        metavar=("BASE", "HEAD", "BRANCH", "DISCUSSION_JSON"),
    )
    parser.add_argument(
        "--check-wip-limit",
        nargs=2,
        metavar=("BRANCH", "OPEN_PRS_JSON"),
    )
    parser.add_argument("--self-test", action="store_true")
    args = parser.parse_args()

    if args.self_test:
        return run_self_test()

    if args.hook == "antigravity":
        return handle_antigravity_hook(args.repo, args.fallback_manifest)

    if args.hook == "claude":
        return handle_claude_hook(args.repo, args.fallback_manifest)

    if args.check_manifest_diff is not None:
        base_ref, head_ref = args.check_manifest_diff
        ok, reason = check_manifest_diff(args.repo, base_ref, head_ref)
        print(reason)
        return 0 if ok else 1

    if args.check_design_gate is not None:
        base_ref, head_ref, branch, discussion_path = args.check_design_gate
        discussion = json.loads(Path(discussion_path).read_text("utf-8"))
        ok, reason = check_design_gate(
            args.repo, base_ref, head_ref, branch, discussion
        )
        print(reason)
        return 0 if ok else 1

    config = load_config(
        args.repo,
        manifest=args.manifest,
        fallback_manifest=args.fallback_manifest,
    )
    if args.check_wip_limit is not None:
        branch, open_prs_path = args.check_wip_limit
        open_prs = json.loads(Path(open_prs_path).read_text("utf-8"))
        ok, reason = check_wip_limit(branch, config, open_prs)
        print(reason)
        return 0 if ok else 1

    if args.check_branch is not None:
        allowed, reason = evaluate_branch(
            args.repo, config, args.check_branch, base_ref=args.base_ref
        )
        print(reason)
        return 0 if allowed else 1

    print(format_status(args.repo, config, base_ref=args.base_ref))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
