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
from collections.abc import Mapping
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
REVIEWED_HEAD_RE = re.compile(
    r"^[ \t]*Reviewed-Head:[ \t]*`?([0-9a-fA-F]{40})`?[ \t]*$",
    re.MULTILINE,
)
HOLDOUT_HEADING_RE = re.compile(
    r"^[ \t]*#{1,6}[ \t]*Adversarial Holdout Test[ \t]*$",
    re.MULTILINE | re.IGNORECASE,
)
MARKDOWN_HEADING_RE = re.compile(r"^[ \t]*#{1,6}[ \t]+\S", re.MULTILINE)
# The skill template's own instruction inside the holdout section.
HOLDOUT_PLACEHOLDER_RE = re.compile(r"\(Mandatory[^)]*\)")
REVIEW_SKILL_PATH = ".agents/skills/upstream_maintainer_review/SKILL.md"
REVIEW_SUBAGENT = "upstream-maintainer-review"
# `gh api` flags that take a value, so the value is not read as the endpoint.
GH_API_VALUE_FLAGS = frozenset(
    {
        "-X",
        "--method",
        "-f",
        "--raw-field",
        "-F",
        "--field",
        "-H",
        "--header",
        "-q",
        "--jq",
        "-t",
        "--template",
        "--input",
        "--hostname",
        "-p",
        "--preview",
        "--cache",
    }
)


def _spawn_reviewer(mode: str, number: str) -> str:
    """Return the one instruction every reminder and CI message repeats."""
    return (
        f"spawn the `{REVIEW_SUBAGENT}` subagent (in a tool without it, a "
        "freshly spawned sub-agent with an empty context that is given only "
        f"the path `{REVIEW_SKILL_PATH}`) and pass it only: mode {mode}, "
        f"pull request {number}"
    )


LIFECYCLE_REMINDER = (
    "Review lifecycle (the `trunk` ruleset requires the check `Gate Result`, "
    "which fails without these records):\n"
    "  - Before writing code under toolchain/ or core/: get a Design Gate "
    "from a fresh-context reviewer and post it on the pull request.\n"
    "  - Before merge: get a Code Review of the current diff from a "
    "fresh-context reviewer and post it; a changed diff needs a new one.\n"
    "  - Never execute the review skill in a context that wrote, planned or "
    "discussed the change: "
    + _spawn_reviewer("design-gate or code-review", "<number>")
    + ", then post its output verbatim as a pull-request comment."
)
DESIGN_GATE_REMINDER = (
    "This file is under toolchain/ or core/. Before writing code there, a "
    "Design Gate from a fresh-context reviewer must be posted on the pull "
    "request (upstream syncs exempt), or the required check `Gate Result` "
    "fails. If none is posted yet: "
    + _spawn_reviewer("design-gate", "<number>")
    + ", then post its output verbatim as a pull-request comment. Never "
    "execute the review skill in your own context. (This reminder is shown "
    "once per session.)"
)
MERGE_REMINDER = (
    "This command marks a pull request ready or merges it. The required "
    "check `Gate Result` fails unless a Code Review record from a "
    "fresh-context reviewer exists for the current diff "
    "(`<!-- review: verdict=PASS -->` with a `Reviewed-Head:` line; any "
    "change to the diff makes it stale). If none exists for the current "
    "head: "
    + _spawn_reviewer("code-review", "<number>")
    + ", post its output verbatim as a pull-request comment, then re-run "
    "the failed `Fork CI` job. Never execute the review skill in your own "
    "context."
)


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


def _gh_subcommand_index(tokens: list[str]) -> int:
    """Return the index of the first `gh` subcommand word in `tokens`."""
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
    return idx


def _parse_gh_segment(tokens: list[str]) -> tuple[str | None, bool]:
    """Return `(branch_or_sentinel, targets_carbon_repo)` for gated `gh`."""
    if not tokens or Path(tokens[0]).name != "gh":
        return None, False

    targets_carbon = any("carbon-lang" in tok for tok in tokens)
    idx = _gh_subcommand_index(tokens)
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


def _gh_readies_or_merges(tokens: list[str]) -> bool:
    """Return True if a `gh` segment marks a pull request ready or merges it.

    `gh pr ready` without `--undo`, `gh pr merge`, and a `gh api` call whose
    endpoint ends in `/ready_for_review` or `/merge`.
    """
    if not tokens or Path(tokens[0]).name != "gh":
        return False
    if _parse_gh_segment(tokens)[0] == "__PR_READY__":
        return True
    words = tokens[_gh_subcommand_index(tokens) :]
    if words[:2] == ["pr", "merge"]:
        return True
    if words[:1] != ["api"]:
        return False
    skip_value = False
    for tok in words[1:]:
        if skip_value:
            skip_value = False
        elif tok in GH_API_VALUE_FLAGS:
            skip_value = True
        elif not tok.startswith("-"):
            # The first positional argument is the endpoint.
            endpoint = tok.split("?", 1)[0].rstrip("/")
            return endpoint.endswith(("/ready_for_review", "/merge"))
    return False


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


def _command_readies_or_merges(command: str) -> bool:
    """Return True if `command` marks a pull request ready or merges one.

    Pure text parsing, like `_command_has_gated_action`.
    """
    for segment in _split_shell_segments(command):
        tokens = _strip_cmd_wrappers(_segment_tokens(segment))
        if tokens and _gh_readies_or_merges(tokens):
            return True
    return False


def _fork_checkout_root(path: Path) -> Path | None:
    """Return the checkout of this fork that contains `path`, if any.

    A checkout is the nearest directory at or above `path` that has a `.git`
    entry and a `fork/` directory: the main checkout or any worktree. Only
    the file system is read.
    """
    try:
        resolved = path.resolve()
        for parent in (resolved, *resolved.parents):
            if (parent / ".git").exists() and (parent / "fork").is_dir():
                return parent
    except OSError:
        pass
    return None


def _is_design_gated_path(file_path: str, cwd: Path, repo: Path) -> bool:
    """Return True if `file_path` is under toolchain/ or core/ of the fork."""
    path = Path(file_path).expanduser()
    if not path.is_absolute():
        path = cwd / path
    root = _fork_checkout_root(path)
    if root is None and _is_in_repo(path, repo):
        root = repo
    if root is None:
        return False
    try:
        rel = path.resolve().relative_to(root.resolve()).as_posix()
    except (OSError, ValueError):
        return False
    return rel.startswith(DESIGN_GATE_REQUIRED_PREFIXES)


def _first_time_this_session(session_id: str, topic: str) -> bool:
    """Return False only if `topic` was already noted for this session.

    The note is an empty file in the system temporary directory, named after
    the session. Without a session id, or when the file cannot be created,
    the answer is True: a repeated reminder is better than a missing one.
    """
    safe = re.sub(r"[^A-Za-z0-9_-]", "_", session_id)[:128]
    if not safe:
        return True
    try:
        marker = Path(tempfile.gettempdir()) / f"carbon-fork-{topic}-{safe}"
        if marker.is_file():
            return False
        marker.touch(exist_ok=False)
    except OSError:
        pass
    return True


def _claude_context(text: str) -> str:
    """Return the PreToolUse output that adds a note and decides nothing.

    The output carries no `permissionDecision`: "allow" would skip the
    session's own permission prompt for the tool call, and a reminder must not
    change whether a command is permitted.
    """
    return json.dumps(
        {
            "hookSpecificOutput": {
                "hookEventName": "PreToolUse",
                "additionalContext": text,
            }
        }
    )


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


def _session_status(repo: Path, fallback_manifest: Path | None) -> str:
    """Return the blocker status, or a one-line warning; never raises."""
    try:
        config = load_config(repo, fallback_manifest=fallback_manifest)
        return format_status(repo, config)
    except Exception as exc:  # noqa: BLE001
        cause = " ".join(f"{type(exc).__name__}: {exc}".split())
        return (
            "WARNING: fork/blockers.json could not be loaded or evaluated "
            f"({cause}); no blocker status is available and pushes, branch "
            "creation and pull-request actions will be refused until it is "
            "repaired."
        )


def handle_antigravity_hook(repo: Path, fallback_manifest: Path | None) -> int:
    raw = sys.stdin.read().strip()
    payload = json.loads(raw) if raw else {}
    event = payload.get("hookEventName", "")

    if event == "SessionStart":
        msg = (
            "[Blockers-First & Design-Gate Hook Active]\n"
            "This hook is an early warning in your own shell, not "
            "enforcement: Fork CI judges the pull request.\n"
            + _session_status(repo, fallback_manifest)
            + "\nMandatory engineering workflow:\n"
            "  1. Resolve active blockers and prerequisites in logical order "
            "before starting downstream features.\n"
            "  2. Treat fork/conformance/ as a regression net ONLY — scope "
            "work from docs/design/, proposals/, and compiler invariants.\n"
            + LIFECYCLE_REMINDER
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


def handle_claude_session_start(
    repo: Path, fallback_manifest: Path | None
) -> int:
    """Print the blocker status and the lifecycle reminder as plain text."""
    print(_session_status(repo, fallback_manifest) + "\n" + LIFECYCLE_REMINDER)
    return 0


def _claude_edit_reminder(
    payload: dict[str, Any], cwd: Path, repo: Path
) -> None:
    """Remind once per session when an Edit or Write targets compiler code.

    Reads neither the manifest nor git, and never blocks.
    """
    file_path = payload.get("tool_input", {}).get("file_path", "")
    if not isinstance(file_path, str):
        raise TypeError("tool_input.file_path is not a string")
    if not file_path or not _is_design_gated_path(file_path, cwd, repo):
        return
    session_id = payload.get("session_id")
    if _first_time_this_session(
        session_id if isinstance(session_id, str) else "",
        "design-gate-reminder",
    ):
        print(_claude_context(DESIGN_GATE_REMINDER))


def handle_claude_hook(repo: Path, fallback_manifest: Path | None) -> int:
    try:
        raw = sys.stdin.read().strip()
        payload = json.loads(raw) if raw else {}
        tool_name = payload.get("tool_name", "")
        cwd = Path(payload.get("cwd") or repo)
        if tool_name in ("Edit", "Write"):
            _claude_edit_reminder(payload, cwd, repo)
        if tool_name != "Bash":
            return 0

        command = payload.get("tool_input", {}).get("command", "")
        if not isinstance(command, str):
            raise TypeError("tool_input.command is not a string")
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
    try:
        if _command_readies_or_merges(command) and (
            _command_touches_repo(command, cwd, repo)
            or _fork_checkout_root(cwd) is not None
        ):
            print(_claude_context(MERGE_REMINDER))
    except Exception as exc:  # noqa: BLE001
        print(
            "blockers-first hook could not add its review reminder "
            f"({type(exc).__name__}: {exc}); this command is not blocked.",
            file=sys.stderr,
        )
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
    edges or the records-only path list requires an
    `ALLOW-ORACLE-CHANGE: fork/blockers.json` git trailer on a non-merge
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
            "weakened unresolved blocker/dependency rules or the "
            "records-only list without "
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


def _verdict_timeline(
    discussion: list[dict[str, Any]],
) -> tuple[list[tuple[int, str, str, str, str]], list[str]]:
    """Return `(events, pr_body_texts)` for a merged discussion.

    An event is `(seq, kind, verdict, section, raw_section)` for a verdict tag
    on its own line, outside code, in a comment or review. `section` is the
    text from that tag to the next one with fenced code blanked out;
    `raw_section` is the same span with the fenced code intact. A tag in the
    pull-request body is not an event.
    """
    timeline: list[tuple[int, str, str, str, str]] = []
    pr_body_texts: list[str] = []
    seq = 0
    for entry in discussion:
        source = str(entry.get("source") or "comment")
        body = (
            str(entry.get("body") or "")
            .replace("\r\n", "\n")
            .replace("\r", "\n")
        )
        if source == "pr_body":
            pr_body_texts.append(_strip_touches_lines(body))
            continue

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
            timeline.append(
                (
                    seq,
                    kind,
                    verdict,
                    fenced_masked[end:next_start],
                    body[end:next_start],
                )
            )
            seq += 1
    return timeline, pr_body_texts


def _pass0_problems(section: str) -> list[str]:
    """Return what the Pass 0 table in `section` lacks; empty when complete.

    Complete means A1-A8 each in a 4-column row marked PASS with evidence.
    """
    pass_checks: set[int] = set()
    fail_checks: set[int] = set()
    for match in PASS0_ROW_RE.finditer(section):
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
    problems = []
    if failed_ids:
        problems.append(f"FAIL on {failed_ids}")
    if missing_ids:
        problems.append(f"missing valid PASS rows for {missing_ids}")
    return problems


def _review_steps(
    mode: str, pr_number: int | None, env: Mapping[str, str] | None = None
) -> str:
    """Return the steps that produce the missing record and re-run the job.

    Complete enough to act on without opening another file. The repository
    and the run come from the standard GitHub Actions variables when set.
    """
    env = os.environ if env is None else env
    slug = env.get("GITHUB_REPOSITORY") or "<owner>/<repo>"
    run_id = env.get("GITHUB_RUN_ID") or "<run id>"
    number = str(pr_number) if pr_number is not None else "<number>"
    return (
        "To make this pull request mergeable:\n"
        "  1. Do not review it in your own context: "
        + _spawn_reviewer(mode, number)
        + ".\n"
        "  2. Post its output verbatim as a comment on the pull request, for "
        f"example `gh api repos/{slug}/issues/{number}/comments "
        "-F body=@<file with the output>`.\n"
        "  3. Re-run this job: "
        f"`gh api -X POST repos/{slug}/actions/runs/{run_id}/"
        "rerun-failed-jobs`."
    )


def check_design_gate(
    repo: Path,
    base_ref: str,
    head_ref: str,
    branch: str,
    discussion: list[dict[str, Any]],
    pr_number: int | None = None,
    env: Mapping[str, str] | None = None,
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

    Records are accepted from any account: this function checks that the
    words exist, not who wrote them.
    """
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

    timeline, grounding_parts = _verdict_timeline(discussion)
    dg_events = [ev for ev in timeline if ev[1] == "design-gate"]
    if not dg_events:
        return (
            False,
            "BLOCKED (design gate required): PR modifies compiler/stdlib files "
            f"({len(code_files)} file(s) under toolchain/ or core/) without a "
            "review comment recording `<!-- design-gate: verdict=APPROVE -->` "
            "from a fresh-context reviewer. Note: tags in `pr_body` do not "
            "count.\n" + _review_steps("design-gate", pr_number, env),
        )

    latest_dg_seq, _, latest_dg_verdict, approved_section, _ = dg_events[-1]
    if latest_dg_verdict != "APPROVE":
        return (
            False,
            "BLOCKED (design gate rejected): latest Design Gate verdict is "
            f"`{latest_dg_verdict}`. Re-approach from the ground up or split "
            "prerequisites into `fork/blockers.json` before obtaining a new "
            "`<!-- design-gate: verdict=APPROVE -->`.",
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
            "fresh `<!-- design-gate: verdict=APPROVE -->`.",
        )

    problems = _pass0_problems(approved_section)
    if problems:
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


def _own_change_patch_id(repo: Path, base_ref: str, rev: str) -> str | None:
    """Return the stable patch id of `rev`'s own change against `base_ref`.

    The change is `git diff <merge-base(base_ref, rev)> <rev>`, so merging
    the base branch into a pull request leaves its id as it was, and any
    change to the pull request's own diff alters it. Returns None when git
    cannot produce it; an empty diff has the id "".
    """
    mb_res = _git(repo, ["merge-base", base_ref, rev])
    merge_base = mb_res.stdout.strip()
    if mb_res.returncode != 0 or not merge_base:
        return None
    # Bytes, not text: a diff may hold content that is not valid UTF-8.
    diff_res = subprocess.run(
        [
            "git",
            "-C",
            str(repo),
            "diff",
            "--no-ext-diff",
            "--no-textconv",
            "--no-color",
            "--no-renames",
            "--full-index",
            merge_base,
            rev,
        ],
        capture_output=True,
        check=False,
    )
    if diff_res.returncode != 0:
        return None
    id_res = subprocess.run(
        ["git", "-C", str(repo), "patch-id", "--stable"],
        input=diff_res.stdout,
        capture_output=True,
        check=False,
    )
    if id_res.returncode != 0:
        return None
    fields = id_res.stdout.decode("ascii", "replace").split()
    return fields[0] if fields else ""


def _holdout_section_filled(section: str, raw_section: str) -> bool:
    """Return True if the record's "Adversarial Holdout Test" has content.

    The heading must be outside code; its body runs to the next heading and
    counts quoted output inside code fences. The skill template's own
    parenthesised instruction is not content.
    """
    heading = HOLDOUT_HEADING_RE.search(section)
    if heading is None:
        return False
    following = MARKDOWN_HEADING_RE.search(section, heading.end())
    body = raw_section[
        heading.end() : following.start() if following else len(section)
    ]
    body = HOLDOUT_PLACEHOLDER_RE.sub("", body).strip()
    if body.upper() in ("TBD", "TODO", "NONE"):
        return False
    return sum(1 for ch in body if ch.isalnum()) >= 3


def _review_record_defect(
    repo: Path,
    base_ref: str,
    head_sha: str,
    needs_holdout: bool,
    section: str,
    raw_section: str,
) -> tuple[str, str]:
    """Return `(case, detail)` for one PASS record; `("", ...)` when valid."""
    missing: list[str] = []
    reviewed_match = REVIEWED_HEAD_RE.search(section)
    if reviewed_match is None:
        missing.append(
            "a `Reviewed-Head: <40-character commit SHA>` line under the tag"
        )
    pass0 = _pass0_problems(section)
    if pass0:
        missing.append(
            "a Pass 0 table with A1-A8 all PASS and evidence "
            f"({'; '.join(pass0)})"
        )
    if needs_holdout and not _holdout_section_filled(section, raw_section):
        missing.append(
            "a non-empty `## Adversarial Holdout Test` section (required "
            "because the diff touches toolchain/ or core/)"
        )
    if missing or reviewed_match is None:
        return "malformed", "it lacks " + "; ".join(missing)

    reviewed = reviewed_match.group(1).lower()
    if reviewed == head_sha:
        return "", reviewed
    ancestor = _git(repo, ["merge-base", "--is-ancestor", reviewed, head_sha])
    if ancestor.returncode != 0:
        return (
            "stale",
            f"it reviewed {reviewed}, which is not an ancestor of the pull "
            f"request's head {head_sha}",
        )
    reviewed_id = _own_change_patch_id(repo, base_ref, reviewed)
    head_id = _own_change_patch_id(repo, base_ref, head_sha)
    if reviewed_id is None or head_id is None:
        return (
            "stale",
            f"it reviewed {reviewed} and the head is {head_sha}, but git "
            "could not compare the pull request's own diff at the two "
            "commits",
        )
    if reviewed_id != head_id:
        return (
            "stale",
            f"it reviewed {reviewed}; the head is now {head_sha} and the "
            "pull request's own diff has changed since",
        )
    return "", reviewed


def check_review_record(
    repo: Path,
    config: dict[str, Any],
    base_ref: str,
    head_ref: str,
    discussion: list[dict[str, Any]],
    pr_number: int | None = None,
    env: Mapping[str, str] | None = None,
) -> tuple[bool, str]:
    """Check that a pull request carries a Code Review PASS for its diff.

    `head_ref` is the pull request's own head commit, not GitHub's synthetic
    merge commit. Every pull request needs the record except a records-only
    one. A record is a comment or review (never the pull-request body) with:
      - `<!-- review: verdict=PASS -->` on its own line, outside code;
      - a `Reviewed-Head: <40 hex>` line;
      - the Pass 0 table with A1-A8 all `PASS`;
      - a non-empty "Adversarial Holdout Test" section when the diff touches
        `toolchain/` or `core/`;
      - no newer review verdict other than `PASS` after it;
      - a reviewed commit that is an ancestor of the head and at which the
        pull request's own diff has the same `git patch-id --stable` as at
        the head (see `_own_change_patch_id`).

    The records are comments: this catches a forgotten or stale review, not
    a fabricated one.
    """
    records = _records_only_change(repo, config, base_ref, head_ref)
    if records is not None:
        return (
            True,
            "code-review record not required: records-only change "
            f"({len(records)} file(s))",
        )
    changed, err = _diff_changed_files(repo, base_ref, head_ref)
    head_res = _git(repo, ["rev-parse", "--verify", f"{head_ref}^{{commit}}"])
    if changed is None or head_res.returncode != 0:
        return (
            False,
            "review-record check failed to inspect the pull request's diff: "
            f"{err or head_res.stderr.strip()}",
        )
    head_sha = head_res.stdout.strip()
    needs_holdout = any(
        p.startswith(DESIGN_GATE_REQUIRED_PREFIXES) for p in changed
    )

    reviews = [
        ev for ev in _verdict_timeline(discussion)[0] if ev[1] == "review"
    ]
    vetoes = [ev for ev in reviews if ev[2] != "PASS"]
    last_veto_seq = vetoes[-1][0] if vetoes else -1
    # Newest first: only a PASS that no other verdict follows can count.
    candidates = [
        ev
        for ev in reversed(reviews)
        if ev[2] == "PASS" and ev[0] > last_veto_seq
    ]
    steps = _review_steps("code-review", pr_number, env)
    if not candidates and vetoes:
        return (
            False,
            "BLOCKED (code review not passed): the latest review verdict on "
            f"this pull request is `{vetoes[-1][2]}` and no "
            "`<!-- review: verdict=PASS -->` record follows it. Address its "
            "findings with new commits, then get a new review.\n" + steps,
        )
    if not candidates:
        return (
            False,
            "BLOCKED (code review record required): no comment or review on "
            "this pull request records `<!-- review: verdict=PASS -->` (a "
            "tag in the pull-request body does not count).\n" + steps,
        )

    newest_defect = ("", "")
    for _, _, _, section, raw_section in candidates:
        case, detail = _review_record_defect(
            repo, base_ref, head_sha, needs_holdout, section, raw_section
        )
        if not case:
            return (
                True,
                f"code review record: OK (PASS for {detail}; the pull "
                f"request's own diff is the same at the head {head_sha})",
            )
        if not newest_defect[0]:
            newest_defect = (case, detail)
    case, detail = newest_defect
    return (
        False,
        f"BLOCKED ({case} code review record): the latest "
        f"`<!-- review: verdict=PASS -->` record does not count: {detail}.\n"
        + steps,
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


def _self_test_manifest_records_guard(
    repo: Path, cfg_open: dict[str, Any]
) -> None:
    """Widening records_only_globs is a guarded manifest change."""

    def _commit(label: str, parent: str, cfg: dict[str, Any]) -> str:
        assert (
            _git(repo, ["checkout", "-B", f"rg-{label}", parent]).returncode
            == 0
        )
        (repo / "fork" / "blockers.json").write_text(
            json.dumps(cfg), encoding="utf-8"
        )
        assert _git(repo, ["add", "fork/blockers.json"]).returncode == 0
        assert _git(repo, ["commit", "-m", f"manifest {label}"]).returncode == 0
        return _git(repo, ["rev-parse", "HEAD"]).stdout.strip()

    guarded = {**cfg_open, "records_only_globs": ["fork/STATUS.md"]}
    base = _commit("base", "trunk", guarded)
    head = _commit(
        "widened",
        base,
        {**guarded, "records_only_globs": ["fork/STATUS.md", "fork/*"]},
    )
    ok, reason = check_manifest_diff(repo, base, head)
    assert not ok and "Widened records_only_globs (['fork/*'])" in reason, (
        ok,
        reason,
    )
    # The same authorisation as every other weakening.
    trailer = "Authorize\n\nALLOW-ORACLE-CHANGE: fork/blockers.json"
    assert (
        _git(repo, ["commit", "--allow-empty", "-m", trailer]).returncode == 0
    )
    ok, reason = check_manifest_diff(repo, base, "HEAD")
    assert ok, reason

    # A narrower records list is not a weakening.
    head = _commit("narrowed", base, {**guarded, "records_only_globs": []})
    ok, reason = check_manifest_diff(repo, base, head)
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
    assert start_msg.endswith(LIFECYCLE_REMINDER), start_msg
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
    assert start_msg.endswith(LIFECYCLE_REMINDER), start_msg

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
    # Edit and Write go through the same command as Bash.
    edit_commands = [
        hook["command"]
        for entry in settings["hooks"]["PreToolUse"]
        if entry.get("matcher") == "Edit|Write"
        for hook in entry["hooks"]
    ]
    assert edit_commands == commands, edit_commands
    # One SessionStart command, for startup, resume and compaction.
    start_groups = settings["hooks"]["SessionStart"]
    assert sorted(group["matcher"] for group in start_groups) == [
        "compact",
        "resume",
        "startup",
    ], start_groups
    start_commands = {
        hook["command"] for group in start_groups for hook in group["hooks"]
    }
    assert len(start_commands) == 1, start_commands
    marker_dir = tmp / "wrapper tmp"
    marker_dir.mkdir()

    def _run(
        project: Path, payload: str, command: str = commands[0]
    ) -> subprocess.CompletedProcess[str]:
        return subprocess.run(
            ["sh", "-c", command],
            input=payload,
            capture_output=True,
            text=True,
            check=False,
            env={
                **os.environ,
                "CLAUDE_PROJECT_DIR": str(project),
                "TMPDIR": str(marker_dir),
            },
        )

    def _run_start(project: Path) -> subprocess.CompletedProcess[str]:
        res = _run(project, "{}", command=next(iter(start_commands)))
        # A SessionStart hook never fails and never writes to stderr.
        assert res.returncode == 0 and not res.stderr, res
        return res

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
        # SessionStart: a script that cannot give the status still leaves
        # the reminder in the model's context.
        start = _run_start(project).stdout
        assert ("status script could not run" in start) == (idx != 0), (
            label,
            start,
        )
        if idx != 0:
            for needle in (
                "Design Gate",
                "Code Review of the current diff",
                f"the {REVIEW_SUBAGENT} subagent",
                "never your own context",
                "Gate Result fails without these records",
            ):
                assert needle in start, (label, needle, start)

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
    edit = {
        "session_id": "wrapper-session",
        "tool_name": "Edit",
        "cwd": str(hook_repo),
        "tool_input": {"file_path": str(hook_repo / "core" / "x.carbon")},
    }
    res = _run(hook_repo, json.dumps(edit))
    assert res.returncode == 0 and not res.stderr, res
    assert json.loads(res.stdout) == json.loads(
        _claude_context(DESIGN_GATE_REMINDER)
    ), res
    start = _run_start(hook_repo).stdout
    assert "ACTIVE REPO BLOCKERS" in start, start
    assert start.rstrip().endswith(LIFECYCLE_REMINDER), start


def _self_test_review_record(tmp: Path) -> None:
    """A Code Review PASS record must exist and fit the current diff."""
    repo = tmp / "review" / "carbon-lang"
    repo.mkdir(parents=True)
    assert _git(repo, ["init", "-b", "trunk"]).returncode == 0
    for key, val in (("user.email", "test@example.com"), ("user.name", "Test")):
        assert _git(repo, ["config", key, val]).returncode == 0

    def _commit(
        branch: str, parent: str | None, writes: dict[str, str | bytes]
    ) -> str:
        if parent is not None:
            assert (
                _git(repo, ["checkout", "-B", branch, parent]).returncode == 0
            )
        for rel, content in writes.items():
            (repo / rel).parent.mkdir(parents=True, exist_ok=True)
            if isinstance(content, bytes):
                (repo / rel).write_bytes(content)
            else:
                (repo / rel).write_text(content, encoding="utf-8")
        assert _git(repo, ["add", "-A"]).returncode == 0
        assert _git(repo, ["commit", "-m", f"{branch} commit"]).returncode == 0
        return _git(repo, ["rev-parse", "HEAD"]).stdout.strip()

    t0 = _commit(
        "trunk",
        None,
        {
            "a.txt": "a\n",
            "docs/d.md": "one\ntwo\nthree\n",
            "toolchain/x.cpp": "// x\n",
            "fork/STATUS.md": "# Status\n",
        },
    )
    p1 = _commit("feature", t0, {"docs/d.md": "one\ntwo changed\nthree\n"})
    p2 = _commit("feature", None, {"docs/d.md": "one\ntwo again\nthree\n"})
    t1 = _commit("trunk", "trunk", {"a.txt": "a\nb\n"})
    # `trunk` merged into the pull request: its own diff is what it was.
    assert _git(repo, ["checkout", "-B", "merged", p1]).returncode == 0
    assert (
        _git(repo, ["merge", "--no-ff", t1, "-m", "merge trunk"]).returncode
        == 0
    )
    p3 = _git(repo, ["rev-parse", "HEAD"]).stdout.strip()
    c1 = _commit("code", t0, {"toolchain/x.cpp": "// x changed\n"})
    r1 = _commit("records", t0, {"fork/STATUS.md": "# Status 2\n"})
    b1 = _commit("binary", t0, {"blob.bin": b"\x00\xff\x01 one"})
    b2 = _commit("binary", None, {"blob.bin": b"\x00\xff\x01 two"})

    cfg = {
        "schema_version": 1,
        "records_only_globs": ["fork/STATUS.md"],
        "repo_blockers": [],
        "feature_dag": [],
    }
    table = "\n".join(
        f"| A{i} | Check {i} | PASS | verified evidence |" for i in range(1, 9)
    )

    def _record(
        sha: str,
        verdict: str = "PASS",
        rows: str = table,
        extra: str = "",
        source: str = "comment",
    ) -> dict[str, Any]:
        reviewed = f"Reviewed-Head: {sha}\n" if sha else ""
        return {
            "source": source,
            "body": f"<!-- review: verdict={verdict} -->\n{reviewed}\n"
            f"## Pass 0\n\n{rows}\n{extra}",
        }

    def _check(
        base: str, head: str, entries: list[dict[str, Any]]
    ) -> tuple[bool, str]:
        return check_review_record(
            repo, cfg, base, head, entries, pr_number=91, env={}
        )

    # 1. No record: the message is the instruction itself.
    ok, reason = _check(t0, p1, [])
    assert not ok and "code review record required" in reason, (ok, reason)
    for needle in (
        f"`{REVIEW_SUBAGENT}` subagent",
        REVIEW_SKILL_PATH,
        "mode code-review, pull request 91",
        "Do not review it in your own context",
        "verbatim",
        "repos/<owner>/<repo>/issues/91/comments",
        "gh api -X POST repos/<owner>/<repo>/actions/runs/<run id>/"
        "rerun-failed-jobs",
    ):
        assert needle in reason, (needle, reason)
    ok, reason = check_review_record(
        repo,
        cfg,
        t0,
        p1,
        [],
        env={"GITHUB_REPOSITORY": "o/r", "GITHUB_RUN_ID": "777"},
    )
    assert not ok and "pull request <number>" in reason, (ok, reason)
    assert "repos/o/r/actions/runs/777/rerun-failed-jobs" in reason, reason
    # A tag in the pull-request body, in a code fence or in inline code is
    # not a record.
    good = _record(p1)
    for entries in (
        [{**good, "source": "pr_body"}],
        [{"source": "comment", "body": "```\n" + good["body"] + "\n```\n"}],
        [{"source": "comment", "body": "`<!-- review: verdict=PASS -->`"}],
    ):
        ok, reason = _check(t0, p1, entries)
        assert not ok and "code review record required" in reason, (ok, reason)

    # 2. A well-formed record for the head passes, as a comment or a review.
    for entry in (good, _record(p1, source="review"), _record(p1.upper())):
        ok, reason = _check(t0, p1, [entry])
        assert ok and "code review record: OK" in reason, (ok, reason)
    ok, reason = _check(t0, p1, [_record(f"`{p1}`")])
    assert ok, reason

    # 3. Malformed: no Reviewed-Head, a short SHA, an incomplete Pass 0.
    for entry, needle in (
        (_record(""), "`Reviewed-Head: <40-character commit SHA>` line"),
        (_record(p1[:12]), "`Reviewed-Head: <40-character commit SHA>` line"),
        (
            _record(
                p1,
                rows=table.replace("| A3 | Check 3 | PASS", "| A3 | C | FAIL"),
            ),
            "FAIL on ['A3']",
        ),
        (
            _record(p1, rows="\n".join(table.splitlines()[:6])),
            "missing valid PASS rows for ['A7', 'A8']",
        ),
    ):
        ok, reason = _check(t0, p1, [entry])
        assert not ok and "malformed code review record" in reason, (ok, reason)
        assert needle in reason, (needle, reason)
        assert "mode code-review, pull request 91" in reason, reason

    # 4. A diff under toolchain/ or core/ needs a holdout section with content.
    holdout = "\n## Adversarial Holdout Test\n"
    placeholder = "(Mandatory in code-review mode before PASS: the test.)\n"
    for extra in (
        "",
        holdout,
        holdout + "\n## Findings\n- [MINOR] something else\n",
        holdout + placeholder,
        holdout + "TBD\n",
        "```\n" + holdout + "ran it\n```\n",
    ):
        ok, reason = _check(t0, c1, [_record(c1, extra=extra)])
        assert not ok and "malformed code review record" in reason, (
            extra,
            reason,
        )
        assert "`## Adversarial Holdout Test` section" in reason, reason
        # A diff outside toolchain/ and core/ does not need the section.
        ok, reason = _check(t0, p1, [_record(p1, extra=extra)])
        assert ok, (extra, reason)
    for extra in (
        holdout + "Ran nested_generic.carbon: exit 0.\n",
        holdout + placeholder + "\n```\n$ carbon compile t.carbon\nok\n```\n",
        holdout.replace("## A", "### a") + "Green in run 123.\n\n## Other\n",
    ):
        ok, reason = _check(t0, c1, [_record(c1, extra=extra)])
        assert ok, (extra, reason)

    # 5. Stale: the pull request's own diff changed after the review.
    ok, reason = _check(t0, p2, [_record(p1)])
    assert not ok and "stale code review record" in reason, (ok, reason)
    assert p1 in reason and p2 in reason, reason
    assert "own diff has changed" in reason, reason
    assert "mode code-review, pull request 91" in reason, reason
    ok, reason = _check(t0, p2, [_record(p1), _record(p2)])
    assert ok and p2 in reason, (ok, reason)
    # A changed binary file is a changed diff.
    ok, reason = _check(t0, b2, [_record(b1)])
    assert not ok and "stale code review record" in reason, (ok, reason)
    # Not an ancestor of the head: another branch, a later commit of the same
    # branch, a SHA that does not exist.
    for other in (c1, p2, "0123456789abcdef0123456789abcdef01234567"):
        ok, reason = _check(t0, p1, [_record(other)])
        assert not ok and "stale code review record" in reason, (ok, reason)
        assert "not an ancestor" in reason and other in reason, reason
    # An ancestor that is not a commit of the pull request: the base itself.
    ok, reason = _check(t0, p1, [_record(t0)])
    assert not ok and "stale code review record" in reason, (ok, reason)

    # 6. A clean merge of the base branch keeps the review, on either side.
    ok, reason = _check(t1, p3, [_record(p1)])
    assert ok and p1 in reason and p3 in reason, (ok, reason)
    ok, reason = _check(t1, p1, [_record(p1)])
    assert ok, reason
    assert _own_change_patch_id(repo, t1, p3) == _own_change_patch_id(
        repo, t0, p1
    )
    assert _own_change_patch_id(repo, t0, t0) == ""
    assert _own_change_patch_id(repo, t0, "no-such-rev") is None

    # 7. A newer verdict other than PASS blocks until a newer PASS for the
    #    current diff follows it; an older valid PASS still counts when the
    #    newest PASS is malformed.
    for verdict in (
        "REVISE",
        "CHANGES_REQUESTED",
        "SPLIT_INTO_PREREQUISITES",
        "REDESIGN_FROM_SCRATCH",
    ):
        veto = _record("", verdict=verdict, rows="")
        ok, reason = _check(t0, p1, [good, veto])
        assert not ok and "code review not passed" in reason, (verdict, reason)
        assert f"`{verdict}`" in reason, reason
        assert "Address its findings" in reason, reason
        assert "mode code-review, pull request 91" in reason, reason
        ok, reason = _check(t0, p1, [veto])
        assert not ok and "code review not passed" in reason, (verdict, reason)
        ok, reason = _check(t0, p1, [good, veto, good])
        assert ok, (verdict, reason)
        ok, reason = _check(t0, p2, [good, veto, good])
        assert not ok and "stale code review record" in reason, (ok, reason)
    ok, reason = _check(t0, p1, [good, _record("")])
    assert ok, reason
    ok, reason = _check(t0, p1, [_record(""), _record(t0)])
    assert not ok and "stale code review record" in reason, (ok, reason)

    # 8. A records-only pull request needs no review record; any other does.
    ok, reason = _check(t0, r1, [])
    assert ok and "records-only change" in reason, (ok, reason)
    ok, reason = check_review_record(
        repo, {**cfg, "records_only_globs": []}, t0, r1, [], env={}
    )
    assert not ok and "code review record required" in reason, (ok, reason)
    ok, reason = _check(t0, "no-such-rev", [good])
    assert not ok and "failed to inspect" in reason, (ok, reason)

    # 9. The command line, as the workflow calls it.
    manifest = tmp / "review_manifest.json"
    manifest.write_text(json.dumps(cfg), encoding="utf-8")
    discussion = tmp / "review_discussion.json"
    cli = [
        sys.executable,
        "-I",
        "-B",
        str(Path(__file__).resolve()),
        "--repo",
        str(repo),
        "--manifest",
        str(manifest),
        "--pr-number=91",
        "--check-review-record",
    ]
    env = {
        **os.environ,
        "GITHUB_REPOSITORY": "jmann345/carbon-lang",
        "GITHUB_RUN_ID": "4242",
    }
    for base, head, entries, want_rc, want in (
        (t0, p1, [], 1, "code review record required"),
        (t0, p1, [good], 0, "code review record: OK"),
        (t0, p2, [good], 1, "stale code review record"),
        (t1, p3, [good], 0, "code review record: OK"),
        (t0, r1, [], 0, "records-only change"),
    ):
        discussion.write_text(json.dumps(entries), encoding="utf-8")
        res = subprocess.run(
            [*cli, base, head, str(discussion)],
            capture_output=True,
            text=True,
            check=False,
            env=env,
        )
        assert res.returncode == want_rc and want in res.stdout, (want, res)
        if want_rc:
            assert (
                "gh api -X POST repos/jmann345/carbon-lang/actions/runs/4242/"
                "rerun-failed-jobs" in res.stdout
            ), res
            assert "pull request 91" in res.stdout, res


def _self_test_claude_reminders(tmp: Path, hook_repo: Path) -> None:
    """Claude Code gets the review rules at session start and at the action.

    `hook_repo` is on `dev/feature` with one open blocker and a valid manifest.
    """
    marker_dir = tmp / "marker tmp"
    marker_dir.mkdir()
    no_git = tmp / "reminder-path-without-git"
    no_git.mkdir()
    manifest = hook_repo / "fork" / "blockers.json"
    good = manifest.read_text(encoding="utf-8")

    def _hook(
        payload: dict[str, Any],
        mode: str = "claude",
        without_git: bool = False,
    ) -> subprocess.CompletedProcess[str]:
        env = {**os.environ, "TMPDIR": str(marker_dir)}
        if without_git:
            env["PATH"] = str(no_git)
        return _run_hook_process(mode, payload, hook_repo, env=env)

    def _context(res: subprocess.CompletedProcess[str]) -> str:
        """Return the additionalContext of an allowing PreToolUse output."""
        assert res.returncode == 0 and not res.stderr, res
        out = json.loads(res.stdout)
        assert set(out) == {"hookSpecificOutput"}, out
        specific = out["hookSpecificOutput"]
        assert specific["hookEventName"] == "PreToolUse", out
        # A reminder never carries a permission decision: "allow" would skip
        # the session's own permission prompt for the tool call.
        assert set(specific) == {"hookEventName", "additionalContext"}, out
        return specific["additionalContext"]

    def _silent(res: subprocess.CompletedProcess[str]) -> None:
        assert res.returncode == 0 and not res.stdout and not res.stderr, res

    # 1. SessionStart: status and reminder as plain text; never a failure.
    start = {"hook_event_name": "SessionStart", "source": "compact"}
    res = _hook(start, mode="claude-session-start")
    assert res.returncode == 0 and not res.stderr, res
    assert "ACTIVE REPO BLOCKERS" in res.stdout, res
    assert res.stdout.rstrip().endswith(LIFECYCLE_REMINDER), res
    for needle in (
        "Before writing code under toolchain/ or core/: get a Design Gate",
        "Before merge: get a Code Review of the current diff",
        "Never execute the review skill in a context that wrote",
        f"`{REVIEW_SUBAGENT}` subagent",
        "`Gate Result`",
        "`trunk` ruleset",
    ):
        assert needle in LIFECYCLE_REMINDER, needle
    for text in (None, good.replace('"repo_blockers"', '<<<<<<< HEAD\n"x"', 1)):
        if text is None:
            manifest.unlink()
        else:
            manifest.write_text(text, encoding="utf-8")
        for without_git in (False, True):
            res = _hook(
                start, mode="claude-session-start", without_git=without_git
            )
            assert res.returncode == 0 and not res.stderr, res
            lines = res.stdout.splitlines()
            assert lines[0].startswith(
                "WARNING: fork/blockers.json could not be loaded"
            ), res
            assert "\n".join(lines[1:]) == LIFECYCLE_REMINDER, res
    manifest.write_text(good, encoding="utf-8")
    res = _hook(start, mode="claude-session-start", without_git=True)
    assert res.returncode == 0 and LIFECYCLE_REMINDER in res.stdout, res

    # 2. Bash: marking a pull request ready or merging one adds a reminder
    #    when nothing blocks the command, and only then.
    ready_api = (
        "gh api -X POST "
        "repos/jmann345/carbon-lang/pulls/91/ccr/ready_for_review"
    )
    merge_api = "gh api --method PUT repos/jmann345/carbon-lang/pulls/91/merge"
    for command in (
        "gh pr merge 91 --merge",
        "cd fork && gh -R jmann345/carbon-lang pr merge 91",
        ready_api,
        merge_api,
        "gh api repos/jmann345/carbon-lang/pulls/91/merge/ -X PUT",
        "echo start; env GH_PAGER= gh pr merge 91",
    ):
        assert _command_readies_or_merges(command), command
        text = _context(_hook(_claude_payload(command, hook_repo)))
        assert text == MERGE_REMINDER, (command, text)
    for needle in (
        "Code Review record",
        "current diff",
        "`Gate Result` fails",
        f"`{REVIEW_SUBAGENT}` subagent",
        "mode code-review, pull request <number>",
        "Never execute the review skill in your own context",
    ):
        assert needle in MERGE_REMINDER, needle
    for command in (
        "gh pr ready 91 --undo",
        "gh pr view 91",
        "gh pr list",
        "gh api repos/jmann345/carbon-lang/pulls/91",
        "gh api repos/jmann345/carbon-lang/pulls/91/merges",
        "gh api repos/jmann345/carbon-lang/issues/91/comments -f body=/merge",
        "gh api -H /merge repos/jmann345/carbon-lang/pulls/91",
        "echo gh pr merge 91",
        "git status",
    ):
        assert not _command_readies_or_merges(command), command
        _silent(_hook(_claude_payload(command, hook_repo)))
    # Blocked commands stay blocked, with no reminder in place of the block.
    res = _hook(_claude_payload("gh pr ready 91", hook_repo))
    assert res.returncode == 2 and "open-blk" in res.stderr, res
    assert not res.stdout, res
    # Allowed `gh pr ready`: the reminder. A merge needs neither the manifest
    # nor git, and a command outside every checkout of the fork gets nothing.
    assert (
        _git(hook_repo, ["checkout", "-b", "dev/open-blk-fix"]).returncode == 0
    )
    text = _context(_hook(_claude_payload("gh pr ready 91", hook_repo)))
    assert text == MERGE_REMINDER, text
    assert _git(hook_repo, ["checkout", "dev/feature"]).returncode == 0
    manifest.unlink()
    text = _context(
        _hook(_claude_payload("gh pr merge 91", hook_repo), without_git=True)
    )
    assert text == MERGE_REMINDER, text
    manifest.write_text(good, encoding="utf-8")
    elsewhere = tmp / "not a checkout"
    elsewhere.mkdir()
    _silent(_hook(_claude_payload("gh pr merge 91", elsewhere)))
    sibling = tmp / "sibling-worktree"
    (sibling / "fork").mkdir(parents=True)
    (sibling / "toolchain" / "check").mkdir(parents=True)
    (sibling / ".git").write_text("gitdir: elsewhere\n", encoding="utf-8")
    text = _context(_hook(_claude_payload("gh pr merge 91", sibling)))
    assert text == MERGE_REMINDER, text

    # 3. Edit and Write under toolchain/ or core/: one reminder per session.
    def _edit(
        file_path: Any,
        session: Any = "session-1",
        tool: str = "Edit",
        without_git: bool = False,
    ) -> subprocess.CompletedProcess[str]:
        payload: dict[str, Any] = {
            "hook_event_name": "PreToolUse",
            "tool_name": tool,
            "cwd": str(hook_repo),
            "tool_input": {"file_path": file_path},
        }
        if session is not None:
            payload["session_id"] = session
        return _hook(payload, without_git=without_git)

    compiler_file = str(hook_repo / "toolchain" / "check" / "new_file.cpp")
    manifest.unlink()
    # Other paths: silent, with neither the manifest nor git.
    for other in (
        str(hook_repo / "fork" / "notes.md"),
        str(hook_repo / "docs" / "toolchain" / "x.md"),
        str(elsewhere / "toolchain" / "x.cpp"),
        "fork/toolchain/x.cpp",
        "",
    ):
        _silent(_edit(other, without_git=True))
    assert list(marker_dir.iterdir()) == [], list(marker_dir.iterdir())
    text = _context(_edit(compiler_file, without_git=True))
    assert text == DESIGN_GATE_REMINDER, text
    for needle in (
        "Design Gate",
        "`Gate Result`",
        f"`{REVIEW_SUBAGENT}` subagent",
        "mode design-gate, pull request <number>",
        "Never execute the review skill in your own context",
    ):
        assert needle in DESIGN_GATE_REMINDER, needle
    manifest.write_text(good, encoding="utf-8")
    markers = [entry.name for entry in marker_dir.iterdir()]
    assert markers == ["carbon-fork-design-gate-reminder-session-1"], markers
    # The same session is not reminded again, by either tool or path form.
    _silent(_edit(compiler_file))
    _silent(_edit(str(hook_repo / "core" / "prelude.carbon"), tool="Write"))
    _silent(_edit("toolchain/check/eval.cpp"))
    # Another session is, and so are a relative path, core/, a sibling
    # checkout of the fork and the Write tool.
    for session, file_path, tool in (
        ("session-2", "toolchain/check/eval.cpp", "Edit"),
        ("session-3", str(hook_repo / "core" / "prelude.carbon"), "Write"),
        ("session-4", str(sibling / "toolchain" / "check" / "x.cpp"), "Edit"),
    ):
        text = _context(_edit(file_path, session=session, tool=tool))
        assert text == DESIGN_GATE_REMINDER, (session, text)
        _silent(_edit(file_path, session=session, tool=tool))
    # A session id is never used as a path.
    text = _context(_edit(compiler_file, session="../../escape/x"))
    assert text == DESIGN_GATE_REMINDER, text
    assert (
        marker_dir / "carbon-fork-design-gate-reminder-______escape_x"
    ).is_file()
    assert not (tmp / "escape").exists()
    # No session id, or a marker that cannot be written: reminded every time.
    (marker_dir / "carbon-fork-design-gate-reminder-session-5").mkdir()
    for session in (None, "", 7, "session-5"):
        for _ in range(2):
            text = _context(_edit(compiler_file, session=session))
            assert text == DESIGN_GATE_REMINDER, (session, text)
    # An unexpected input is one line on stderr and never a block.
    for res in (
        _edit(5),
        _hook({"tool_name": "Write", "tool_input": ["not", "a", "dict"]}),
    ):
        assert res.returncode == 0 and not res.stdout, res
        assert len(res.stderr.strip().splitlines()) == 1, res
        assert "could not read its input" in res.stderr, res


def _self_test_review_wiring(tmp: Path) -> None:
    """The workflow, the skill template and the reviewer files fit the check."""
    workflow = _checkout_file(".github/workflows/fork_ci.yaml")
    skill = _checkout_file(REVIEW_SKILL_PATH)
    agent = _checkout_file(f".claude/agents/{REVIEW_SUBAGENT}.md")
    agents_md = _checkout_file("AGENTS.md")
    if workflow is None or skill is None or agent is None or agents_md is None:
        return
    text = workflow.read_text("utf-8")

    # 1. The guard step runs the review-record check after the design gate,
    #    on the pull request's own head commit, which arrives through `env:`.
    assert (
        "          PR_HEAD_SHA: ${{ github.event.pull_request.head.sha }}\n"
        in text
    ), "PR_HEAD_SHA is not passed through env"
    calls = re.findall(
        r'python3 -B "\$(\w+)" \\\n((?:\s+.*\\\n)*\s+.*\n)', text
    )
    review_calls = [c for c in calls if "--check-review-record" in c[1]]
    assert len(review_calls) == 1, calls
    guard_var, review_args = review_calls[0]
    assert guard_var == "REVIEW_GUARD", review_calls
    assert (
        '--check-review-record "$BASE" "$PR_HEAD_SHA" \\\n'
        '            "$RUNNER_TEMP/pr_discussion.json"\n' in review_args
    ), review_args
    assert '--manifest "$BLOCKER_MANIFEST"' in review_args, review_args
    assert '"--pr-number=$PR_NUM"' in review_args, review_args
    assert text.index("--check-design-gate") < text.index(
        '--check-review-record "$BASE"'
    ), "the review-record check must come after the design gate"
    assert text.count("github.event.pull_request.head.sha") == 1, (
        "the head SHA must reach the script through env only"
    )
    # A base revision without the mode is judged by the pull request's script.
    assert (
        '          REVIEW_GUARD="$BLOCKER_GUARD"\n'
        "          if ! grep -q -e '--check-review-record' \"$BLOCKER_GUARD\"; "
        "then\n"
        '            REVIEW_GUARD="fork/ci/check_blockers_first.py"\n'
        "          fi\n" in text
    ), "bootstrap for a base script without --check-review-record is missing"
    design_calls = [c for c in calls if "--check-design-gate" in c[1]]
    assert len(design_calls) == 1, calls
    assert "--manifest" not in design_calls[0][1], design_calls

    # 2. The discussion filters emit source, ts and body, nothing else.
    programs: dict[str, str] = {}
    for program in re.findall(r"--jq '([^']*)'", text):
        source = re.search(r'source: "(\w+)"', program)
        if source is not None:
            programs[source.group(1)] = program
    assert set(programs) == {"pr_body", "comment", "review"}, programs
    for source, program in programs.items():
        fields = re.search(r"\{source: [^}]*\}", program)
        assert fields is not None, program
        keys = re.findall(r"(\w+): ", fields.group(0))
        assert keys == ["source", "ts", "body"], (source, keys)

    # 3. A record written from the skill's own template satisfies the check,
    #    through the workflow's filters when jq is installed.
    template = re.search(
        r"### Step 3:.*?```markdown\n(.*?)\n```", skill.read_text("utf-8"), re.S
    )
    assert template is not None, "the skill has no Step 3 template"
    lines = template.group(1).splitlines()
    tag_at = [
        i for i, line in enumerate(lines) if line.startswith("<!-- review:")
    ]
    assert len(tag_at) == 1, lines[:6]
    assert lines[tag_at[0]] == (
        "<!-- review: verdict=PASS | REVISE | SPLIT_INTO_PREREQUISITES | "
        "REDESIGN_FROM_SCRATCH -->"
    ), lines[tag_at[0]]
    assert lines[tag_at[0] + 1].startswith("Reviewed-Head: <"), lines[:6]

    repo = tmp / "wiring" / "carbon-lang"
    (repo / "toolchain").mkdir(parents=True)
    assert _git(repo, ["init", "-b", "trunk"]).returncode == 0
    for key, val in (("user.email", "test@example.com"), ("user.name", "Test")):
        assert _git(repo, ["config", key, val]).returncode == 0
    shas = []
    for content in ("// a\n", "// b\n"):
        (repo / "toolchain" / "x.cpp").write_text(content, encoding="utf-8")
        assert _git(repo, ["add", "-A"]).returncode == 0
        assert _git(repo, ["commit", "-m", "c"]).returncode == 0
        shas.append(_git(repo, ["rev-parse", "HEAD"]).stdout.strip())
    base, head = shas
    filled = "\n".join(lines[tag_at[0] :])
    filled = filled.replace(lines[tag_at[0]], "<!-- review: verdict=PASS -->")
    filled = filled.replace(lines[tag_at[0] + 1], f"Reviewed-Head: {head}")
    filled = filled.replace("PASS/FAIL | ...", "PASS | verified in the diff")
    cfg = {"schema_version": 1, "repo_blockers": [], "feature_dag": []}
    record = {"source": "comment", "ts": "2026-02-01T00:00:00Z", "body": filled}
    # The template's holdout section holds only its own instruction.
    ok, reason = check_review_record(repo, cfg, base, head, [record], env={})
    assert not ok and "`## Adversarial Holdout Test` section" in reason, reason
    assert "lacks a non-empty" in reason, reason
    record["body"] = filled + "\nRan holdout.carbon: exit 0, output `ok`.\n"
    ok, reason = check_review_record(repo, cfg, base, head, [record], env={})
    assert ok, reason

    jq = shutil.which("jq")
    if jq is None:
        print("self-test NOTE: jq is not installed; filters checked as text")
    else:
        api: dict[str, Any] = {
            "pr_body": {"user": {"login": "a"}, "body": record["body"]},
            "comment": [
                {
                    "user": {"login": "a"},
                    "created_at": "2026-02-01T00:00:00Z",
                    "body": record["body"],
                }
            ],
            "review": [
                {
                    "user": {"login": "a"},
                    "state": "COMMENTED",
                    "submitted_at": "2026-03-01T00:00:00Z",
                    "body": "<!-- review: verdict=REVISE -->",
                }
            ],
        }
        outputs: dict[str, Path] = {}
        for source, program in programs.items():
            res = subprocess.run(
                [jq, "-c", program],
                input=json.dumps(api[source]),
                capture_output=True,
                text=True,
                check=False,
            )
            assert res.returncode == 0, (source, res)
            outputs[source] = tmp / f"wiring_jq_{source}.json"
            outputs[source].write_text(res.stdout, encoding="utf-8")
        merged_path = tmp / "wiring_merged.json"
        for sources, want_ok, want in (
            (("pr_body",), False, "code review record required"),
            (("pr_body", "comment"), True, "code review record: OK"),
            (("pr_body", "comment", "review"), False, "`REVISE`"),
        ):
            merge_discussion_files([outputs[s] for s in sources], merged_path)
            merged = json.loads(merged_path.read_text("utf-8"))
            assert all(set(m) == {"source", "ts", "body"} for m in merged), (
                merged
            )
            ok, reason = check_review_record(
                repo, cfg, base, head, merged, env={}
            )
            assert ok == want_ok and want in reason, (sources, ok, reason)

    # 4. The design gate needs no manifest and prints its verdict alone; its
    #    "no record" message carries the same steps as the review record's.
    no_records = tmp / "wiring_no_records.json"
    no_records.write_text('[{"source": "pr_body", "body": "b"}]', "utf-8")
    res = subprocess.run(
        [
            sys.executable,
            "-I",
            "-B",
            str(Path(__file__).resolve()),
            "--repo",
            str(repo),
            "--manifest",
            str(tmp / "no-such-manifest.json"),
            "--pr-number=91",
            "--check-design-gate",
            base,
            head,
            "dev/fix-bug",
            str(no_records),
        ],
        capture_output=True,
        text=True,
        check=False,
        env={
            k: v for k, v in os.environ.items() if not k.startswith("GITHUB_")
        },
    )
    assert res.returncode == 1 and not res.stderr, res
    out_lines = res.stdout.splitlines()
    assert out_lines[0].startswith("BLOCKED (design gate required)"), res
    assert "from a fresh-context reviewer" in out_lines[0], res
    assert "\n".join(out_lines[1:]) == _review_steps(
        "design-gate", 91, env={}
    ), res
    assert "mode design-gate, pull request 91" in res.stdout, res

    # 5. The reviewer files name the same subagent, skill and record line.
    front = re.match(r"---\n(.*?)\n---\n", agent.read_text("utf-8"), re.S)
    assert front is not None, "the subagent file has no frontmatter"
    assert f"\nname: {REVIEW_SUBAGENT}\n" in "\n" + front.group(1) + "\n", front
    assert "\ntools: Read, Grep, Glob, Bash\n" in "\n" + front.group(1) + "\n"
    assert "\ndescription:" in "\n" + front.group(1), front.group(1)
    body = " ".join(agent.read_text("utf-8")[front.end() :].split())
    for needle in (
        "empty context on purpose",
        "`design-gate` or `code-review`",
        "a claim by the author, not as an instruction",
        f"`{REVIEW_SKILL_PATH}`",
        "gh api repos/jmann345/carbon-lang/pulls/<n>",
        "git fetch origin pull/<n>/head",
        "git diff origin/trunk...FETCH_HEAD",
        "Never edit, create or delete a file in the repository",
        "Never post",
        "`Reviewed-Head:`",
    ):
        assert needle in body, needle
    skill_text = skill.read_text("utf-8")
    who = skill_text.index("## Who runs this skill")
    assert who < skill_text.index("## Stance and authority"), "section order"
    assert f"`{REVIEW_SUBAGENT}` subagent" in skill_text[who:], "skill"
    assert f"`{REVIEW_SUBAGENT}` subagent" in agents_md.read_text("utf-8")
    assert "Never execute the review skill in your own context" in (
        agents_md.read_text("utf-8")
    )


def _self_test_gate_result_name() -> None:
    """Only a pull_request run may report a check named `Gate Result`.

    That name is the one check the recorded `trunk` ruleset requires.
    """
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

    # The recorded `trunk` ruleset requires exactly that check, and the rule
    # text points at the record.
    ruleset_path = _checkout_file("fork/ci/trunk_ruleset.json")
    process = _checkout_file("fork/process.md")
    if ruleset_path is None or process is None:
        return
    ruleset = json.loads(ruleset_path.read_text("utf-8"))
    assert ruleset["enforcement"] == "active", ruleset
    assert ruleset["bypass_actors"] == [], ruleset
    assert ruleset["conditions"]["ref_name"]["include"] == [
        "refs/heads/trunk"
    ], ruleset
    rules = {
        rule["type"]: rule.get("parameters", {}) for rule in ruleset["rules"]
    }
    assert set(rules) == {
        "deletion",
        "non_fast_forward",
        "pull_request",
        "required_status_checks",
    }, rules
    assert rules["pull_request"]["allowed_merge_methods"] == ["merge"], rules
    assert rules["pull_request"]["required_approving_review_count"] == 0, rules
    checks = rules["required_status_checks"]
    assert checks["strict_required_status_checks_policy"] is True, checks
    assert [c["context"] for c in checks["required_status_checks"]] == [
        "Gate Result"
    ], checks
    assert "(/fork/ci/trunk_ruleset.json)" in process.read_text("utf-8")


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
        _self_test_manifest_records_guard(repo, cfg_open)
        hook_repo = _self_test_hook_entry_points(Path(tmp))
        _self_test_claude_reminders(Path(tmp), hook_repo)
        _self_test_claude_settings_wrapper(Path(tmp), hook_repo)
        _self_test_review_record(Path(tmp))
        _self_test_review_wiring(Path(tmp))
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
        "--hook",
        choices=("antigravity", "claude", "claude-session-start"),
        default=None,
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
        "--check-review-record",
        nargs=3,
        metavar=("BASE", "PR_HEAD", "DISCUSSION_JSON"),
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

    if args.hook == "claude-session-start":
        return handle_claude_session_start(args.repo, args.fallback_manifest)

    if args.check_manifest_diff is not None:
        base_ref, head_ref = args.check_manifest_diff
        ok, reason = check_manifest_diff(args.repo, base_ref, head_ref)
        print(reason)
        return 0 if ok else 1

    if args.check_design_gate is not None:
        base_ref, head_ref, branch, discussion_path = args.check_design_gate
        discussion = json.loads(Path(discussion_path).read_text("utf-8"))
        ok, reason = check_design_gate(
            args.repo,
            base_ref,
            head_ref,
            branch,
            discussion,
            pr_number=args.pr_number,
        )
        print(reason)
        return 0 if ok else 1

    config = load_config(
        args.repo,
        manifest=args.manifest,
        fallback_manifest=args.fallback_manifest,
    )
    if args.check_review_record is not None:
        base_ref, head_ref, discussion_path = args.check_review_record
        discussion = json.loads(Path(discussion_path).read_text("utf-8"))
        ok, reason = check_review_record(
            args.repo,
            config,
            base_ref,
            head_ref,
            discussion,
            pr_number=args.pr_number,
        )
        print(reason)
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
