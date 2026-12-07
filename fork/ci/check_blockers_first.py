#!/usr/bin/env python3
"""Blockers-first & dependency-order checks: local hook and Fork CI guard.

Checks two invariants before agents start or promote new feature work in
carbon-lang:
  1. Unresolved repository-wide blockers (`repo_blockers` in `blockers.json`)
     must be resolved in priority/dependency order before branching, pushing,
     opening PRs, or dispatching CI for unrelated features.
  2. Features with prerequisites (`feature_dag` in `blockers.json`) must be
     completed in topological dependency order rather than routed around.

Every node's resolved state is computed from git history and tracked files on
`origin/trunk` (no manually toggled status flags).

The two hook modes are an early warning in the agent's own shell, not
enforcement: they read the working-tree manifest, recognise only the plain
command forms, and block nothing except a command they identified as a push,
a branch creation, a pull-request create/ready or a workflow dispatch. The
`--check-*` modes are what Fork CI runs on a pull request, and a red result
there binds a merge only once a GitHub ruleset requires the `Gate Result`
check (see "What is enforced where" in fork/process.md).

Supports:
  --hook=antigravity   PreToolUse / SessionStart JSON hook contract
  --hook=claude        PreToolUse Bash hook (exit 2 to block)
  --status             Print live resolved/blocked status and next logical work
  --check-branch NAME  Exit 0 if branch NAME is allowed, 1 with reason if not
  --check-manifest-diff BASE HEAD
                       Exit 1 if fork/blockers.json was weakened
  --check-design-gate BASE HEAD BRANCH DISCUSSION_JSON
                       Exit 1 if a toolchain/core change has no approval record
  --check-wip-limit BRANCH OPEN_PRS_JSON
                       Exit 1 if too many non-draft feature PRs are open
  --merge-discussion-json OUT IN...
                       Merge the pull request's body, comments and reviews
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
import os
import re
import shlex
import shutil
import subprocess
import sys
import tempfile
from collections import deque
from pathlib import Path
from typing import Any

ALWAYS_ALLOWED_BRANCH_GLOBS = ("dev/blocker-first-hook*",)
DESIGN_GATE_EXEMPT_BRANCH_GLOBS = ("dev/upstream-sync-*",)
DESIGN_GATE_REQUIRED_PREFIXES = ("toolchain/", "core/")
DEFAULT_WIP_EXEMPT_GLOBS = (
    "dev/blocker-first-hook*",
    "dev/upstream-sync-*",
)
WILDCARD_BRANCH_GLOBS = frozenset({"*", "**", "dev/*", "dev/**"})
# Rulebook R7: nothing is pushed to these branches directly.
PROTECTED_PUSH_BRANCHES = frozenset({"trunk", "main"})
# Marks a push destination in `_parse_git_segment` results (a branch name
# cannot contain `:`).
PUSH_TARGET_PREFIX = "push:"
# Paths that are never "records", whatever `records_only_globs` says.
RECORDS_ONLY_NEVER_PATHS = frozenset(
    {
        "fork/blockers.json",
        "fork/rulebook.md",
        "fork/process.md",
        "fork/LESSONS.md",
    }
)
RECORDS_ONLY_NEVER_PREFIXES = ("fork/ci/", "fork/conformance/")
REVIEWER_INDEPENDENCE_UNENFORCED = (
    "UNENFORCED: reviewer independence (approval records are accepted from "
    "any account, including the author's)"
)
HEREDOC_RE = re.compile(
    r"<<(-?)[ \t]*(?:'([^'\n]+)'|\"([^\"\n]+)\"|\\?([A-Za-z_][A-Za-z0-9_]*))"
)
HEREDOC_SHELL_RE = re.compile(
    r"(?:^|[\s|;&(/])(?:(?:ba|da|k|z)?sh|source)(?=\s|$)"
)
VALID_CHECK_KINDS = frozenset(
    {
        "git_ancestor",
        "conformance_unskipped",
        "file_exists",
        "file_absent",
        "file_contains",
        "file_not_contains",
        "file_not_matches",
        "all_of",
    }
)
DESIGN_GATE_TAG_RE = re.compile(
    r"^[ \t]*<!--\s*design-gate:\s*verdict="
    r"(APPROVE|SPLIT_INTO_PREREQUISITES|REDESIGN_FROM_SCRATCH)\s*-->[ \t]*$",
    re.MULTILINE,
)
REVIEW_TAG_RE = re.compile(
    r"^[ \t]*<!--\s*review:\s*verdict="
    r"(PASS|REVISE|CHANGES_REQUESTED|SPLIT_INTO_PREREQUISITES|"
    r"REDESIGN_FROM_SCRATCH)\s*-->[ \t]*$",
    re.MULTILINE,
)
PASS0_ROW_RE = re.compile(
    r"^[ \t]*\|\s*A([1-8])\s*\|\s*([^|\n]+?)\s*\|\s*(PASS|FAIL)\s*\|\s*"
    r"([^|\n]+?)\s*\|[ \t]*$",
    re.MULTILINE | re.IGNORECASE,
)
GROUNDING_REF_RE = re.compile(
    r"(?:docs/design/|proposals/|toolchain/|core/)[A-Za-z0-9_./-]+"
)
FENCE_OPEN_RE = re.compile(r"^[ \t]*(`{3,}|~{3,})([^\n]*)$")
INLINE_CODE_RE = re.compile(r"`[^`\n]+`")


def detect_default_repo() -> Path:
    """Resolve the carbon-lang git repository root automatically."""
    here = Path(__file__).resolve()
    for parent in here.parents:
        if (parent / ".git").exists() and (parent / "fork").is_dir():
            return parent
    cwd = Path.cwd().resolve()
    for parent in (cwd, *cwd.parents):
        if (parent / ".git").exists() and (parent / "fork").is_dir():
            return parent
    for candidate in (
        cwd / "projects" / "carbon-lang",
        Path.home() / "projects" / "carbon-lang",
    ):
        if (candidate / ".git").exists() and (candidate / "fork").is_dir():
            return candidate
    return cwd


def default_fallback_manifest() -> Path:
    """Resolve sibling or parent `blockers.json` fallback cleanly."""
    here = Path(__file__).resolve().parent
    repo_manifest = here.parent / "blockers.json"
    if repo_manifest.is_file():
        return repo_manifest
    return here / "blockers.json"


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


def _require_nonempty_str(node_id: str, check: dict[str, Any], key: str) -> str:
    val = check.get(key)
    if not isinstance(val, str) or not val:
        raise ValueError(
            f"blockers.json: {check.get('kind')} requires non-empty "
            f"{key!r} on {node_id!r}"
        )
    return val


def _validate_resolution_check(node_id: str, check: Any) -> None:
    if (
        not isinstance(check, dict)
        or check.get("kind") not in VALID_CHECK_KINDS
    ):
        raise ValueError(
            f"blockers.json: invalid resolution_check on {node_id!r}"
        )
    kind = check["kind"]
    if kind == "all_of":
        subchecks = check.get("checks")
        if not isinstance(subchecks, list) or not subchecks:
            raise ValueError(
                "blockers.json: all_of requires non-empty checks on "
                f"{node_id!r}"
            )
        for sub in subchecks:
            _validate_resolution_check(node_id, sub)
    elif kind == "git_ancestor":
        _require_nonempty_str(node_id, check, "commit")
    elif kind in ("file_exists", "file_absent", "conformance_unskipped"):
        _require_nonempty_str(node_id, check, "path")
    elif kind in ("file_contains", "file_not_contains"):
        _require_nonempty_str(node_id, check, "path")
        _require_nonempty_str(node_id, check, "substring")
    elif kind == "file_not_matches":
        _require_nonempty_str(node_id, check, "path")
        pat = _require_nonempty_str(node_id, check, "pattern")
        try:
            re.compile(pat)
        except re.error as exc:
            raise ValueError(
                f"blockers.json: invalid regex on {node_id!r}: {exc}"
            ) from exc


def validate_config(config: dict[str, Any]) -> list[str]:
    """Validate schema and verify the combined dependency DAG is acyclic.

    Returns the deterministic topological ordering of all node IDs.
    """
    if config.get("schema_version") != 1:
        raise ValueError("blockers.json: schema_version must be 1")

    records_globs = config.get("records_only_globs", [])
    if not isinstance(records_globs, list) or not all(
        isinstance(g, str) and g for g in records_globs
    ):
        raise ValueError(
            "blockers.json: records_only_globs must be a list of non-empty "
            "strings"
        )
    identity = config.get("review_identity", {})
    logins = (
        identity.get("reviewer_logins", [])
        if isinstance(identity, dict)
        else None
    )
    if not isinstance(logins, list) or not all(
        isinstance(login, str) and login.strip() for login in logins
    ):
        raise ValueError(
            "blockers.json: review_identity must be an object whose "
            "reviewer_logins is a list of non-empty strings"
        )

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

    if kind == "file_not_matches":
        res = _git(repo, ["show", f"{base_ref}:{path}"])
        if res.returncode != 0:
            return False
        return re.search(check["pattern"], res.stdout) is None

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


def _diff_changed_files(
    repo: Path, base_ref: str, head_ref: str
) -> tuple[list[str] | None, str]:
    """Return changed file paths between merge-base(base, head) and head."""
    mb_res = _git(repo, ["merge-base", base_ref, head_ref])
    diff_base = (
        mb_res.stdout.strip()
        if mb_res.returncode == 0 and mb_res.stdout.strip()
        else base_ref
    )
    # `--no-renames`: a file moved out of a path must still list that path.
    diff_res = _git(
        repo, ["diff", "--name-only", "--no-renames", diff_base, head_ref]
    )
    if diff_res.returncode != 0:
        return None, diff_res.stderr.strip()
    return [p.strip() for p in diff_res.stdout.splitlines() if p.strip()], ""


def _reviewer_logins(config: dict[str, Any]) -> list[str]:
    """Return the configured independent-reviewer logins, lower-cased."""
    identity = config.get("review_identity") or {}
    return [
        str(login).strip().lower()
        for login in identity.get("reviewer_logins", [])
    ]


def _is_records_path(path: str, globs: list[str]) -> bool:
    """Return True if `path` is a plain record file under `fork/`."""
    if (
        not path.startswith("fork/")
        or path in RECORDS_ONLY_NEVER_PATHS
        or path.startswith(RECORDS_ONLY_NEVER_PREFIXES)
    ):
        return False
    return any(fnmatch.fnmatchcase(path, pattern) for pattern in globs)


def _records_only_change(
    repo: Path, config: dict[str, Any], base_ref: str, head_ref: str
) -> list[str] | None:
    """Return the changed paths if base..head only touches record files.

    Returns None for an empty diff, an unreadable diff, or any other path.
    """
    globs = config.get("records_only_globs", [])
    if not globs:
        return None
    changed, _ = _diff_changed_files(repo, base_ref, head_ref)
    if not changed or not all(_is_records_path(p, globs) for p in changed):
        return None
    return changed


def evaluate_branch(
    repo: Path,
    config: dict[str, Any],
    branch: str,
    base_ref: str | None = None,
    head_ref: str | None = None,
) -> tuple[bool, str]:
    """Return `(allowed, reason)` for starting/pushing/promoting `branch`."""
    if not branch or branch in ("trunk", "main", "HEAD"):
        return True, "non-feature ref"
    if _matches_any(branch, ALWAYS_ALLOWED_BRANCH_GLOBS):
        if head_ref is not None:
            ref = base_ref or resolve_base_ref(repo)
            changed, err = _diff_changed_files(repo, ref, head_ref)
            if changed is None:
                return False, f"failed to inspect diff: {err}"
            if any(
                p.startswith(DESIGN_GATE_REQUIRED_PREFIXES) for p in changed
            ):
                return (
                    False,
                    f"BLOCKED: maintenance branch `{branch}` may not bypass "
                    "blockers while modifying toolchain/ or core/ files.",
                )
        return True, "blocker-hook maintenance branch is allowed (harness only)"

    # CI path only: the hooks pass no head ref and never see the diff.
    if base_ref is not None and head_ref is not None:
        records = _records_only_change(repo, config, base_ref, head_ref)
        if records is not None:
            return (
                True,
                f"records-only change ({len(records)} file(s), every changed "
                "path matches records_only_globs)",
            )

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
        if config.get("records_only_globs"):
            lines.append(
                "Note: a records-only pull request (every changed path "
                "matches `records_only_globs` in fork/blockers.json) passes "
                "in CI; the local hooks judge the branch name alone and "
                "cannot see that."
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


def _skip_heredoc_bodies(
    command: str, pos: int, heredocs: list[tuple[str, bool]]
) -> int:
    """Return the offset just past the here-document bodies starting at `pos`.

    A body whose terminator line is missing is left in place and parsed as
    commands, so an unterminated `<<` cannot hide the lines that follow it.
    """
    for word, strip_tabs in heredocs:
        scan = pos
        end = -1
        while end < 0:
            nl = command.find("\n", scan)
            line = command[scan : nl if nl >= 0 else len(command)]
            if (line.lstrip("\t") if strip_tabs else line) == word:
                end = nl + 1 if nl >= 0 else len(command)
            elif nl < 0:
                return pos
            scan = nl + 1
        pos = end
    return pos


def _split_shell_segments(command: str) -> list[str]:
    """Split a shell command on `&&`, `||`, `;`, and newlines outside quotes.

    The body of a here-document is text, not commands, and is skipped: except
    when the line that opens it also names a shell (`bash <<EOF`,
    `cat <<EOF | sh`), whose input does run as commands.
    """
    segments: list[str] = []
    buf: list[str] = []
    heredocs: list[tuple[str, bool]] = []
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
            if command.startswith("<<<", i):
                buf.append("<<<")
                i += 3
                continue
            heredoc = HEREDOC_RE.match(command, i) if ch == "<" else None
            if heredoc is not None:
                line_start = command.rfind("\n", 0, i) + 1
                line_end = command.find("\n", i)
                if line_end < 0:
                    line_end = n
                if not HEREDOC_SHELL_RE.search(command[line_start:line_end]):
                    word = heredoc.group(2) or heredoc.group(3)
                    heredocs.append(
                        (word or heredoc.group(4), bool(heredoc.group(1)))
                    )
                buf.append(heredoc.group(0))
                i = heredoc.end()
                continue
            if ch in (";", "\n"):
                seg = "".join(buf).strip()
                if seg:
                    segments.append(seg)
                buf = []
                i += 1
                if ch == "\n" and heredocs:
                    i = _skip_heredoc_bodies(command, i, heredocs)
                    heredocs = []
                continue
            if command[i : i + 2] in ("&&", "||"):
                seg = "".join(buf).strip()
                if seg:
                    segments.append(seg)
                buf = []
                i += 2
                continue
            if ch == "|":
                seg = "".join(buf).strip()
                if seg:
                    segments.append(seg)
                buf = []
                i += 1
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


def _strip_cmd_wrappers(tokens: list[str]) -> list[str]:
    """Strip env assignments and command/env/exec wrappers from tokens."""
    while tokens:
        tok = tokens[0]
        if "=" in tok and not tok.startswith("-"):
            tokens = tokens[1:]
            continue
        base = Path(tok).name
        if base in ("env", "command", "builtin", "exec"):
            tokens = tokens[1:]
            while tokens and tokens[0].startswith("-"):
                tokens = tokens[1:]
            continue
        break
    return tokens


def _normalize_refspec_target(refspec: str) -> str | None:
    if refspec.startswith(":"):
        return None
    target = refspec.split(":")[-1].lstrip("+")
    target = re.sub(r"^refs/heads/", "", target)
    return target or None


def _refspec_destination(refspec: str) -> str:
    """Return the branch a push refspec writes to, a deletion included."""
    return re.sub(r"^refs/heads/", "", refspec.lstrip("+").split(":")[-1])


def _parse_git_segment(tokens: list[str]) -> tuple[list[str], Path | None]:
    """Return `(branches, explicit_repo)` if git creates/renames/pushes.

    A push destination is returned with `PUSH_TARGET_PREFIX` in front, so the
    caller can tell `git push origin trunk` from `git branch trunk`.
    """
    if not tokens or Path(tokens[0]).name != "git":
        return [], None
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
        return [], repo_override

    sub = tokens[i]
    rest = tokens[i + 1 :]

    if sub == "checkout":
        for idx, tok in enumerate(rest):
            if tok in ("-b", "-B") and idx + 1 < len(rest):
                return [rest[idx + 1]], repo_override
            if tok.startswith(("-b", "-B")) and len(tok) > 2:
                return [tok[2:]], repo_override
        return [], repo_override

    if sub == "switch":
        for idx, tok in enumerate(rest):
            if tok in (
                "-c",
                "-C",
                "--create",
                "--force-create",
            ) and idx + 1 < len(rest):
                return [rest[idx + 1]], repo_override
            if tok.startswith(("-c", "-C")) and len(tok) > 2:
                return [tok[2:]], repo_override
            if tok.startswith(("--create=", "--force-create=")):
                return [tok.split("=", 1)[1]], repo_override
        return [], repo_override

    if sub == "worktree" and rest and rest[0] == "add":
        wt_rest = rest[1:]
        for idx, tok in enumerate(wt_rest):
            if tok in ("-b", "-B") and idx + 1 < len(wt_rest):
                return [wt_rest[idx + 1]], repo_override
            if tok.startswith(("-b", "-B")) and len(tok) > 2:
                return [tok[2:]], repo_override
        return [], repo_override

    if sub == "branch":
        if any(tok in ("-m", "-M", "--move") for tok in rest):
            positional = [tok for tok in rest if not tok.startswith("-")]
            if positional:
                return [positional[-1]], repo_override
            return [], repo_override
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
            "--contains",
            "--no-contains",
            "--merged",
            "--no-merged",
        }
        if any(tok in readonly_or_delete for tok in rest):
            return [], repo_override
        positional = [tok for tok in rest if not tok.startswith("-")]
        if positional:
            return [positional[0]], repo_override
        return [], repo_override

    if sub == "push":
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
        # Every push result carries PUSH_TARGET_PREFIX. Deleting a protected
        # branch is a push to it; any other deletion stays ungated.
        protected = [
            dest
            for refspec in positional[1:]
            if (dest := _refspec_destination(refspec))
            in PROTECTED_PUSH_BRANCHES
        ]
        if any(tok in ("-d", "--delete") for tok in rest):
            targets = protected
        elif len(positional) >= 2:
            targets = [
                t
                for refspec in positional[1:]
                if (t := _normalize_refspec_target(refspec)) is not None
            ]
            targets += [dest for dest in protected if dest not in targets]
        elif "--tags" in rest:
            # Tags only: no branch is pushed.
            targets = []
        else:
            targets = ["__CURRENT_BRANCH__"]
        return [PUSH_TARGET_PREFIX + t for t in targets], repo_override

    return [], repo_override


def _parse_gh_segment(tokens: list[str]) -> tuple[str | None, bool]:
    """Return `(branch_or_sentinel, targets_carbon_repo)` for gated `gh`."""
    if not tokens or Path(tokens[0]).name != "gh":
        return None, False

    targets_carbon = any("carbon-lang" in tok for tok in tokens)
    idx = 1
    while idx < len(tokens):
        tok = tokens[idx]
        if tok in ("-R", "--repo", "--hostname") and idx + 1 < len(tokens):
            idx += 2
            continue
        if tok.startswith(("--repo=", "--hostname=", "-R")):
            idx += 1
            continue
        if tok.startswith("-"):
            idx += 1
            continue
        break
    if idx + 1 >= len(tokens):
        return None, targets_carbon

    sub1, sub2 = tokens[idx], tokens[idx + 1]
    rest = tokens[idx + 2 :]

    if sub1 == "pr" and sub2 == "create":
        for i, tok in enumerate(rest):
            if tok in ("--head", "-H") and i + 1 < len(rest):
                return rest[i + 1], targets_carbon
            if tok.startswith("--head="):
                return tok.split("=", 1)[1], targets_carbon
        return "__CURRENT_BRANCH__", targets_carbon

    if sub1 == "pr" and sub2 == "ready":
        if "--undo" in rest:
            # Converting to draft takes work out of the queue: never gated.
            return None, targets_carbon
        return "__PR_READY__", targets_carbon

    if sub1 == "workflow" and sub2 == "run":
        for i, tok in enumerate(rest):
            if tok in ("--ref", "-r") and i + 1 < len(rest):
                return rest[i + 1], targets_carbon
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
    if (
        str(repo) in command
        or repo.name in command
        or "jmann345/carbon-lang" in command
    ):
        return True
    return False


def _segment_tokens(segment: str) -> list[str]:
    try:
        return shlex.split(segment)
    except ValueError:
        return segment.split()


def _command_has_gated_action(command: str) -> bool:
    """Return True if `command` pushes, creates a branch, or runs gated `gh`.

    Pure text parsing with the same parsers `evaluate_command` uses: it reads
    no file and runs no git, so a hook can let every other command through
    even when the manifest or the repository is unusable.
    """
    for segment in _split_shell_segments(command):
        tokens = _strip_cmd_wrappers(_segment_tokens(segment))
        if not tokens:
            continue
        if _parse_git_segment(tokens)[0]:
            return True
        if _parse_gh_segment(tokens)[0] is not None:
            return True
    return False


def _protected_push_message(branch: str) -> str:
    return (
        f"BLOCKED (rulebook R7: nothing is pushed to `{branch}` directly): "
        f"this `git push` has `{branch}` as its destination, which is refused "
        "whatever the blockers' state. Push a `dev/<topic>` branch and open a "
        "pull request against `trunk` instead."
    )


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
        tokens = _segment_tokens(segment)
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

        tokens = _strip_cmd_wrappers(tokens)
        if not tokens:
            continue

        branches, repo_override = _parse_git_segment(tokens)
        if branches:
            if repo_override is not None:
                target_repo = (
                    repo_override
                    if repo_override.is_absolute()
                    else effective_cwd / repo_override
                )
            else:
                # After an explicit `cd` out of the repository the command
                # acts on some other repository: do not judge it as this one.
                target_repo = (
                    effective_cwd
                    if _is_in_repo(effective_cwd, repo) or effective_cwd != cwd
                    else repo
                )
            if not _is_in_repo(target_repo, repo):
                continue
            for target in branches:
                is_push = target.startswith(PUSH_TARGET_PREFIX)
                branch = target.removeprefix(PUSH_TARGET_PREFIX)
                resolved_branch = (
                    _current_branch(repo)
                    if branch == "__CURRENT_BRANCH__"
                    or (is_push and branch in ("HEAD", "@"))
                    else branch
                )
                if is_push and resolved_branch in PROTECTED_PUSH_BRANCHES:
                    return False, _protected_push_message(resolved_branch)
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
                cur = _current_branch(repo)
                if state["active_blockers"]:
                    if cur in ("", "trunk", "main", "HEAD"):
                        return (
                            False,
                            "BLOCKED (blockers-first policy): checkout the "
                            "active blocker branch before running "
                            "`gh pr ready` while repo blockers are unresolved.",
                        )
                    allowed, reason = evaluate_branch(
                        repo, config, cur, base_ref
                    )
                    if not allowed:
                        return False, reason
                else:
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


def _hook_manifest_error(exc: Exception) -> str:
    """Block message for a gated action when the manifest is unusable."""
    return (
        "BLOCKED (blockers-first hook): this command pushes, creates a "
        "branch, opens or readies a pull request, or dispatches a workflow, "
        "and fork/blockers.json could not be loaded or evaluated, so the "
        "action cannot be judged.\n"
        f"Cause: {type(exc).__name__}: {exc}\n"
        "Repair the manifest first. These commands are not gated and still "
        "work:\n"
        "  git status\n"
        "  git diff -- fork/blockers.json\n"
        "  git merge --abort\n"
        "  git checkout -- fork/blockers.json\n"
        "  git show origin/trunk:fork/blockers.json > fork/blockers.json\n"
        "  python3 -B fork/ci/check_blockers_first.py --status"
    )


def _evaluate_hook_command(
    command: str, cwd: Path, repo: Path, fallback_manifest: Path | None
) -> tuple[bool, str]:
    """Judge one hook command; only a gated action can ever be blocked.

    The gated-action test comes first and needs neither the manifest nor git,
    so read-only and repair commands pass even when `fork/blockers.json` is
    missing, malformed or full of conflict markers.
    """
    if not _command_has_gated_action(command):
        return True, "no gated action"
    if not _command_touches_repo(command, cwd, repo):
        return True, "command does not target carbon-lang"
    try:
        config = load_config(repo, fallback_manifest=fallback_manifest)
        return evaluate_command(command, cwd, repo, config)
    except Exception as exc:  # noqa: BLE001
        return False, _hook_manifest_error(exc)


def handle_antigravity_hook(repo: Path, fallback_manifest: Path | None) -> int:
    raw = sys.stdin.read().strip()
    payload = json.loads(raw) if raw else {}
    event = payload.get("hookEventName", "")

    if event == "SessionStart":
        try:
            config = load_config(repo, fallback_manifest=fallback_manifest)
            summary = format_status(repo, config)
        except Exception as exc:  # noqa: BLE001
            summary = (
                "WARNING: fork/blockers.json could not be loaded or evaluated "
                f"({type(exc).__name__}: {exc}); no blocker status is "
                "available and pushes, branch creation and pull-request "
                "actions will be refused until it is repaired."
            )
        msg = (
            "[Blockers-First & Design-Gate Hook Active]\n"
            "This hook is an early warning in your own shell, not "
            "enforcement: Fork CI judges the pull request.\n"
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
        allowed, reason = _evaluate_hook_command(
            command, cwd, repo, fallback_manifest
        )
        if allowed:
            print(json.dumps({"decision": "allow"}))
        else:
            print(json.dumps({"decision": "deny", "reason": reason}))
        return 0

    print(json.dumps({}))
    return 0


def handle_claude_hook(repo: Path, fallback_manifest: Path | None) -> int:
    try:
        raw = sys.stdin.read().strip()
        payload = json.loads(raw) if raw else {}
        tool_name = payload.get("tool_name", "")
        if tool_name != "Bash":
            return 0

        command = payload.get("tool_input", {}).get("command", "")
        if not isinstance(command, str):
            raise TypeError("tool_input.command is not a string")
        cwd = Path(payload.get("cwd") or repo)
    except Exception as exc:  # noqa: BLE001
        # No command could be read, so nothing was identified as gated.
        print(
            "blockers-first hook could not read its input "
            f"({type(exc).__name__}: {exc}); this command is not blocked. "
            "Fork CI still judges the pull request.",
            file=sys.stderr,
        )
        return 0
    allowed, reason = _evaluate_hook_command(
        command, cwd, repo, fallback_manifest
    )
    if not allowed:
        print(reason, file=sys.stderr)
        return 2
    return 0


def _has_manifest_allow_trailer(
    repo: Path, base_ref: str, head_ref: str
) -> bool:
    """Return True if a non-merge commit trailer authorizes manifest edits."""
    res = _git(
        repo,
        [
            "log",
            "--no-merges",
            "--format=%(trailers:key=ALLOW-ORACLE-CHANGE,valueonly,"
            "separator=%x1e)",
            f"{base_ref}..{head_ref}",
        ],
    )
    if res.returncode != 0:
        return False
    for line in res.stdout.splitlines():
        for raw_val in line.split("\x1e"):
            if raw_val.strip() == "fork/blockers.json":
                return True
    return False


def _is_wildcard_glob(pattern: str) -> bool:
    stripped = pattern.strip()
    if stripped in WILDCARD_BRANCH_GLOBS or "?" in stripped or "[" in stripped:
        return True
    body = stripped[4:] if stripped.startswith("dev/") else stripped
    prefix = re.split(r"[*?\[\]]", body, maxsplit=1)[0]
    return sum(1 for ch in prefix if ch.isalnum()) < 3


def check_manifest_diff(
    repo: Path, base_ref: str, head_ref: str
) -> tuple[bool, str]:
    """Ensure `fork/blockers.json` edits do not delete/weaken rules.

    Adding new non-preempting blockers or dependencies is allowed. Any
    weakening of policy caps, unresolved blockers, unresolved feature DAG
    edges, the records-only path list or the reviewer identity list requires
    an `ALLOW-ORACLE-CHANGE: fork/blockers.json` git trailer on a non-merge
    commit. The committer writes that trailer, so it marks the change for
    audit; it is not an authorisation by anyone else.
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
            head_nodes[entry["id"]] = {**entry, "_section": sec}

    violations: list[str] = []

    base_limit = int(base_cfg.get("max_active_feature_prs", 2))
    head_limit = int(head_cfg.get("max_active_feature_prs", 2))
    if head_limit > base_limit:
        violations.append(
            f"Raised max_active_feature_prs ({base_limit} -> {head_limit})"
        )

    base_wip_exempt = set(
        base_cfg.get("wip_exempt_branch_globs", DEFAULT_WIP_EXEMPT_GLOBS)
    )
    head_wip_exempt = set(
        head_cfg.get("wip_exempt_branch_globs", DEFAULT_WIP_EXEMPT_GLOBS)
    )
    added_wip_exempt = sorted(head_wip_exempt - base_wip_exempt)
    if added_wip_exempt:
        violations.append(
            f"Widened wip_exempt_branch_globs ({added_wip_exempt})"
        )

    added_records = sorted(
        set(head_cfg.get("records_only_globs", []))
        - set(base_cfg.get("records_only_globs", []))
    )
    if added_records:
        violations.append(f"Widened records_only_globs ({added_records})")

    base_logins = set(_reviewer_logins(base_cfg))
    head_logins = set(_reviewer_logins(head_cfg))
    removed_logins = sorted(base_logins - head_logins)
    if removed_logins:
        violations.append(
            f"Removed reviewer_logins ({removed_logins}) from review_identity"
        )
    # Naming the first reviewer turns the check on; widening an existing
    # list changes who may approve.
    added_logins = sorted(head_logins - base_logins)
    if base_logins and added_logins:
        violations.append(
            f"Added reviewer_logins ({added_logins}) to a non-empty "
            "review_identity"
        )

    active_base_prios = [
        b.get("priority", 999) for b in base_state["active_blockers"]
    ]
    min_active_prio = min(active_base_prios) if active_base_prios else None

    for nid, base_node in base_state["all_nodes"].items():
        if base_state["resolved"][nid]:
            continue
        if nid not in head_nodes:
            violations.append(
                f"Removed unresolved node `{nid}` from fork/blockers.json"
            )
            continue
        head_node = head_nodes[nid]
        if (
            base_node.get("_section") == "repo_blockers"
            and head_node.get("_section") != "repo_blockers"
        ):
            violations.append(
                f"Demoted unresolved repo blocker `{nid}` out of repo_blockers"
            )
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
            added_deps = sorted(head_deps - base_deps)
            if added_deps:
                violations.append(
                    f"Added depends_on {added_deps} to existing unresolved "
                    f"repo blocker `{nid}`"
                )
            if head_node.get("priority") != base_node.get("priority"):
                violations.append(
                    f"Changed priority on unresolved repo blocker `{nid}` "
                    f"({base_node.get('priority')} -> "
                    f"{head_node.get('priority')})"
                )
            base_globs = set(base_node.get("allowed_branch_globs", []))
            head_globs = set(head_node.get("allowed_branch_globs", []))
            added_globs = sorted(head_globs - base_globs)
            if added_globs:
                violations.append(
                    f"Widened allowed_branch_globs ({added_globs}) on "
                    f"unresolved repo blocker `{nid}`"
                )
        elif base_node.get("_section") == "feature_dag":
            base_bglobs = set(base_node.get("branch_globs", []))
            head_bglobs = set(head_node.get("branch_globs", []))
            dropped_bglobs = sorted(base_bglobs - head_bglobs)
            if dropped_bglobs:
                violations.append(
                    f"Removed branch_globs ({dropped_bglobs}) from unresolved "
                    f"feature_dag node `{nid}`"
                )

    for entry in head_cfg.get("repo_blockers", []):
        nid = entry["id"]
        in_base = nid in base_state["all_nodes"]
        was_resolved = in_base and base_state["resolved"][nid]
        if in_base and not was_resolved:
            continue
        if was_resolved:
            base_clean = {
                k: v
                for k, v in base_state["all_nodes"][nid].items()
                if k != "_section"
            }
            if entry == base_clean:
                continue
            if not evaluate_resolution_check(
                repo, entry["resolution_check"], base_ref
            ):
                violations.append(
                    f"Resurrected resolved repo blocker `{nid}` into an "
                    "unresolved blocker"
                )
        prio = entry.get("priority", 999)
        if isinstance(prio, bool) or not isinstance(prio, int) or prio < 0:
            violations.append(
                f"Repo blocker `{nid}` has invalid priority {prio!r}"
            )
        bad_globs = [
            g
            for g in entry.get("allowed_branch_globs", [])
            if _is_wildcard_glob(g)
        ]
        if bad_globs:
            violations.append(
                f"Repo blocker `{nid}` has wildcard "
                f"allowed_branch_globs ({bad_globs})"
            )
        if (
            min_active_prio is not None
            and isinstance(prio, int)
            and not isinstance(prio, bool)
            and prio < min_active_prio
        ):
            violations.append(
                f"Repo blocker `{nid}` priority {prio} preempts existing "
                f"active priority {min_active_prio}"
            )

    if violations and not _has_manifest_allow_trailer(repo, base_ref, head_ref):
        lines = [
            "BLOCKED (anti-Goodhart manifest guard): fork/blockers.json "
            "weakened unresolved blocker/dependency rules, the records-only "
            "list or the reviewer identity list without "
            "`ALLOW-ORACLE-CHANGE: fork/blockers.json`:"
        ]
        lines.extend(f"  - {v}" for v in violations)
        return False, "\n".join(lines)

    return True, "fork/blockers.json manifest diff: OK"


def _mask_match(match: re.Match[str]) -> str:
    return re.sub(r"[^\n]", " ", match.group(0))


def _mask_fenced_code(text: str) -> str:
    """Replace fenced code blocks with spaces, preserving line/char offsets."""
    out: list[str] = []
    fence_char = ""
    fence_len = 0
    for line in text.splitlines(keepends=True):
        body = line.rstrip("\r\n")
        eol = line[len(body) :]
        if not fence_char:
            m = FENCE_OPEN_RE.match(body)
            if m and not (m.group(1)[0] == "`" and "`" in m.group(2)):
                fence_char = m.group(1)[0]
                fence_len = len(m.group(1))
                out.append(" " * len(body) + eol)
                continue
            out.append(line)
        else:
            out.append(" " * len(body) + eol)
            stripped = body.strip()
            if len(stripped) >= fence_len and set(stripped) == {fence_char}:
                fence_char = ""
                fence_len = 0
    return "".join(out)


def _has_external_merge_parent(
    repo: Path, base_ref: str, head_ref: str
) -> bool:
    """Return True if PR history merges commits not reachable from base.

    When `head_ref` is GitHub Actions' synthetic PR merge commit
    (`HEAD^1 == base_ref`, `HEAD^2 == PR_HEAD`), inspect `base_ref..HEAD^2`
    so the synthetic merge itself never satisfies this check.
    """
    inspect_head = head_ref
    base_sha = _git(repo, ["rev-parse", base_ref]).stdout.strip()
    head_parents_res = _git(
        repo, ["rev-list", "--parents", "-n", "1", head_ref]
    )
    if head_parents_res.returncode == 0 and base_sha:
        parts = head_parents_res.stdout.strip().split()
        if len(parts) == 3 and parts[1] == base_sha:
            inspect_head = parts[2]

    res = _git(
        repo,
        ["rev-list", "--merges", "--parents", f"{base_ref}..{inspect_head}"],
    )
    if res.returncode != 0:
        return False
    for line in res.stdout.splitlines():
        parts = line.split()
        if len(parts) >= 3:
            for parent in parts[2:]:
                ancestry = _git(
                    repo, ["merge-base", "--is-ancestor", parent, base_ref]
                )
                if ancestry.returncode != 0:
                    return True
    return False


def _git_path_exists_any(repo: Path, revs: tuple[str, ...], path: str) -> bool:
    clean = path.rstrip(".,;:)`\"'")
    if not clean:
        return False
    for rev in revs:
        if _git(repo, ["cat-file", "-e", f"{rev}:{clean}"]).returncode == 0:
            return True
    return False


def _strip_touches_lines(text: str) -> str:
    return "\n".join(
        line
        for line in text.splitlines()
        if not line.lstrip().startswith("Touches:")
    )


def check_design_gate(
    repo: Path,
    base_ref: str,
    head_ref: str,
    branch: str,
    discussion: list[dict[str, Any]],
    reviewer_logins: list[str] | tuple[str, ...] = (),
) -> tuple[bool, str]:
    """Check that a compiler/stdlib PR carries a Design Gate approval record.

    Requires:
      - Non-body review comment/review records latest
        `<!-- design-gate: verdict=APPROVE -->` on its own line (outside code).
      - Approved Design Gate entry evaluates all 8 Pass 0 checks (A1-A8) in a
        valid 4-column table as `PASS` with non-empty evidence and zero `FAIL`.
      - Design Gate / non-`Touches:` PR text grounds the work in at least one
        existing `docs/design/`, `proposals/`, `toolchain/`, or `core/` path.
      - No `REDESIGN_FROM_SCRATCH` or `SPLIT_INTO_PREREQUISITES` review veto
        occurred after the approved Design Gate (even if followed by `REVISE`).

    With `reviewer_logins` non-empty, an APPROVE record counts only when its
    `author` is one of those logins and is not the pull request's author (the
    `author` of the `pr_body` entry); a veto counts from any author. With it
    empty, records are accepted from any account: this function then checks
    that the words exist, not who wrote them.
    """
    reviewers = {login.strip().lower() for login in reviewer_logins}
    pr_author = ""
    for entry in discussion:
        if str(entry.get("source") or "") == "pr_body":
            pr_author = str(entry.get("author") or "").strip().lower()
            break
    ignored_approvals = 0

    changed, err = _diff_changed_files(repo, base_ref, head_ref)
    if changed is None:
        return False, f"design-gate failed to inspect git diff: {err}"
    code_files = [
        p for p in changed if p.startswith(DESIGN_GATE_REQUIRED_PREFIXES)
    ]
    if not code_files:
        return True, "design-gate exempt: no toolchain/ or core/ changes"

    if _matches_any(branch, DESIGN_GATE_EXEMPT_BRANCH_GLOBS):
        if _has_external_merge_parent(repo, base_ref, head_ref):
            return (
                True,
                f"design-gate exempt upstream-sync merge branch `{branch}`",
            )
        return (
            False,
            f"BLOCKED (unverified upstream-sync exemption): branch `{branch}` "
            "modifies toolchain/ or core/ without merging an external commit "
            "parent; run the Design Gate instead.",
        )

    timeline: list[tuple[int, str, str, str]] = []
    grounding_parts: list[str] = []
    seq = 0
    for entry in discussion:
        source = str(entry.get("source") or "comment")
        body = (
            str(entry.get("body") or "")
            .replace("\r\n", "\n")
            .replace("\r", "\n")
        )
        if source == "pr_body":
            grounding_parts.append(_strip_touches_lines(body))
            continue

        author = str(entry.get("author") or "").strip().lower()
        independent = (
            author in reviewers and bool(pr_author) and author != pr_author
        )
        fenced_masked = _mask_fenced_code(body)
        code_masked = INLINE_CODE_RE.sub(_mask_match, fenced_masked)
        tags: list[tuple[int, int, str, str]] = []
        for m in DESIGN_GATE_TAG_RE.finditer(code_masked):
            tags.append((m.start(), m.end(), "design-gate", m.group(1)))
        for m in REVIEW_TAG_RE.finditer(code_masked):
            tags.append((m.start(), m.end(), "review", m.group(1)))
        tags.sort(key=lambda item: item[0])
        for idx, (start, end, kind, verdict) in enumerate(tags):
            next_start = (
                tags[idx + 1][0] if idx + 1 < len(tags) else len(fenced_masked)
            )
            section_text = fenced_masked[end:next_start]
            if (
                reviewers
                and kind == "design-gate"
                and verdict == "APPROVE"
                and not independent
            ):
                # Not a counted approval; vetoes below count from anyone.
                ignored_approvals += 1
                continue
            timeline.append((seq, kind, verdict, section_text))
            seq += 1

    identity_note = (
        f" Note: {ignored_approvals} approval record(s) did not count, "
        "because `review_identity.reviewer_logins` is set: an approval must "
        "be posted by one of those logins and not by the pull request's "
        "author."
        + ("" if pr_author else " The pull request's author is unknown.")
        if ignored_approvals
        else ""
    )
    dg_events = [ev for ev in timeline if ev[1] == "design-gate"]
    if not dg_events:
        return (
            False,
            "BLOCKED (design gate required): PR modifies compiler/stdlib files "
            f"({len(code_files)} file(s) under toolchain/ or core/) without a "
            "review comment recording `<!-- design-gate: verdict=APPROVE -->` "
            "from an independent hostile review executing "
            "`.agents/skills/upstream_maintainer_review/SKILL.md` "
            "(mode=design-gate). Note: tags in `pr_body` do not count."
            + identity_note,
        )

    latest_dg_seq, _, latest_dg_verdict, approved_section = dg_events[-1]
    if latest_dg_verdict != "APPROVE":
        return (
            False,
            "BLOCKED (design gate rejected): latest Design Gate verdict is "
            f"`{latest_dg_verdict}`. Re-approach from the ground up or split "
            "prerequisites into `fork/blockers.json` before obtaining a new "
            "`<!-- design-gate: verdict=APPROVE -->`." + identity_note,
        )

    # Hard vetoes persist until a strictly newer Design Gate APPROVE lands.
    hard_vetoes = [
        ev[2]
        for ev in timeline
        if ev[1] == "review"
        and ev[0] > latest_dg_seq
        and ev[2] in ("REDESIGN_FROM_SCRATCH", "SPLIT_INTO_PREREQUISITES")
    ]
    if hard_vetoes:
        return (
            False,
            "BLOCKED (hostile code review veto): review verdict "
            f"`{hard_vetoes[-1]}` remains active after the last Design Gate. "
            "Discard this approach, redesign from the ground up, and obtain a "
            "fresh `<!-- design-gate: verdict=APPROVE -->`." + identity_note,
        )

    pass_checks: set[int] = set()
    fail_checks: set[int] = set()
    for match in PASS0_ROW_RE.finditer(approved_section):
        num = int(match.group(1))
        check_label = match.group(2).strip()
        status = match.group(3).upper()
        evidence = match.group(4).strip()
        if not any(ch.isalnum() for ch in check_label):
            continue
        if status == "FAIL":
            fail_checks.add(num)
            continue
        alnum_ev = sum(1 for ch in evidence if ch.isalnum())
        if alnum_ev < 3 or evidence.upper() in ("TBD", "TODO", "NONE"):
            continue
        pass_checks.add(num)

    failed_ids = [f"A{i}" for i in range(1, 9) if i in fail_checks]
    missing_ids = [
        f"A{i}"
        for i in range(1, 9)
        if i not in fail_checks and i not in pass_checks
    ]
    if failed_ids or missing_ids:
        problems = []
        if failed_ids:
            problems.append(f"FAIL on {failed_ids}")
        if missing_ids:
            problems.append(f"missing valid PASS rows for {missing_ids}")
        return (
            False,
            "BLOCKED (incomplete Pass 0 audit): approved Design Gate comment "
            "must evaluate A1-A8 in a 4-column table with PASS and evidence "
            f"({'; '.join(problems)}).",
        )

    grounding_parts.append(approved_section)
    refs = GROUNDING_REF_RE.findall("\n".join(grounding_parts))
    if not any(
        _git_path_exists_any(repo, (head_ref, base_ref), r) for r in refs
    ):
        return (
            False,
            "BLOCKED (ungrounded design): Design Gate / Design Brief must "
            "cite at least one existing `docs/design/`, `proposals/`, "
            "`toolchain/`, or `core/` path.",
        )

    return (
        True,
        f"design gate: OK ({len(code_files)} toolchain/core file(s), "
        "Pass 0 A1-A8 verified)",
    )


def check_wip_limit(
    branch: str,
    config: dict[str, Any],
    open_prs: list[dict[str, Any]],
    pr_number: int | None = None,
    repo: Path | None = None,
    base_ref: str | None = None,
    head_ref: str | None = None,
) -> tuple[bool, str]:
    """Check the cap on active non-draft feature PRs for one pull request.

    A records-only pull request (see `_records_only_change`) is itself exempt
    when `base_ref` and `head_ref` are given. Other open pull requests are
    classified by branch name only: their diffs are not available here.
    """
    if repo is not None and base_ref is not None and head_ref is not None:
        if _records_only_change(repo, config, base_ref, head_ref) is not None:
            return True, "WIP-limit exempt: records-only change"

    exempt_globs = list(
        config.get("wip_exempt_branch_globs", DEFAULT_WIP_EXEMPT_GLOBS)
    )
    if repo is not None and (
        config.get("repo_blockers") or config.get("feature_dag")
    ):
        state = compute_state(repo, config, base_ref=base_ref)
        for blocker in state["active_blockers"]:
            exempt_globs.extend(blocker.get("allowed_branch_globs", []))

    if _matches_any(branch, exempt_globs):
        return True, f"WIP-limit exempt branch `{branch}`"

    limit = int(config.get("max_active_feature_prs", 2))
    active = [
        pr
        for pr in open_prs
        if not pr.get("isDraft", False)
        and not _matches_any(str(pr.get("headRefName", "")), exempt_globs)
    ]
    active.sort(key=lambda pr: int(pr.get("number", 0)))

    if len(active) > limit:
        oldest_allowed = {int(pr.get("number", 0)) for pr in active[:limit]}
        if pr_number is not None and pr_number in oldest_allowed:
            return (
                True,
                f"WIP limit: allowing oldest in-flight PR #{pr_number} "
                f"({len(active)}/{limit} active) so WIP can merge down",
            )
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


def merge_discussion_files(input_paths: list[Path], output_path: Path) -> None:
    """Merge paginated GitHub JSON arrays and sort chronologically."""
    out: list[dict[str, Any]] = []
    dec = json.JSONDecoder()
    for path in input_paths:
        text = path.read_text(encoding="utf-8").strip()
        idx = 0
        while idx < len(text):
            while idx < len(text) and text[idx].isspace():
                idx += 1
            if idx >= len(text):
                break
            obj, idx = dec.raw_decode(text, idx)
            if isinstance(obj, list):
                out.extend(obj)
            elif isinstance(obj, dict):
                out.append(obj)
    out.sort(key=lambda e: (e.get("ts") or "", e.get("source") != "pr_body"))
    output_path.write_text(json.dumps(out), encoding="utf-8")


def _checkout_file(rel: str) -> Path | None:
    """Return `rel` in the checkout this script runs from, or None for a copy.

    A copy outside a checkout (CI's base-revision copy, a scratch copy) has no
    settings or workflow file beside it; the caller reports the skipped case.
    """
    here = Path(__file__).resolve()
    if len(here.parents) < 3 or here.parent != here.parents[2] / "fork" / "ci":
        print(f"self-test SKIPPED (script is not in a checkout): {rel}")
        return None
    path = here.parents[2] / rel
    assert path.is_file(), f"{rel} is missing from the checkout"
    return path


def _run_hook_process(
    mode: str,
    payload: dict[str, Any] | str,
    hook_repo: Path,
    env: dict[str, str] | None = None,
) -> subprocess.CompletedProcess[str]:
    """Run a hook entry point the way the agent tools do: as a process."""
    return subprocess.run(
        [
            sys.executable,
            "-I",
            "-B",
            str(Path(__file__).resolve()),
            "--repo",
            str(hook_repo),
            "--fallback-manifest",
            str(hook_repo / "no-such-fallback.json"),
            f"--hook={mode}",
        ],
        input=payload if isinstance(payload, str) else json.dumps(payload),
        capture_output=True,
        text=True,
        check=False,
        env=env,
    )


def _claude_payload(command: str, cwd: Path) -> dict[str, Any]:
    return {
        "hook_event_name": "PreToolUse",
        "tool_name": "Bash",
        "cwd": str(cwd),
        "tool_input": {"command": command},
    }


def _antigravity_payload(command: str, cwd: Path) -> dict[str, Any]:
    return {
        "hookEventName": "PreToolUse",
        "cwd": str(cwd),
        "toolCall": {"name": "run_command", "args": {"CommandLine": command}},
    }


def _self_test_protected_push(repo: Path, cfg: dict[str, Any]) -> None:
    """A push whose destination is trunk or main is refused in every state."""
    assert _current_branch(repo) == "trunk"
    no_blockers = {"schema_version": 1, "repo_blockers": [], "feature_dag": []}
    for config in (cfg, no_blockers):
        for command in (
            "git push origin dev/sync-1-fix:trunk",
            "git push origin HEAD:refs/heads/trunk",
            "git push origin trunk",
            "git push --force origin +dev/sync-1-fix:main",
            "git push origin :trunk",
            "git push --delete origin trunk",
            "git push",
            "git push origin HEAD",
            "git push -u origin @",
        ):
            ok, reason = evaluate_command(command, repo, repo, config)
            assert not ok and "R7" in reason, (command, ok, reason)
            assert "nothing is pushed to" in reason, (command, reason)
            assert _command_has_gated_action(command), command
        # Not a push to a protected branch: judged as before.
        for command in (
            "git push origin dev/sync-1-fix",
            "git push origin --tags",
            "git push --delete origin dev/sync-1-old",
            "git checkout -B trunk origin/trunk",
        ):
            ok, reason = evaluate_command(command, repo, repo, config)
            assert ok, (command, reason)
    # Branch creation and CI still see `trunk` as a non-feature ref.
    ok, reason = evaluate_branch(repo, cfg, "trunk")
    assert ok and reason == "non-feature ref", (ok, reason)

    # `HEAD` as a push destination means the current branch.
    assert _git(repo, ["checkout", "-b", "dev/downstream-b"]).returncode == 0
    for command in ("git push origin HEAD", "git push -u origin @", "git push"):
        ok, reason = evaluate_command(command, repo, repo, cfg)
        assert not ok and "sync-1" in reason, (command, ok, reason)
    assert _git(repo, ["checkout", "trunk"]).returncode == 0
    assert _git(repo, ["branch", "-D", "dev/downstream-b"]).returncode == 0


def _self_test_ungated_forms(repo: Path, cfg: dict[str, Any]) -> None:
    """Draft conversion, here-document bodies and other repositories pass."""
    blocked = "git checkout -b dev/downstream-b"
    ok, reason = evaluate_command(blocked, repo, repo, cfg)
    assert not ok and "sync-1" in reason, (ok, reason)

    ok, reason = evaluate_command("gh pr ready 91", repo, repo, cfg)
    assert not ok, reason
    ok, reason = evaluate_command("gh pr ready 91 --undo", repo, repo, cfg)
    assert ok, reason
    assert not _command_has_gated_action("gh pr ready 91 --undo")

    # A here-document body is text.
    for command in (
        f"cat > notes.md <<'EOF'\n{blocked}\nEOF",
        f"gh pr comment 90 --body-file - <<EOF\n{blocked}\nEOF\necho done",
        f"cat <<-EOF\n\t{blocked}\n\tEOF",
        f'python3 - <<"PY"\n{blocked}\nPY',
    ):
        ok, reason = evaluate_command(command, repo, repo, cfg)
        assert ok, (command, reason)
        assert not _command_has_gated_action(command), command
    # Not a skippable body: a command after the terminator, no terminator,
    # input fed to a shell, a here-string, and `<<` inside quotes.
    for command in (
        f"cat <<EOF\ntext\nEOF\n{blocked}",
        f"cat <<EOF\n{blocked}",
        f"bash <<'EOF'\n{blocked}\nEOF",
        f"cat <<EOF | sh\n{blocked}\nEOF",
        f'grep x <<< "EOF"\n{blocked}\nEOF',
        f'echo "<<EOF"\n{blocked}\nEOF',
    ):
        ok, reason = evaluate_command(command, repo, repo, cfg)
        assert not ok and "sync-1" in reason, (command, ok, reason)
        assert _command_has_gated_action(command), command

    # After an explicit `cd` out of the repository, git acts elsewhere.
    other = repo.parent / "elsewhere"
    other.mkdir()
    for command in (
        f"cd {other} && git push origin main",
        f"cd {other} && {blocked}",
    ):
        ok, reason = evaluate_command(command, repo, repo, cfg)
        assert ok, (command, reason)
    ok, reason = evaluate_command(
        f"cd {other} && cd {repo} && git push origin trunk", repo, repo, cfg
    )
    assert not ok and "R7" in reason, (ok, reason)


def _self_test_records_only(
    repo: Path, tmp: Path, cfg_open: dict[str, Any]
) -> None:
    """A records-only diff passes blockers-first and the WIP cap in CI."""
    records_cfg = {
        **cfg_open,
        "records_only_globs": ["fork/STATUS.md", "fork/BACKLOG.md"],
    }
    any_cfg = {**cfg_open, "records_only_globs": ["*"]}
    base = _git(repo, ["rev-parse", "trunk"]).stdout.strip()

    def _commit(label: str, writes: dict[str, str], move: bool = False) -> str:
        assert (
            _git(repo, ["checkout", "-B", f"rec-{label}", base]).returncode == 0
        )
        if move:
            (repo / "fork").mkdir(exist_ok=True)
            assert (
                _git(
                    repo, ["mv", "toolchain/bug.cpp", "fork/STATUS.md"]
                ).returncode
                == 0
            )
        for rel, text in writes.items():
            (repo / rel).parent.mkdir(parents=True, exist_ok=True)
            (repo / rel).write_text(text, encoding="utf-8")
        assert _git(repo, ["add", "-A"]).returncode == 0
        assert _git(repo, ["commit", "-m", f"rec {label}"]).returncode == 0
        return _git(repo, ["rev-parse", "HEAD"]).stdout.strip()

    status_only = _commit("status", {"fork/STATUS.md": "# Status\n"})
    with_code = _commit(
        "code", {"fork/STATUS.md": "# S\n", "toolchain/new.cpp": "// n\n"}
    )
    moved_out = _commit("moved", {}, move=True)

    ok, reason = evaluate_branch(
        repo, records_cfg, "dev/status", base_ref=base, head_ref=status_only
    )
    assert ok and reason.startswith("records-only change"), (ok, reason)
    # The hook path has no head ref: unchanged, and the message says so.
    ok, reason = evaluate_branch(repo, records_cfg, "dev/status", base_ref=base)
    assert not ok and "open-blk" in reason, (ok, reason)
    assert "records-only pull request" in reason, reason
    assert "passes in CI" in reason, reason
    # Any other path, a file moved out of toolchain/, and an empty diff are
    # not records-only.
    for head in (with_code, moved_out, base):
        ok, reason = evaluate_branch(
            repo, records_cfg, "dev/status", base_ref=base, head_ref=head
        )
        assert not ok and "open-blk" in reason, (head, ok, reason)

    # No glob can turn the manifest, the rule files or the scripts into
    # records, and nothing outside fork/ is ever a record.
    for rel in (
        "fork/blockers.json",
        "fork/rulebook.md",
        "fork/process.md",
        "fork/LESSONS.md",
        "fork/ci/x.py",
        "fork/conformance/x.carbon",
        "docs/notes.md",
    ):
        head = _commit("never", {rel: "x\n"})
        ok, reason = evaluate_branch(
            repo, any_cfg, "dev/status", base_ref=base, head_ref=head
        )
        assert not ok, (rel, reason)
    head = _commit("notes", {"fork/notes.md": "x\n"})
    ok, reason = evaluate_branch(
        repo, any_cfg, "dev/status", base_ref=base, head_ref=head
    )
    assert ok and reason.startswith("records-only change"), (ok, reason)

    # WIP cap: the records-only pull request itself is exempt.
    prs = [
        {"number": n, "isDraft": False, "headRefName": f"dev/feat-{n}"}
        for n in (101, 102, 103)
    ] + [{"number": 104, "isDraft": False, "headRefName": "dev/status"}]
    ok, reason = check_wip_limit(
        "dev/status",
        records_cfg,
        prs,
        pr_number=104,
        repo=repo,
        base_ref=base,
        head_ref=status_only,
    )
    assert ok and "records-only" in reason, (ok, reason)
    for head in (None, with_code):
        ok, reason = check_wip_limit(
            "dev/status",
            records_cfg,
            prs,
            pr_number=104,
            repo=repo,
            base_ref=base,
            head_ref=head,
        )
        assert not ok and "WIP limit 2" in reason, (head, ok, reason)

    # The command line passes both refs through, as the workflow does.
    manifest = tmp / "records_manifest.json"
    manifest.write_text(json.dumps(records_cfg), encoding="utf-8")
    prs_path = tmp / "records_prs.json"
    prs_path.write_text(json.dumps(prs), encoding="utf-8")
    cli = [
        sys.executable,
        "-I",
        "-B",
        str(Path(__file__).resolve()),
        "--repo",
        str(repo),
        "--manifest",
        str(manifest),
        "--base-ref",
        base,
    ]
    for head, mode, want_rc, want in (
        (status_only, ["--check-branch=dev/status"], 0, "records-only change"),
        (with_code, ["--check-branch=dev/status"], 1, "BLOCKED"),
        (
            status_only,
            ["--pr-number=104", "--check-wip-limit", "dev/status"],
            0,
            "records-only",
        ),
    ):
        tail = [str(prs_path)] if "--check-wip-limit" in mode else []
        res = subprocess.run(
            [*cli, "--head-ref", head, *mode, *tail],
            capture_output=True,
            text=True,
            check=False,
        )
        assert res.returncode == want_rc and want in res.stdout, (mode, res)
    assert _git(repo, ["checkout", "trunk"]).returncode == 0


def _self_test_reviewer_identity(
    repo: Path, tmp: Path, base: str, head: str, approve_body: str
) -> None:
    """Approval records are tied to `reviewer_logins` once it is set."""
    logins = ["reviewer1"]
    pr_body = {
        "source": "pr_body",
        "author": "Author1",
        "body": "Touches: toolchain/bug.cpp",
    }
    by_author = {"source": "comment", "author": "author1", "body": approve_body}
    by_reviewer = {
        "source": "comment",
        "author": "Reviewer1",
        "body": approve_body,
    }
    veto = {
        "source": "review",
        "author": "author1",
        "body": "<!-- review: verdict=SPLIT_INTO_PREREQUISITES -->",
    }
    reject = {
        "source": "comment",
        "author": "author1",
        "body": "<!-- design-gate: verdict=REDESIGN_FROM_SCRATCH -->",
    }

    def _gate(
        entries: list[dict[str, Any]], reviewers: list[str]
    ) -> tuple[bool, str]:
        return check_design_gate(
            repo, base, head, "dev/fix-bug", entries, reviewer_logins=reviewers
        )

    # Unset: any account's record is accepted, as before.
    ok, reason = _gate([pr_body, by_author], [])
    assert ok, reason
    # Set: the record must come from a listed login that is not the author.
    ok, reason = _gate([pr_body, by_author], logins)
    assert not ok and "design gate required" in reason, (ok, reason)
    assert "1 approval record(s) did not count" in reason, reason
    ok, reason = _gate([pr_body, by_reviewer], logins)
    assert ok, reason
    ok, reason = _gate(
        [{**pr_body, "author": "reviewer1"}, by_reviewer], logins
    )
    assert not ok and "did not count" in reason, (ok, reason)
    ok, reason = _gate(
        [{"source": "pr_body", "body": "x"}, by_reviewer], logins
    )
    assert not ok and "author is unknown" in reason, (ok, reason)
    # A veto counts from any author; only an independent approval clears it.
    ok, reason = _gate([pr_body, by_reviewer, veto], logins)
    assert not ok and "SPLIT_INTO_PREREQUISITES" in reason, (ok, reason)
    ok, reason = _gate([pr_body, by_reviewer, veto, by_author], logins)
    assert not ok and "SPLIT_INTO_PREREQUISITES" in reason, (ok, reason)
    assert "did not count" in reason, reason
    ok, reason = _gate([pr_body, by_reviewer, veto, by_reviewer], logins)
    assert ok, reason
    ok, reason = _gate([pr_body, by_reviewer, reject], logins)
    assert not ok and "design gate rejected" in reason, (ok, reason)
    ok, reason = _gate([pr_body, by_reviewer, reject, by_author], logins)
    assert not ok and "design gate rejected" in reason, (ok, reason)

    # The command line reads the logins from the manifest and marks every
    # run in which independence was not checked.
    plain = {"schema_version": 1, "repo_blockers": [], "feature_dag": []}
    unset_manifest = tmp / "identity_unset.json"
    unset_manifest.write_text(json.dumps(plain), encoding="utf-8")
    set_manifest = tmp / "identity_set.json"
    set_manifest.write_text(
        json.dumps({**plain, "review_identity": {"reviewer_logins": logins}}),
        encoding="utf-8",
    )
    discussion = tmp / "identity_discussion.json"
    discussion.write_text(json.dumps([pr_body, by_author]), encoding="utf-8")
    for manifest, diff_base, want_rc, unenforced in (
        (unset_manifest, base, 0, True),
        (unset_manifest, head, 0, True),
        (set_manifest, base, 1, False),
    ):
        res = subprocess.run(
            [
                sys.executable,
                "-I",
                "-B",
                str(Path(__file__).resolve()),
                "--repo",
                str(repo),
                "--manifest",
                str(manifest),
                "--check-design-gate",
                diff_base,
                head,
                "dev/fix-bug",
                str(discussion),
            ],
            capture_output=True,
            text=True,
            check=False,
        )
        assert res.returncode == want_rc, (manifest.name, res)
        marked = REVIEWER_INDEPENDENCE_UNENFORCED in res.stdout.splitlines()
        assert marked == unenforced, (manifest.name, diff_base, res.stdout)


def _self_test_manifest_identity_guard(
    repo: Path, cfg_open: dict[str, Any]
) -> None:
    """Shrinking reviewer_logins or widening records_only_globs is guarded."""

    def _commit(label: str, parent: str, cfg: dict[str, Any]) -> str:
        assert (
            _git(repo, ["checkout", "-B", f"id-{label}", parent]).returncode
            == 0
        )
        (repo / "fork" / "blockers.json").write_text(
            json.dumps(cfg), encoding="utf-8"
        )
        assert _git(repo, ["add", "fork/blockers.json"]).returncode == 0
        assert _git(repo, ["commit", "-m", f"manifest {label}"]).returncode == 0
        return _git(repo, ["rev-parse", "HEAD"]).stdout.strip()

    def _identity(logins: list[str]) -> dict[str, Any]:
        return {"reviewer_logins": logins}

    guarded = {
        **cfg_open,
        "records_only_globs": ["fork/STATUS.md"],
        "review_identity": _identity(["reviewer1", "reviewer2"]),
    }
    base = _commit("base", "trunk", guarded)
    without_identity = {
        k: v for k, v in guarded.items() if k != "review_identity"
    }
    for label, mutated, needle in (
        (
            "emptied",
            {**guarded, "review_identity": _identity([])},
            "Removed reviewer_logins",
        ),
        ("dropped", without_identity, "Removed reviewer_logins"),
        (
            "shrunk",
            {**guarded, "review_identity": _identity(["reviewer1"])},
            "Removed reviewer_logins (['reviewer2'])",
        ),
        (
            "widened-reviewers",
            {
                **guarded,
                "review_identity": _identity(
                    ["reviewer1", "reviewer2", "author1"]
                ),
            },
            "Added reviewer_logins (['author1'])",
        ),
        (
            "widened-records",
            {**guarded, "records_only_globs": ["fork/STATUS.md", "fork/*"]},
            "Widened records_only_globs (['fork/*'])",
        ),
    ):
        head = _commit(label, base, mutated)
        ok, reason = check_manifest_diff(repo, base, head)
        assert not ok and needle in reason, (label, ok, reason)
        # The same authorisation as every other weakening.
        trailer = "Authorize\n\nALLOW-ORACLE-CHANGE: fork/blockers.json"
        assert (
            _git(repo, ["commit", "--allow-empty", "-m", trailer]).returncode
            == 0
        )
        ok, reason = check_manifest_diff(repo, base, "HEAD")
        assert ok, (label, reason)

    # Not weakenings: a narrower records list, and naming the first reviewer.
    head = _commit("narrowed", base, {**guarded, "records_only_globs": []})
    ok, reason = check_manifest_diff(repo, base, head)
    assert ok, reason
    unset_base = _commit("unset", base, without_identity)
    head = _commit(
        "first-reviewer",
        unset_base,
        {**without_identity, "review_identity": _identity(["reviewer1"])},
    )
    ok, reason = check_manifest_diff(repo, unset_base, head)
    assert ok, reason
    assert _git(repo, ["checkout", "trunk"]).returncode == 0


def _self_test_hook_entry_points(tmp: Path) -> Path:
    """Both hook handlers decide 'gated or not' before reading anything.

    Returns a repository left with a valid manifest and one open blocker.
    """
    hook_repo = tmp / "hook" / "carbon-lang"
    (hook_repo / "fork").mkdir(parents=True)
    assert _git(hook_repo, ["init", "-b", "trunk"]).returncode == 0
    for key, val in (("user.email", "test@example.com"), ("user.name", "Test")):
        assert _git(hook_repo, ["config", key, val]).returncode == 0
    (hook_repo / "a.txt").write_text("a\n", encoding="utf-8")
    assert _git(hook_repo, ["add", "a.txt"]).returncode == 0
    assert _git(hook_repo, ["commit", "-m", "base"]).returncode == 0
    assert (
        _git(
            hook_repo, ["update-ref", "refs/remotes/origin/trunk", "HEAD"]
        ).returncode
        == 0
    )
    assert _git(hook_repo, ["checkout", "-b", "dev/feature"]).returncode == 0
    manifest = hook_repo / "fork" / "blockers.json"
    good = json.dumps(
        {
            "schema_version": 1,
            "records_only_globs": ["fork/STATUS.md"],
            "repo_blockers": [
                {
                    "id": "open-blk",
                    "priority": 0,
                    "summary": "Still open",
                    "allowed_branch_globs": ["dev/open-blk*"],
                    "resolution_check": {
                        "kind": "file_exists",
                        "path": "never_created.txt",
                    },
                }
            ],
            "feature_dag": [],
        },
        indent=1,
    )
    no_git = tmp / "path-without-git"
    no_git.mkdir()

    def _claude(
        command: str, without_git: bool = False
    ) -> subprocess.CompletedProcess[str]:
        return _run_hook_process(
            "claude",
            _claude_payload(command, hook_repo),
            hook_repo,
            env={"PATH": str(no_git)} if without_git else None,
        )

    def _antigravity(payload: dict[str, Any]) -> dict[str, Any]:
        res = _run_hook_process("antigravity", payload, hook_repo)
        assert res.returncode == 0, res
        return json.loads(res.stdout)

    ungated = (
        "ls",
        "git status",
        "git merge --abort",
        "git checkout -- fork/blockers.json",
    )
    gated = (
        "git push origin dev/feature",
        "git checkout -b dev/other",
        "gh pr create --head dev/feature",
        "gh pr ready 91",
        "gh workflow run fork_ci.yaml --ref dev/feature",
    )
    session_start = {"hookEventName": "SessionStart", "cwd": str(hook_repo)}

    # 1. An unusable manifest blocks gated actions only, and says how to
    #    repair it. Ungated commands need neither the manifest nor git.
    unusable = {
        "missing": None,
        "conflict markers": good.replace(
            '"repo_blockers"', '<<<<<<< HEAD\n"repo_blockers"', 1
        ),
        "invalid schema": '{"schema_version": 2}',
    }
    for label, text in unusable.items():
        if text is None:
            manifest.unlink(missing_ok=True)
        else:
            manifest.write_text(text, encoding="utf-8")
        for command in ungated:
            res = _claude(command, without_git=True)
            assert res.returncode == 0 and not res.stderr, (label, command, res)
        res = _claude(gated[0])
        assert res.returncode == 2, (label, res)
        assert "could not be loaded or evaluated" in res.stderr, (label, res)
        assert "Cause: " in res.stderr, (label, res)
        assert "git checkout -- fork/blockers.json" in res.stderr, (label, res)
    for command in gated[1:]:
        res = _claude(command)
        assert res.returncode == 2 and "Cause: " in res.stderr, (command, res)
    out = _antigravity(_antigravity_payload("git merge --abort", hook_repo))
    assert out == {"decision": "allow"}, out
    out = _antigravity(_antigravity_payload(gated[0], hook_repo))
    assert out.get("decision") == "deny", out
    assert "could not be loaded or evaluated" in out.get("reason", ""), out
    out = _antigravity(session_start)
    start_msg = out["injectSteps"][0]["systemMessage"]["systemMessage"]
    assert "WARNING: fork/blockers.json could not be" in start_msg, start_msg
    # Every repair command the message names is itself ungated.
    repairs = [
        line.strip()
        for line in _hook_manifest_error(ValueError("x")).splitlines()
        if line.startswith("  ")
    ]
    assert len(repairs) >= 4, repairs
    for command in repairs:
        assert not _command_has_gated_action(command), command

    # 2. A usable manifest: block, allow, and the trunk rule, end to end.
    manifest.write_text(good, encoding="utf-8")
    res = _claude("git push origin dev/feature")
    assert res.returncode == 2, res
    assert "BLOCKED (blockers-first policy)" in res.stderr, res
    assert "records-only pull request" in res.stderr, res
    res = _claude("git push origin dev/open-blk-fix")
    assert res.returncode == 0 and not res.stderr, res
    res = _claude("git push origin dev/open-blk-fix:trunk")
    assert res.returncode == 2 and "rulebook R7" in res.stderr, res
    res = _claude("git status", without_git=True)
    assert res.returncode == 0 and not res.stderr, res
    out = _antigravity(_antigravity_payload(gated[0], hook_repo))
    assert out.get("decision") == "deny", out
    assert "open-blk" in out.get("reason", ""), out
    out = _antigravity(_antigravity_payload("git status", hook_repo))
    assert out == {"decision": "allow"}, out
    out = _antigravity(session_start)
    start_msg = out["injectSteps"][0]["systemMessage"]["systemMessage"]
    assert "ACTIVE REPO BLOCKERS" in start_msg, start_msg
    assert "not enforcement" in start_msg, start_msg

    # 3. Input the hook cannot read identifies no gated action: no block.
    res = _run_hook_process("claude", "this is not JSON", hook_repo)
    assert res.returncode == 0, res
    assert "could not read its input" in res.stderr, res
    assert "Fork CI still judges" in res.stderr, res
    res = _run_hook_process(
        "claude", {"tool_name": "Edit", "tool_input": {}}, hook_repo
    )
    assert res.returncode == 0 and not res.stderr, res
    return hook_repo


def _self_test_claude_settings_wrapper(tmp: Path, hook_repo: Path) -> None:
    """The settings.json command passes 0 and 2 through, nothing else."""
    settings_path = _checkout_file(".claude/settings.json")
    if settings_path is None:
        return
    settings = json.loads(settings_path.read_text("utf-8"))
    commands = [
        hook["command"]
        for entry in settings["hooks"]["PreToolUse"]
        if entry.get("matcher") == "Bash"
        for hook in entry["hooks"]
        if "check_blockers_first.py" in hook.get("command", "")
    ]
    assert len(commands) == 1, commands

    def _run(project: Path, payload: str) -> subprocess.CompletedProcess[str]:
        return subprocess.run(
            ["sh", "-c", commands[0]],
            input=payload,
            capture_output=True,
            text=True,
            check=False,
            env={**os.environ, "CLAUDE_PROJECT_DIR": str(project)},
        )

    could_not_run = "blockers-first hook could not run"
    for idx, (label, body, want_rc) in enumerate(
        (
            ("exit 0", "import sys\nsys.exit(0)\n", 0),
            (
                "exit 2",
                "import sys\nprint('BLOCKED x', file=sys.stderr)\n"
                "sys.exit(2)\n",
                2,
            ),
            ("unparsable script", "<<<<<<< HEAD\n", 0),
            ("unexpected exit code", "import sys\nsys.exit(3)\n", 0),
            ("missing script", None, 0),
        )
    ):
        project = tmp / f"wrapper project {idx}"
        (project / "fork" / "ci").mkdir(parents=True)
        if body is not None:
            (project / "fork" / "ci" / "check_blockers_first.py").write_text(
                body, encoding="utf-8"
            )
        res = _run(project, "{}")
        assert res.returncode == want_rc, (label, res)
        err_lines = res.stderr.strip().splitlines()
        honest = [line for line in err_lines if could_not_run in line]
        # One honest line, last, whenever the hook did not give a verdict.
        assert len(honest) == (1 if idx >= 2 else 0), (label, res)
        if honest:
            assert honest[0] == err_lines[-1], (label, res)
            assert "Fork CI still judges the pull request" in honest[0], res
        if want_rc == 2:
            assert err_lines == ["BLOCKED x"], (label, res)

    # End to end: the configured command runs this script and still blocks.
    target = hook_repo / "fork" / "ci" / "check_blockers_first.py"
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_text(
        Path(__file__).resolve().read_text("utf-8"), encoding="utf-8"
    )
    res = _run(
        hook_repo,
        json.dumps(_claude_payload("git push origin dev/feature", hook_repo)),
    )
    assert res.returncode == 2 and "open-blk" in res.stderr, res
    res = _run(hook_repo, json.dumps(_claude_payload("git status", hook_repo)))
    assert res.returncode == 0 and not res.stderr, res


def _self_test_discussion_authors(tmp: Path) -> None:
    """The discussion JSON carries each entry's author into the checks."""
    p1 = tmp / "authors_1.json"
    p1.write_text(
        '[{"source":"pr_body","ts":"","author":"Author1","body":"b"}]',
        encoding="utf-8",
    )
    p2 = tmp / "authors_2.json"
    p2.write_text(
        '[{"source":"comment","ts":"2026-02","author":"reviewer1","body":"c"}]',
        encoding="utf-8",
    )
    merged_path = tmp / "authors_out.json"
    merge_discussion_files([p1, p2], merged_path)
    merged = json.loads(merged_path.read_text("utf-8"))
    assert [m.get("author") for m in merged] == ["Author1", "reviewer1"], merged

    workflow = _checkout_file(".github/workflows/fork_ci.yaml")
    if workflow is None:
        return
    programs: dict[str, str] = {}
    for program in re.findall(r"--jq '([^']*)'", workflow.read_text("utf-8")):
        source = re.search(r'source: "(\w+)"', program)
        if source is not None:
            programs[source.group(1)] = program
    assert set(programs) == {"pr_body", "comment", "review"}, programs
    for source, program in programs.items():
        assert 'author: (.user.login // "")' in program, (source, program)

    jq = shutil.which("jq")
    if jq is None:
        print("self-test NOTE: jq is not installed; filters checked as text")
        return
    api = {
        "pr_body": {"user": {"login": "Author1"}, "body": "b"},
        "comment": [
            {
                "user": {"login": "reviewer1"},
                "created_at": "2026-02-01T00:00:00Z",
                "body": "c",
            }
        ],
        "review": [
            {
                "user": {"login": "reviewer2"},
                "state": "COMMENTED",
                "submitted_at": "2026-01-01T00:00:00Z",
                "body": "r",
            }
        ],
    }
    outputs = []
    for source, program in programs.items():
        res = subprocess.run(
            [jq, "-c", program],
            input=json.dumps(api[source]),
            capture_output=True,
            text=True,
            check=False,
        )
        assert res.returncode == 0, (source, res)
        out_path = tmp / f"authors_jq_{source}.json"
        out_path.write_text(res.stdout, encoding="utf-8")
        outputs.append(out_path)
    merge_discussion_files(outputs, merged_path)
    merged = json.loads(merged_path.read_text("utf-8"))
    assert [(m["source"], m["author"]) for m in merged] == [
        ("pr_body", "Author1"),
        ("review", "reviewer2"),
        ("comment", "reviewer1"),
    ], merged


def _self_test_gate_result_name() -> None:
    """Only a pull_request run may report a check named `Gate Result`."""
    workflow = _checkout_file(".github/workflows/fork_ci.yaml")
    if workflow is None:
        return
    # Job-level `name:` values, with YAML line folding undone.
    names = [
        " ".join(raw.replace(">-", " ").split()).strip("'\"")
        for raw in re.findall(
            r"^    name:((?:.*)(?:\n {6,}\S.*)*)",
            workflow.read_text("utf-8"),
            re.MULTILINE,
        )
    ]
    gate_names = [name for name in names if "Gate Result" in name]
    assert len(gate_names) == 1, names
    expr = re.fullmatch(
        r"\$\{\{ github\.event_name == 'pull_request' && 'Gate Result' "
        r"\|\| '([^']+)' \}\}",
        gate_names[0],
    )
    assert expr is not None, gate_names
    assert expr.group(1).strip() != "Gate Result", gate_names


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

        # Test all 7 manifest-weakening bypasses without a valid git trailer.
        def _test_manifest_bypass(
            mutated: dict[str, Any], label: str, fake_prose: bool = False
        ) -> None:
            assert (
                _git(repo, ["checkout", "-B", f"t-{label}", m_base]).returncode
                == 0
            )
            (repo / "fork" / "blockers.json").write_text(
                json.dumps(mutated), encoding="utf-8"
            )
            assert _git(repo, ["add", "fork/blockers.json"]).returncode == 0
            msg = (
                f"bypass {label}\n\n"
                "  ALLOW-ORACLE-CHANGE: fork/blockers.json\n\nMore prose."
                if fake_prose
                else f"bypass {label}"
            )
            assert _git(repo, ["commit", "-m", msg]).returncode == 0
            ok_b, reason_b = check_manifest_diff(repo, m_base, "HEAD")
            assert not ok_b, (label, ok_b, reason_b)

        m_raise_wip = json.loads(json.dumps(cfg_open))
        m_raise_wip["max_active_feature_prs"] = 10
        _test_manifest_bypass(m_raise_wip, "raise-wip")

        m_widen_wip = json.loads(json.dumps(cfg_open))
        m_widen_wip["wip_exempt_branch_globs"] = ["*"]
        _test_manifest_bypass(m_widen_wip, "widen-wip")

        m_demote = json.loads(json.dumps(cfg_open))
        demoted = m_demote["repo_blockers"].pop(0)
        demoted["branch_globs"] = ["dev/open-blk*"]
        m_demote["feature_dag"].append(demoted)
        _test_manifest_bypass(m_demote, "demote-blocker")

        m_prio = json.loads(json.dumps(cfg_open))
        m_prio["repo_blockers"][0]["priority"] = 99
        _test_manifest_bypass(m_prio, "worsen-prio")

        m_preempt = json.loads(json.dumps(cfg_open))
        m_preempt["repo_blockers"].append(
            {
                "id": "dummy",
                "priority": -1,
                "summary": "fake",
                "allowed_branch_globs": ["*"],
                "resolution_check": {"kind": "file_exists", "path": "nope"},
            }
        )
        _test_manifest_bypass(m_preempt, "preempt-neg")

        m_add_dep = json.loads(json.dumps(cfg_open))
        m_add_dep["repo_blockers"][0]["depends_on"] = ["feat-x"]
        m_add_dep["feature_dag"][0]["depends_on"] = []
        _test_manifest_bypass(m_add_dep, "add-blocker-dep")

        m_shrink_glob = json.loads(json.dumps(cfg_open))
        m_shrink_glob["feature_dag"][0]["branch_globs"] = []
        _test_manifest_bypass(m_shrink_glob, "shrink-bglobs", fake_prose=True)

        # Metacharacter wildcard globs & bool priority on new blockers.
        for bad_glob, lbl in [("dev/[a-z]*", "glob-class"), ("?*", "glob-q")]:
            m_meta = json.loads(json.dumps(cfg_open))
            m_meta["repo_blockers"].append(
                {
                    "id": f"meta-{lbl}",
                    "priority": 2,
                    "summary": "meta glob",
                    "allowed_branch_globs": [bad_glob],
                    "resolution_check": {"kind": "file_exists", "path": "nope"},
                }
            )
            _test_manifest_bypass(m_meta, lbl)

        m_bool = json.loads(json.dumps(cfg_open))
        m_bool["repo_blockers"].append(
            {
                "id": "bool-prio",
                "priority": False,
                "summary": "bool prio",
                "allowed_branch_globs": ["dev/bool-prio-*"],
                "resolution_check": {"kind": "file_exists", "path": "nope"},
            }
        )
        _test_manifest_bypass(m_bool, "bool-prio")

        # Resolved-blocker resurrection bypass without trailer MUST FAIL.
        assert _git(repo, ["checkout", "trunk"]).returncode == 0
        cfg_with_res = json.loads(json.dumps(cfg_open))
        cfg_with_res["repo_blockers"].append(
            {
                "id": "already-done",
                "priority": 1,
                "summary": "Done",
                "allowed_branch_globs": ["dev/done-blk-*"],
                "resolution_check": {
                    "kind": "file_exists",
                    "path": "upstream.txt",
                },
            }
        )
        (repo / "fork" / "blockers.json").write_text(
            json.dumps(cfg_with_res), encoding="utf-8"
        )
        assert _git(repo, ["add", "fork/blockers.json"]).returncode == 0
        assert _git(repo, ["commit", "-m", "add resolved blk"]).returncode == 0
        res_base = _git(repo, ["rev-parse", "HEAD"]).stdout.strip()
        m_resurrect = json.loads(json.dumps(cfg_with_res))
        m_resurrect["repo_blockers"][1] = {
            "id": "already-done",
            "priority": 0,
            "summary": "Resurrected",
            "allowed_branch_globs": ["*"],
            "resolution_check": {"kind": "file_exists", "path": "never.txt"},
        }
        (repo / "fork" / "blockers.json").write_text(
            json.dumps(m_resurrect), encoding="utf-8"
        )
        assert _git(repo, ["add", "fork/blockers.json"]).returncode == 0
        assert _git(repo, ["commit", "-m", "resurrect"]).returncode == 0
        ok_r, reason_r = check_manifest_diff(repo, res_base, "HEAD")
        assert not ok_r and "Resurrected" in reason_r, (ok_r, reason_r)
        assert _git(repo, ["reset", "--hard", m_base]).returncode == 0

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

        # Test file_not_contains, file_not_matches, and all_of checks.
        (repo / "toolchain").mkdir(exist_ok=True)
        (repo / "toolchain" / "bug.cpp").write_text(
            "llvm::reverse(\n   GetPackExpansionBodyBlocks(x));\n",
            encoding="utf-8",
        )
        assert _git(repo, ["add", "toolchain/bug.cpp"]).returncode == 0
        assert _git(repo, ["commit", "-m", "add buggy cpp"]).returncode == 0
        bug_sha = _git(repo, ["rev-parse", "HEAD"]).stdout.strip()

        regex_chk = {
            "kind": "all_of",
            "checks": [
                {
                    "kind": "file_not_matches",
                    "path": "toolchain/bug.cpp",
                    "pattern": (
                        r"llvm::reverse\s*\(\s*"
                        r"GetPackExpansionBodyBlocks\s*\("
                    ),
                },
                {
                    "kind": "file_not_contains",
                    "path": "toolchain/bug.cpp",
                    "substring": (
                        "llvm::reverse(\n   GetPackExpansionBodyBlocks"
                    ),
                },
            ],
        }
        assert not evaluate_resolution_check(repo, regex_chk, bug_sha)
        (repo / "toolchain" / "bug.cpp").write_text(
            "auto b = GetPackExpansionBodyBlocks(x);\n"
            "for (auto id : llvm::reverse(b)) {}\n",
            encoding="utf-8",
        )
        assert _git(repo, ["add", "toolchain/bug.cpp"]).returncode == 0
        assert _git(repo, ["commit", "-m", "fix buggy cpp"]).returncode == 0
        fix_sha = _git(repo, ["rev-parse", "HEAD"]).stdout.strip()
        assert evaluate_resolution_check(repo, regex_chk, fix_sha)

        # Test Design Gate enforcement & all adversarial bypasses.
        ok, reason = check_design_gate(
            repo, bug_sha, fix_sha, "dev/fix-bug", []
        )
        assert not ok and "design gate required" in reason, (ok, reason)

        # Skeleton-key branch cannot bypass Design Gate on toolchain/ changes.
        ok, reason = check_design_gate(
            repo, bug_sha, fix_sha, "dev/blocker-first-hook-sneaky", []
        )
        assert not ok and "design gate required" in reason, (ok, reason)
        ok, reason = evaluate_branch(
            repo,
            cfg_open,
            "dev/blocker-first-hook-sneaky",
            base_ref=bug_sha,
            head_ref=fix_sha,
        )
        assert not ok and "toolchain/ or core/" in reason, (ok, reason)

        # Fake dev/upstream-sync without external merge commit must FAIL.
        ok, reason = check_design_gate(
            repo, bug_sha, fix_sha, "dev/upstream-sync-fake", []
        )
        assert not ok and "unverified upstream-sync" in reason, (ok, reason)

        # Simulate GitHub Actions synthetic PR merge commit (HEAD^1 == BASE).
        assert (
            _git(repo, ["checkout", "-B", "fake-sync-pr", bug_sha]).returncode
            == 0
        )
        (repo / "toolchain" / "fake.cpp").write_text("// f\n", encoding="utf-8")
        assert _git(repo, ["add", "toolchain/fake.cpp"]).returncode == 0
        assert _git(repo, ["commit", "-m", "fake sync commit"]).returncode == 0
        fake_pr_head = _git(repo, ["rev-parse", "HEAD"]).stdout.strip()
        assert (
            _git(repo, ["checkout", "-B", "gh-synth-fake", bug_sha]).returncode
            == 0
        )
        assert (
            _git(
                repo,
                [
                    "merge",
                    "--no-ff",
                    fake_pr_head,
                    "-m",
                    "synthetic github pr merge",
                ],
            ).returncode
            == 0
        )
        ok, reason = check_design_gate(
            repo, "HEAD^1", "HEAD", "dev/upstream-sync-fake", []
        )
        assert not ok and "unverified upstream-sync" in reason, (ok, reason)

        # Real upstream-sync PR (PR_HEAD merges external commit) under GitHub
        # synthetic PR merge commit MUST PASS.
        assert _git(repo, ["checkout", "-B", "ext-up", bug_sha]).returncode == 0
        (repo / "toolchain" / "ext.cpp").write_text("// up\n", encoding="utf-8")
        assert _git(repo, ["add", "toolchain/ext.cpp"]).returncode == 0
        assert _git(repo, ["commit", "-m", "upstream commit"]).returncode == 0
        ext_sha = _git(repo, ["rev-parse", "HEAD"]).stdout.strip()
        assert (
            _git(repo, ["checkout", "-B", "real-sync-pr", fix_sha]).returncode
            == 0
        )
        assert (
            _git(
                repo, ["merge", "--no-ff", ext_sha, "-m", "merge upstream"]
            ).returncode
            == 0
        )
        real_pr_head = _git(repo, ["rev-parse", "HEAD"]).stdout.strip()
        assert (
            _git(repo, ["checkout", "-B", "gh-synth-real", bug_sha]).returncode
            == 0
        )
        assert (
            _git(
                repo,
                [
                    "merge",
                    "--no-ff",
                    real_pr_head,
                    "-m",
                    "synthetic github pr merge",
                ],
            ).returncode
            == 0
        )
        ok, reason = check_design_gate(
            repo, "HEAD^1", "HEAD", "dev/upstream-sync-real", []
        )
        assert ok and "exempt" in reason, (ok, reason)
        assert _git(repo, ["checkout", "trunk"]).returncode == 0

        good_table = "\n".join(
            f"| A{i} | Check {i} | PASS | verified evidence |"
            for i in range(1, 9)
        )
        good_approve = (
            "<!-- design-gate: verdict=APPROVE -->\n"
            "Grounded in toolchain/bug.cpp.\n"
            f"{good_table}\n"
        )

        # Realistic SKILL.md comment with inline backticked paths & evidence
        # (and only `Touches:` in pr_body) MUST PASS.
        bt_rows = [
            (
                f"| A{i} | Check `{i}` | PASS "
                "| Verified in `toolchain/bug.cpp`. |"
            )
            if i != 5
            else (
                "| A5 | Hardcoding vs. `Core` | PASS "
                "| In `toolchain/bug.cpp`. |"
            )
            for i in range(1, 9)
        ]
        bt_approve = (
            "<!-- design-gate: verdict=APPROVE -->\n\n"
            "| ID | Check | Status | Evidence |\n"
            "| --- | --- | --- | --- |\n" + "\n".join(bt_rows) + "\n"
        )
        ok, reason = check_design_gate(
            repo,
            bug_sha,
            fix_sha,
            "dev/fix-bug",
            [
                {"source": "pr_body", "body": "Touches: toolchain/bug.cpp"},
                {"source": "comment", "body": bt_approve},
            ],
        )
        assert ok, reason

        # Empty fenced block before valid APPROVE + trailing fenced block
        # MUST PASS.
        empty_fence_approve = (
            "```\n```\n"
            + bt_approve
            + "\n```markdown\n<!-- review: verdict=REDESIGN_FROM_SCRATCH -->\n"
            "```\n"
        )
        ok, reason = check_design_gate(
            repo,
            bug_sha,
            fix_sha,
            "dev/fix-bug",
            [{"source": "comment", "body": empty_fence_approve}],
        )
        assert ok, reason

        # GitHub Web UI CRLF (\r\n) payloads: valid APPROVE must PASS and
        # follow-up CRLF REDESIGN_FROM_SCRATCH veto must FAIL.
        crlf_approve = bt_approve.replace("\n", "\r\n")
        ok, reason = check_design_gate(
            repo,
            bug_sha,
            fix_sha,
            "dev/fix-bug",
            [{"source": "comment", "body": crlf_approve}],
        )
        assert ok, reason
        ok, reason = check_design_gate(
            repo,
            bug_sha,
            fix_sha,
            "dev/fix-bug",
            [
                {"source": "comment", "body": crlf_approve},
                {
                    "source": "review",
                    "body": (
                        "<!-- review: verdict=REDESIGN_FROM_SCRATCH -->\r\n"
                    ),
                },
            ],
        )
        assert not ok and "REDESIGN_FROM_SCRATCH" in reason, (ok, reason)

        # Self-approval in pr_body MUST FAIL.
        ok, reason = check_design_gate(
            repo,
            bug_sha,
            fix_sha,
            "dev/fix-bug",
            [{"source": "pr_body", "body": good_approve}],
        )
        assert not ok and "design gate required" in reason, (ok, reason)

        # Valid review comment passes.
        ok, reason = check_design_gate(
            repo,
            bug_sha,
            fix_sha,
            "dev/fix-bug",
            [{"source": "comment", "body": good_approve}],
        )
        assert ok, reason

        # Quoted tags inside inline/fenced code must be ignored.
        quoted_approve = (
            "Discussing `<!-- design-gate: verdict=APPROVE -->` in prose.\n"
            "```markdown\n<!-- design-gate: verdict=APPROVE -->\n```\n"
            f"toolchain/bug.cpp\n{good_table}\n"
        )
        ok, reason = check_design_gate(
            repo,
            bug_sha,
            fix_sha,
            "dev/fix-bug",
            [{"source": "comment", "body": quoted_approve}],
        )
        assert not ok and "design gate required" in reason, (ok, reason)

        # Quoted REDESIGN in prose must NOT falsely veto an approved PR.
        quoted_veto = (
            "Note: `<!-- review: verdict=REDESIGN_FROM_SCRATCH -->` is handled."
        )
        ok, reason = check_design_gate(
            repo,
            bug_sha,
            fix_sha,
            "dev/fix-bug",
            [
                {"source": "comment", "body": good_approve},
                {"source": "comment", "body": quoted_veto},
            ],
        )
        assert ok, reason

        # Malformed Pass 0 tables MUST FAIL.
        bad_table = (
            "<!-- design-gate: verdict=APPROVE -->\n"
            "toolchain/bug.cpp\n"
            "| A1 || PASS |\n"
            "| A2 | Check 2 | TBD | PASS |\n"
            + "\n".join(
                f"| A{i} | Check {i} | PASS | ok |" for i in range(3, 9)
            )
        )
        ok, reason = check_design_gate(
            repo,
            bug_sha,
            fix_sha,
            "dev/fix-bug",
            [{"source": "comment", "body": bad_table}],
        )
        assert not ok and "incomplete Pass 0" in reason, (ok, reason)

        # Non-existent path in Touches-only pr_body fails grounding.
        ungrounded = (
            "<!-- design-gate: verdict=APPROVE -->\n"
            "No real path cited, only toolchain/does_not_exist.cpp.\n"
            f"{good_table}\n"
        )
        ok, reason = check_design_gate(
            repo,
            bug_sha,
            fix_sha,
            "dev/fix-bug",
            [
                {"source": "pr_body", "body": "Touches: toolchain/bug.cpp"},
                {"source": "comment", "body": ungrounded},
            ],
        )
        assert not ok and "ungrounded" in reason, (ok, reason)

        # REVISE after REDESIGN_FROM_SCRATCH must NOT clear the hard veto.
        ok, reason = check_design_gate(
            repo,
            bug_sha,
            fix_sha,
            "dev/fix-bug",
            [
                {"source": "comment", "body": good_approve},
                {
                    "source": "comment",
                    "body": "<!-- review: verdict=REDESIGN_FROM_SCRATCH -->",
                },
                {
                    "source": "comment",
                    "body": "<!-- review: verdict=REVISE -->",
                },
            ],
        )
        assert not ok and "REDESIGN_FROM_SCRATCH" in reason, (ok, reason)

        # Fresh Design Gate APPROVE after REDESIGN clears veto.
        ok, reason = check_design_gate(
            repo,
            bug_sha,
            fix_sha,
            "dev/fix-bug",
            [
                {"source": "comment", "body": good_approve},
                {
                    "source": "comment",
                    "body": "<!-- review: verdict=REDESIGN_FROM_SCRATCH -->",
                },
                {"source": "comment", "body": good_approve},
            ],
        )
        assert ok, reason

        # Test WIP limit deadlock avoidance & active blocker exemption.
        wip_cfg: dict[str, Any] = {
            "schema_version": 1,
            "max_active_feature_prs": 2,
            "wip_exempt_branch_globs": [
                "dev/blocker-first-hook*",
                "dev/upstream-sync-*",
            ],
            "repo_blockers": [
                {
                    "id": "p0-custom",
                    "priority": 0,
                    "summary": "Custom P0",
                    "allowed_branch_globs": ["dev/custom-p0-*"],
                    "resolution_check": {
                        "kind": "file_exists",
                        "path": "never_p0.txt",
                    },
                }
            ],
            "feature_dag": [],
        }
        prs = [
            {"number": 101, "isDraft": False, "headRefName": "dev/feat-1"},
            {"number": 102, "isDraft": False, "headRefName": "dev/feat-2"},
            {"number": 103, "isDraft": False, "headRefName": "dev/feat-3"},
            {"number": 104, "isDraft": True, "headRefName": "dev/feat-4"},
            {"number": 105, "isDraft": False, "headRefName": "dev/custom-p0-1"},
        ]
        ok, reason = check_wip_limit(
            "dev/feat-1",
            wip_cfg,
            prs,
            pr_number=101,
            repo=repo,
            base_ref="HEAD",
        )
        assert ok, reason
        ok, reason = check_wip_limit(
            "dev/feat-2",
            wip_cfg,
            prs,
            pr_number=102,
            repo=repo,
            base_ref="HEAD",
        )
        assert ok, reason
        ok, reason = check_wip_limit(
            "dev/feat-3",
            wip_cfg,
            prs,
            pr_number=103,
            repo=repo,
            base_ref="HEAD",
        )
        assert not ok and "WIP limit 2" in reason, (ok, reason)
        ok, reason = check_wip_limit(
            "dev/custom-p0-1",
            wip_cfg,
            prs,
            pr_number=105,
            repo=repo,
            base_ref="HEAD",
        )
        assert ok and "exempt" in reason, (ok, reason)

        # Test shell hook bypass regressions.
        assert (
            _git(
                repo, ["update-ref", "refs/remotes/origin/trunk", base_sha]
            ).returncode
            == 0
        )
        for bad_cmd, cmd_cwd in [
            ("echo ok | git checkout -b dev/downstream-b", repo),
            ("git push origin dev/sync-1 dev/downstream-b", repo),
            ("git push origin +dev/downstream-b", repo),
            ("git worktree add -b dev/downstream-b /tmp/wt", repo),
            ("git branch -m dev/downstream-b", repo),
            (
                "gh -R jmann345/carbon-lang pr create --head dev/downstream-b",
                Path("/tmp"),
            ),
            (
                "cd carbon-lang && git checkout -b dev/downstream-b",
                repo.parent,
            ),
            ("env git switch --create=dev/downstream-b", repo),
        ]:
            ok_c, reason_c = evaluate_command(bad_cmd, cmd_cwd, repo, cfg)
            assert not ok_c, (bad_cmd, ok_c, reason_c)
            # The hooks' first question must agree with the evaluator.
            assert _command_has_gated_action(bad_cmd), bad_cmd

        # Test merge_discussion_files helper with paginated JSON streams.
        p1 = Path(tmp) / "p1.json"
        p2 = Path(tmp) / "p2.json"
        p_out = Path(tmp) / "out.json"
        p1.write_text(
            '[{"source":"pr_body","ts":"","body":"b"}]', encoding="utf-8"
        )
        p2.write_text(
            '[{"source":"comment","ts":"2026-02","body":"c2"}]'
            '[{"source":"review","ts":"2026-01","body":"r1"}]',
            encoding="utf-8",
        )
        merge_discussion_files([p1, p2], p_out)
        merged = json.loads(p_out.read_text("utf-8"))
        assert [m["body"] for m in merged] == ["b", "r1", "c2"], merged

        _self_test_protected_push(repo, cfg)
        _self_test_ungated_forms(repo, cfg)
        _self_test_records_only(repo, Path(tmp), cfg_open)
        _self_test_reviewer_identity(
            repo, Path(tmp), bug_sha, fix_sha, good_approve
        )
        _self_test_manifest_identity_guard(repo, cfg_open)
        hook_repo = _self_test_hook_entry_points(Path(tmp))
        _self_test_claude_settings_wrapper(Path(tmp), hook_repo)
        _self_test_discussion_authors(Path(tmp))
        _self_test_gate_result_name()

    print("check_blockers_first self-test: OK (all assertions passed)")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--repo", type=Path, default=detect_default_repo())
    parser.add_argument("--manifest", type=Path, default=None)
    parser.add_argument(
        "--fallback-manifest",
        type=Path,
        default=default_fallback_manifest(),
    )
    parser.add_argument("--base-ref", default=None)
    parser.add_argument("--head-ref", default=None)
    parser.add_argument("--pr-number", type=int, default=None)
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
    parser.add_argument(
        "--merge-discussion-json",
        nargs="+",
        metavar="PATH",
        help="Output JSON path followed by one or more input JSON stream paths",
    )
    parser.add_argument("--self-test", action="store_true")
    args = parser.parse_args()

    if args.self_test:
        return run_self_test()

    if args.merge_discussion_json is not None:
        if len(args.merge_discussion_json) < 2:
            parser.error("--merge-discussion-json requires OUT IN1 [IN2 ...]")
        out_path = Path(args.merge_discussion_json[0])
        in_paths = [Path(p) for p in args.merge_discussion_json[1:]]
        merge_discussion_files(in_paths, out_path)
        return 0

    if args.hook == "antigravity":
        return handle_antigravity_hook(args.repo, args.fallback_manifest)

    if args.hook == "claude":
        return handle_claude_hook(args.repo, args.fallback_manifest)

    if args.check_manifest_diff is not None:
        base_ref, head_ref = args.check_manifest_diff
        ok, reason = check_manifest_diff(args.repo, base_ref, head_ref)
        print(reason)
        return 0 if ok else 1

    config = load_config(
        args.repo,
        manifest=args.manifest,
        fallback_manifest=args.fallback_manifest,
    )
    if args.check_design_gate is not None:
        base_ref, head_ref, branch, discussion_path = args.check_design_gate
        discussion = json.loads(Path(discussion_path).read_text("utf-8"))
        reviewer_logins = _reviewer_logins(config)
        ok, reason = check_design_gate(
            args.repo,
            base_ref,
            head_ref,
            branch,
            discussion,
            reviewer_logins=reviewer_logins,
        )
        print(reason)
        if not reviewer_logins:
            # Printed on every run, pass or fail, exempt or not.
            print(REVIEWER_INDEPENDENCE_UNENFORCED)
        return 0 if ok else 1

    if args.check_wip_limit is not None:
        branch, open_prs_path = args.check_wip_limit
        open_prs = json.loads(Path(open_prs_path).read_text("utf-8"))
        ok, reason = check_wip_limit(
            branch,
            config,
            open_prs,
            pr_number=args.pr_number,
            repo=args.repo,
            base_ref=args.base_ref,
            head_ref=args.head_ref,
        )
        print(reason)
        return 0 if ok else 1

    if args.check_branch is not None:
        allowed, reason = evaluate_branch(
            args.repo,
            config,
            args.check_branch,
            base_ref=args.base_ref,
            head_ref=args.head_ref,
        )
        print(reason)
        return 0 if allowed else 1

    print(format_status(args.repo, config, base_ref=args.base_ref))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
