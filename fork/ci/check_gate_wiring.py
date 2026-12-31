#!/usr/bin/env -S uv run --script
"""Holds the merge gate's wiring to the one shape that is known to hold."""

__copyright__ = """
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
"""

# /// script
# requires-python = ">=3.12"
# dependencies = ["pyyaml==6.0.2"]
# ///

# The `trunk` ruleset (recorded in fork/ci/trunk_ruleset.json) requires one
# status check, `Gate Result`, reported by GitHub Actions. GitHub accepts a
# skipped check as passing, and it matches the check by its name and the app
# that reported it, not by workflow, job or pull request: any run on the same
# commit can supply it. So the name is the gate.
#
# The aggregator job of fork_ci.yaml is the one job that may report under that
# name. This script does not analyse that job: it generates it. The policy
# table below says which jobs the gate waits for and when one of them may be
# skipped, and the job in the workflow must be equal as parsed YAML, key for
# key and value for value with their types, to the job generated from the
# table (other YAML text for the same values passes). To change the gate,
# change the table, replace the job in the workflow with the output of
# `--print-aggregator`, and change the copy of the table that the tests hold.
# The step that classifies the diff, whose two outputs excuse a skipped job,
# and the checkout before it are fixed in the same way
# (`--print-classifier`).
#
# The script fails unless:
#
#   - the aggregator job is the generated job;
#   - the table names exactly the jobs of fork_ci.yaml that can run on a pull
#     request, none of them calls a reusable workflow, and none sets
#     `continue-on-error` in this file;
#   - the lint job, which classifies the diff, runs on the fixed runner, has
#     no key that changes how its steps run (`env`, `defaults`, `container`,
#     `strategy`, `services`), starts with the fixed checkout and the fixed
#     classifying step, and uses no action but the two pinned ones (an
#     action's `pre` hook runs before the job's first step); its two outputs
#     that excuse a skipped job are the classifying step's. That step takes
#     `HEAD^1` as the base revision, which holds only in the checkout a
#     pull_request run gets by default;
#   - no other job name in any workflow file holds the required name as
#     whole words, in any case and spacing (`Gate Result (lint)` does;
#     `Gate Results` and `Aggregate Result` do not), and no other job name of
#     fork_ci.yaml is an expression;
#   - fork_ci.yaml's token is read-only, no job changes that, and the workflow
#     sets no `defaults` or `env` for all jobs;
#   - fork_ci.yaml is triggered only by a manual dispatch and by pull requests
#     against `trunk`, for the four event types that include
#     `ready_for_review`, with no path filter: a run against another base
#     would put a `Gate Result` computed for that base on the same commit;
#   - the ruleset record requires exactly that check from GitHub Actions on an
#     up-to-date branch, with merge commits only and no bypass.
#
# The tests run the generated script with the shell and flags the runner uses
# for a `run` step without a `shell` key (`bash -e FILE`, read from the job
# log of run 47777230331), in an environment that holds only the step's
# variables, on every combination of job results and outputs for three
# events, against `policy_allows`. A runner sets many more variables; a
# second test holds the script to its fixed lines, none of which reads one.
#
# Measured on GitHub Actions on 2026-12-07: a job skipped by
# its `if` is reported with its name expression unevaluated, so a skipped
# aggregator does not report as `Gate Result`. The expression also names the
# cases of a draft and of a change outside of a batch, so the same holds if
# GitHub starts to evaluate it.
#
# This guards against weakening the gate by accident while editing the
# workflow. It is not a defence against an author who sets out to cheat: this
# file and the workflow can be edited in one pull request, and what keeps that
# honest is the oracle guard's trailer on both files and the review.
#
# Not covered:
#   - what the jobs the gate waits for do, beyond the first two steps of the
#     lint job (a job whose tests are removed still succeeds), and the steps
#     of the composite actions under .github/actions that they use, where a
#     `continue-on-error` is not seen;
#   - what the classifying step is given from outside this workflow file: the
#     runner image, what `actions/checkout` at the pinned commit does, and
#     the base revision's check_oracle_integrity.py, which computes the
#     classification;
#   - a job name built at run time, or a token with write access, in a
#     workflow file other than fork_ci.yaml (the fork keeps those workflows
#     disabled, except fork_ports.yaml, whose job names and permissions a
#     reviewer has to check; fork/ci/tracked_workflows.txt lists them);
#   - how GitHub reads YAML that PyYAML reads differently (duplicate keys,
#     for one);
#   - drift of the live ruleset. `--live FILE` compares the record with a
#     ruleset fetched from the API, which shows `bypass_actors` only to a
#     token with admin access; Fork CI does not run it.
#
# Usage:
#   uv run --script fork/ci/check_gate_wiring.py [--repo DIR]
#   uv run --script fork/ci/check_gate_wiring.py --print-aggregator
#   uv run --script fork/ci/check_gate_wiring.py --print-classifier
#   gh api repos/OWNER/REPO/rulesets/ID > live.json
#   uv run --script fork/ci/check_gate_wiring.py --live live.json

import argparse
import json
import re
import sys
import textwrap
from dataclasses import dataclass
from pathlib import Path
from typing import Any

import yaml  # ty: ignore[unresolved-import]

REQUIRED_CHECK = "Gate Result"
GATE_WORKFLOW = ".github/workflows/fork_ci.yaml"
AGGREGATOR = "gate-result"
RULESET_RECORD = "fork/ci/trunk_ruleset.json"
# The GitHub Actions app: the required check must come from a workflow run.
ACTIONS_INTEGRATION_ID = 15368


@dataclass(frozen=True)
class Excuse:
    """An output of the classifying step that excuses a skipped job."""

    # The output of the classifying step.
    step_output: str
    # The output of the classifier's job that carries it to the other jobs.
    job_output: str
    # The aggregator's variable for it.
    variable: str

    @property
    def key(self) -> tuple[str, str]:
        """Return the `(job, output)` under which the policy reads it."""
        return (CLASSIFIER_JOB, self.job_output)

    @property
    def expression(self) -> str:
        """Return what the job's output must be set to in the workflow."""
        step = CLASSIFIER_STEP["id"]
        return f"${{{{ steps.{step}.outputs.{self.step_output} }}}}"


@dataclass(frozen=True)
class GateJob:
    """One job the gate waits for."""

    # The aggregator's variable for the job's result.
    result_var: str
    # On a pull request the job may be skipped when this output is exactly
    # "false". Without one, it must succeed.
    skip_excuse: Excuse | None = None
    # The job never runs on a manual dispatch, where a skip is expected.
    pull_request_only: bool = False


# The gate's policy: every job of fork_ci.yaml that can run on a pull request,
# in the order the aggregator reports them.
GATE_JOBS: dict[str, GateJob] = {
    "lint": GateJob("LINT_RESULT"),
    "toolchain-gate": GateJob(
        "TOOLCHAIN_GATE_RESULT", Excuse("code", "has_code", "HAS_CODE")
    ),
    "tidy": GateJob(
        "TIDY_RESULT",
        Excuse("cpp", "has_cpp", "HAS_CPP"),
        pull_request_only=True,
    ),
}

# The job that classifies the diff, and the keys it may have. None of them
# changes how a step runs; `env`, `defaults`, `container`, `strategy` and
# `services` would.
CLASSIFIER_JOB = "lint"
CLASSIFIER_JOB_KEYS = frozenset(
    {"name", "if", "runs-on", "timeout-minutes", "outputs", "steps"}
)
CLASSIFIER_RUNS_ON = "ubuntu-22.04"
# The job's first step. The classifying step takes `HEAD^1` as the base
# revision. That is the base only in the checkout a pull_request run gets by
# default, the merge of the head into the base: with `ref` set to the head,
# `HEAD^1` is the branch's previous commit, and a last commit that touches
# only documentation would classify the whole pull request as documentation.
CHECKOUT_STEP: dict[str, Any] = {
    "name": "Checkout",
    "uses": "actions/checkout@de0fac2e4500dabe0009e67214ff5f5447ce83dd",
    "with": {"fetch-depth": 0, "persist-credentials": False},
}
CHECKOUT_TAG = "v6.0.2"
# The actions the job may use, in any step. An action can declare a `pre`
# hook, which the runner runs before the job's first step and which can
# change `PATH` or the environment of the two fixed steps. Neither of these
# has one: the lint job of run 47805755198 lists no `Pre` step.
CLASSIFIER_JOB_ACTIONS = frozenset(
    {
        CHECKOUT_STEP["uses"],
        "astral-sh/setup-uv@08807647e7069bb48b6ef5acd8ec9567f424441b",
    }
)
# The job's second step, which classifies the diff with the base revision's
# copy of the oracle guard when the base has one. Every key of it is fixed.
CLASSIFIER_STEP: dict[str, str] = {
    "name": "Classify PR changes (default-on code gate + clangd-tidy list)",
    "id": "changes",
    "if": "github.event_name == 'pull_request'",
    "run": (
        "set -euo pipefail\n"
        'BASE="$(git rev-parse HEAD^1)"\n'
        'GUARD="fork/ci/check_oracle_integrity.py"\n'
        'if git cat-file -e "$BASE:fork/ci/check_oracle_integrity.py" '
        "2>/dev/null; then\n"
        '  git show "$BASE:fork/ci/check_oracle_integrity.py" \\\n'
        '    > "$RUNNER_TEMP/base_guard.py"\n'
        '  GUARD="$RUNNER_TEMP/base_guard.py"\n'
        "fi\n"
        'python3 -B "$GUARD" \\\n'
        '  --classify-changes "$BASE" HEAD \\\n'
        '  --github-output "$GITHUB_OUTPUT"\n'
    ),
}

OTHER_NAME = "Fork CI Summary (not the merge gate)"
# The pull requests that the gate runs for. A change of code lands in a batch
# (fork/process.md, step 7), so the full suite runs for the batch alone. For
# another pull request with code, the aggregator is skipped, and the required
# check stays missing.
GATED_PULL_REQUEST = (
    "github.event_name == 'pull_request' && "
    "github.event.pull_request.draft == false && "
    "(startsWith(github.head_ref, 'dev/batch-') || "
    "needs.lint.outputs.has_code == 'false')"
)
AGGREGATOR_NAME = (
    f"${{{{ {GATED_PULL_REQUEST} && '{REQUIRED_CHECK}' || '{OTHER_NAME}' }}}}"
)
AGGREGATOR_IF = (
    "always() && ((github.event_name == 'workflow_dispatch' && "
    f"inputs.mode == 'gate') || ({GATED_PULL_REQUEST}))"
)
AGGREGATOR_RUNS_ON = "ubuntu-22.04"
AGGREGATOR_TIMEOUT_MINUTES = 5
AGGREGATOR_STEP_NAME = "Evaluate required gate jobs"
# A job with this condition never runs on a pull request, nor in a manual
# `gate` run. GitHub compares strings without case, so `'Gate'` is `gate`.
DISPATCH_ONLY_IF_RE = re.compile(
    r"github\.event_name == 'workflow_dispatch' && inputs\.mode == "
    r"'(?!(?i:gate)')[\w-]+'"
)
TRIGGERS = frozenset({"pull_request", "workflow_dispatch"})
PULL_REQUEST_BRANCHES = ["trunk"]
PULL_REQUEST_TYPES = frozenset(
    {"opened", "synchronize", "reopened", "ready_for_review"}
)
READ_ONLY_ACCESS = frozenset({"read", "none"})
WORKFLOW_SUFFIXES = (".yml", ".yaml")

# The fields of a ruleset that the record holds.
RULESET_FIELDS = (
    "name",
    "target",
    "enforcement",
    "conditions",
    "bypass_actors",
    "rules",
)


def policy_allows(
    results: dict[str, str], outputs: dict[tuple[str, str], str], event: str
) -> bool:
    """Return whether the gate's policy passes these job results."""
    for job_id, job in GATE_JOBS.items():
        result = results.get(job_id, "")
        if result == "success":
            continue
        if result != "skipped":
            return False
        if event == "pull_request":
            excuse = job.skip_excuse
            if excuse is None or outputs.get(excuse.key, "") != "false":
                return False
        elif not (event == "workflow_dispatch" and job.pull_request_only):
            return False
    return True


def excuses() -> list[Excuse]:
    """Return the excuses of the table, each once, in the table's order."""
    found: list[Excuse] = []
    for job in GATE_JOBS.values():
        if job.skip_excuse is not None and job.skip_excuse not in found:
            found.append(job.skip_excuse)
    return found


def aggregator_env() -> dict[str, str]:
    """Return the generated `env` of the aggregator's step."""
    env = {"EVENT_NAME": "${{ github.event_name }}"}
    for job_id, job in GATE_JOBS.items():
        env[job.result_var] = f"${{{{ needs.{job_id}.result }}}}"
    for excuse in excuses():
        env[excuse.variable] = (
            f"${{{{ needs.{CLASSIFIER_JOB}.outputs.{excuse.job_output} }}}}"
        )
    return env


def aggregator_script() -> str:
    """Return the generated script of the aggregator's step.

    It names no variable but those of `aggregator_env`. Variables that change
    how bash itself starts (`BASH_ENV`, `SHELLOPTS`) are kept out by the
    checks that allow no `env` above the step and no other key on it.
    """
    lines = [
        "# Generated by fork/ci/check_gate_wiring.py --print-aggregator from",
        "# its policy table. Do not edit: change the table and regenerate.",
        "set -euo pipefail",
        "# require JOB RESULT EXCUSE PULL_REQUEST_ONLY: the job must have",
        "# succeeded. It may be skipped on a pull request when EXCUSE, the",
        '# lint job\'s classification of the diff, is "false", and on a',
        '# manual dispatch when PULL_REQUEST_ONLY is "yes".',
        "require() {",
        '  echo "$1=$2"',
        '  if [ "$2" = success ]; then',
        "    return 0",
        "  fi",
        '  if [ "$2" = skipped ]; then',
        '    if [ "$EVENT_NAME" = pull_request ] && [ "$3" = false ]; then',
        "      return 0",
        "    fi",
        '    if [ "$EVENT_NAME" = workflow_dispatch ] && [ "$4" = yes ]; then',
        "      return 0",
        "    fi",
        "  fi",
        '  echo "::error::$1 job did not succeed ($2)"',
        "  exit 1",
        "}",
        'echo "event=$EVENT_NAME"',
    ]
    for job_id, job in GATE_JOBS.items():
        excuse = (
            f'"${job.skip_excuse.variable}"' if job.skip_excuse else "no-excuse"
        )
        only = "yes" if job.pull_request_only else "no"
        lines.append(f'require {job_id} "${job.result_var}" {excuse} {only}')
    return "\n".join(lines) + "\n"


def canonical_aggregator() -> dict[str, Any]:
    """Return the aggregator job as the parsed workflow must hold it."""
    return {
        "name": AGGREGATOR_NAME,
        "needs": list(GATE_JOBS),
        "if": AGGREGATOR_IF,
        "runs-on": AGGREGATOR_RUNS_ON,
        "timeout-minutes": AGGREGATOR_TIMEOUT_MINUTES,
        "steps": [
            {
                "name": AGGREGATOR_STEP_NAME,
                "env": aggregator_env(),
                "run": aggregator_script(),
            }
        ],
    }


def _folded(key: str, text: str, indent: str) -> list[str]:
    """Return `key: >-` and the text folded at spaces, as YAML lines."""
    body = textwrap.wrap(
        text, width=80 - len(indent) - 2, break_long_words=False
    )
    return [f"{indent}{key}: >-"] + [f"{indent}  {line}" for line in body]


def _block(key: str, text: str, indent: str) -> list[str]:
    """Return `key: |` and the text as a literal block, as YAML lines."""
    return [f"{indent}{key}: |"] + [
        f"{indent}  {line}" for line in text.splitlines()
    ]


def print_aggregator() -> str:
    """Return the generated job as it is written in the workflow file."""
    job = canonical_aggregator()
    step = job["steps"][0]
    out = [f"  {AGGREGATOR}:"]
    out += _folded("name", job["name"], "    ")
    out.append(f"    needs: [{', '.join(job['needs'])}]")
    out += _folded("if", job["if"], "    ")
    out.append(f"    runs-on: {job['runs-on']}")
    out.append(f"    timeout-minutes: {job['timeout-minutes']}")
    out.append("    steps:")
    out.append(f"      - name: {step['name']}")
    out.append("        env:")
    out += [f"          {var}: {value}" for var, value in step["env"].items()]
    out += _block("run", step["run"], "        ")
    return "\n".join(out) + "\n"


def print_classifier() -> str:
    """Return the two fixed steps as they are written in the workflow."""
    checkout = CHECKOUT_STEP
    out = [
        f"      - name: {checkout['name']}",
        f"        uses: {checkout['uses']} # {CHECKOUT_TAG}",
        "        with:",
    ]
    out += [
        f"          {key}: {json.dumps(value)}"
        for key, value in checkout["with"].items()
    ]
    step = CLASSIFIER_STEP
    out += [
        "",
        f"      - name: {step['name']}",
        f"        id: {step['id']}",
        f"        if: {step['if']}",
    ]
    out += _block("run", step["run"], "        ")
    return "\n".join(out) + "\n"


def _triggers(workflow: dict[Any, Any]) -> dict[str, Any]:
    """Return the `on:` mapping (YAML 1.1 reads the key `on` as true)."""
    raw = workflow.get("on", workflow.get(True))
    if isinstance(raw, str):
        return {raw: None}
    if isinstance(raw, list):
        return {name: None for name in raw}
    return raw if isinstance(raw, dict) else {}


def _masks_failure(job: dict[str, Any]) -> bool:
    if "continue-on-error" in job:
        return True
    return any(
        isinstance(step, dict) and "continue-on-error" in step
        for step in job.get("steps") or []
    )


def _identical(left: Any, right: Any) -> bool:
    """Return whether two parsed YAML values are equal, types included.

    In Python `0 == False` and `5 == 5.0`; a runner is given different
    values for them.
    """
    if type(left) is not type(right):
        return False
    if isinstance(left, dict):
        return left.keys() == right.keys() and all(
            _identical(value, right[key]) for key, value in left.items()
        )
    if isinstance(left, list):
        return len(left) == len(right) and all(
            _identical(a, b) for a, b in zip(left, right)
        )
    return left == right


def _comparable(text: str) -> str:
    """Return text with one spacing and one case, to compare names loosely."""
    return " ".join(text.split()).casefold()


def check_aggregator(job: dict[str, Any]) -> list[str]:
    """Return how the aggregator job differs from the generated one."""
    want = canonical_aggregator()
    errors: list[str] = []
    for key in sorted(set(job) | set(want), key=str):
        if key == "steps":
            continue
        if key not in want:
            errors.append(f"[aggregator] unexpected key `{key}`")
        elif not _identical(job.get(key), want[key]):
            tag = key if key in ("name", "if", "needs") else "aggregator"
            errors.append(
                f"[{tag}] `{key}` must be exactly {want[key]!r}; it is "
                f"{job.get(key)!r}"
            )
    steps = job.get("steps")
    step = want["steps"][0]
    if (
        not isinstance(steps, list)
        or len(steps) != 1
        or not isinstance(steps[0], dict)
    ):
        errors.append("[script] the aggregator must be exactly one step")
        return errors
    for key in sorted(set(steps[0]) | set(step), key=str):
        if key not in step:
            errors.append(f"[script] unexpected key `{key}` on the step")
        elif not _identical(steps[0].get(key), step[key]):
            errors.append(
                f"[script] the step's `{key}` differs from the generated "
                "one; paste the output of `check_gate_wiring.py "
                "--print-aggregator`"
            )
    return errors


def check_classifier(jobs: dict[str, dict[str, Any]]) -> list[str]:
    """Return what is wrong with the job that classifies the diff."""
    errors: list[str] = []
    job = jobs.get(CLASSIFIER_JOB) or {}
    for key in sorted(set(map(str, job)) - CLASSIFIER_JOB_KEYS):
        errors.append(
            f"[classifier] job `{CLASSIFIER_JOB}` sets `{key}`: the job that "
            "classifies the diff may have only the keys "
            f"{sorted(CLASSIFIER_JOB_KEYS)}, none of which changes how a "
            "step runs"
        )
    if not _identical(job.get("runs-on"), CLASSIFIER_RUNS_ON):
        errors.append(
            f"[classifier] job `{CLASSIFIER_JOB}` must run on "
            f"`{CLASSIFIER_RUNS_ON}`; it has {job.get('runs-on')!r}"
        )
    steps = job.get("steps")
    if not isinstance(steps, list):
        steps = []
    if not _identical(steps[:2], [CHECKOUT_STEP, CLASSIFIER_STEP]):
        errors.append(
            f"[classifier] job `{CLASSIFIER_JOB}` must start with the fixed "
            "checkout and the fixed classifying step, in that order (the "
            "step reads `HEAD^1` as the base revision); paste the output of "
            "`check_gate_wiring.py --print-classifier`"
        )
    with_id = [
        step
        for step in steps
        if isinstance(step, dict) and step.get("id") == CLASSIFIER_STEP["id"]
    ]
    if len(with_id) != 1:
        errors.append(
            f"[classifier] job `{CLASSIFIER_JOB}` must have exactly one step "
            f"with the id `{CLASSIFIER_STEP['id']}`; it has {len(with_id)}"
        )
    for step in steps:
        if not isinstance(step, dict) or "uses" not in step:
            continue
        uses = step["uses"]
        if not isinstance(uses, str) or uses not in CLASSIFIER_JOB_ACTIONS:
            errors.append(
                f"[classifier] job `{CLASSIFIER_JOB}` uses the action "
                f"{uses!r}: an action's `pre` hook runs before the job's "
                "first step, so the job may use only "
                f"{sorted(CLASSIFIER_JOB_ACTIONS)}"
            )
    outputs = job.get("outputs") or {}
    for excuse in excuses():
        if outputs.get(excuse.job_output) != excuse.expression:
            errors.append(
                f"[outputs] output `{excuse.job_output}` of job "
                f"`{CLASSIFIER_JOB}` must be `{excuse.expression}`: it "
                "excuses a skipped job; it is "
                f"{outputs.get(excuse.job_output)!r}"
            )
    return errors


def check_triggers(gate: dict[Any, Any]) -> list[str]:
    """Return what is wrong with the events that start the workflow."""
    errors: list[str] = []
    triggers = _triggers(gate)
    if set(triggers) != TRIGGERS:
        errors.append(
            f"[triggers] {GATE_WORKFLOW} must be triggered by exactly "
            f"{sorted(TRIGGERS)}; it has {sorted(map(str, triggers))}"
        )
    pull_request = triggers.get("pull_request")
    if not isinstance(pull_request, dict):
        pull_request = {}
    extra = sorted(set(pull_request) - {"branches", "types"})
    if extra:
        errors.append(
            f"[triggers] `pull_request` may have only `branches` and "
            f"`types`; it also has {extra}"
        )
    if pull_request.get("branches") != PULL_REQUEST_BRANCHES:
        errors.append(
            f"[triggers] `pull_request.branches` must be exactly "
            f"{PULL_REQUEST_BRANCHES}: a run against another base would put "
            f"its `{REQUIRED_CHECK}` on the same commit; it is "
            f"{pull_request.get('branches')!r}"
        )
    types = pull_request.get("types")
    if not isinstance(types, list) or set(types) != PULL_REQUEST_TYPES:
        errors.append(
            "[triggers] `pull_request.types` must be exactly "
            f"{sorted(PULL_REQUEST_TYPES)} (without `ready_for_review` no "
            f"run follows `gh pr ready`); it is {types!r}"
        )
    return errors


def check_workflows(workflows: dict[str, dict[str, Any]]) -> list[str]:
    """Return what is wrong with the workflow files (path -> parsed YAML)."""
    errors: list[str] = []
    gate = workflows.get(GATE_WORKFLOW)
    if gate is None:
        return [f"[workflow] {GATE_WORKFLOW} is missing"]

    # No job but the aggregator may carry the required name. A job without a
    # `name` reports under its id, which cannot hold a space. The name is
    # looked for as whole words, in any case and spacing: a letter, a digit
    # or an underscore next to it, of any script, makes it another word. That
    # finds a copy of the aggregator's name expression, and it leaves alone a
    # job that an upstream workflow might name `Aggregate Result`.
    required = re.compile(
        rf"(?<!\w){re.escape(_comparable(REQUIRED_CHECK))}(?!\w)"
    )
    for path, workflow in sorted(workflows.items()):
        for job_id, job in (workflow.get("jobs") or {}).items():
            if (path, job_id) == (GATE_WORKFLOW, AGGREGATOR):
                continue
            name = str((job or {}).get("name", ""))
            if required.search(_comparable(name)):
                errors.append(
                    f"[other-job] job `{job_id}` of {path} is named `{name}`: "
                    f"only `{AGGREGATOR}` of {GATE_WORKFLOW} may report as "
                    f"`{REQUIRED_CHECK}`"
                )
            elif path == GATE_WORKFLOW and "${{" in name:
                errors.append(
                    f"[other-job] the name of job `{job_id}` is an "
                    "expression: only the aggregator's name may be built at "
                    "run time"
                )

    # No step may be able to create a check: the token stays read-only.
    permissions = gate.get("permissions")
    if not isinstance(permissions, dict) or any(
        access not in READ_ONLY_ACCESS for access in permissions.values()
    ):
        errors.append(
            f"[permissions] {GATE_WORKFLOW} must set `permissions` to a "
            f"mapping of read-only scopes; it has {permissions!r}"
        )
    for job_id, job in (gate.get("jobs") or {}).items():
        if "permissions" in (job or {}):
            errors.append(
                f"[permissions] job `{job_id}` sets its own `permissions`"
            )
    # Nothing above the aggregator's step may change how its script runs.
    for key in ("defaults", "env"):
        if key in gate:
            errors.append(
                f"[script] {GATE_WORKFLOW} sets `{key}` for every job, which "
                "would change how the aggregator's script runs"
            )
    errors.extend(check_triggers(gate))

    jobs: dict[str, dict[str, Any]] = gate.get("jobs") or {}
    # PyYAML reads a job id such as `off` as a boolean; GitHub does not.
    can_run_on_pull_request = sorted(
        str(job_id)
        for job_id, other in jobs.items()
        if job_id != AGGREGATOR
        and DISPATCH_ONLY_IF_RE.fullmatch(str((other or {}).get("if", "")))
        is None
    )
    if can_run_on_pull_request != sorted(GATE_JOBS):
        errors.append(
            f"[needs] the policy table names {sorted(GATE_JOBS)}, and the "
            "jobs that can run on a pull request are "
            f"{can_run_on_pull_request}: every such job belongs in "
            "`GATE_JOBS`"
        )
    for job_id in sorted(set(GATE_JOBS) & set(jobs)):
        job = jobs[job_id] or {}
        if _masks_failure(job):
            errors.append(
                f"[masking] job `{job_id}` sets `continue-on-error`, which "
                "hides a failure from the aggregator"
            )
        if "uses" in job:
            errors.append(
                f"[masking] job `{job_id}` calls a reusable workflow: a job "
                "the gate waits for must have its steps in this file, where "
                "`continue-on-error` can be seen"
            )
    errors.extend(check_classifier(jobs))

    job = jobs.get(AGGREGATOR)
    if job is None:
        return errors + [f"[workflow] job `{AGGREGATOR}` is missing"]
    if _masks_failure(job):
        errors.append(f"[masking] job `{AGGREGATOR}` sets `continue-on-error`")
    return errors + check_aggregator(job)


def check_ruleset(ruleset: dict[str, Any]) -> list[str]:
    """Return what is wrong with the ruleset record."""
    errors: list[str] = []

    def need(ok: bool, what: str) -> None:
        if not ok:
            errors.append(f"[ruleset] {what}")

    need(ruleset.get("target") == "branch", "target must be `branch`")
    need(ruleset.get("enforcement") == "active", "enforcement must be `active`")
    need(ruleset.get("bypass_actors") == [], "bypass_actors must be empty")
    ref_name = ruleset.get("conditions", {}).get("ref_name", {})
    need(
        ref_name.get("include") == ["refs/heads/trunk"]
        and not ref_name.get("exclude"),
        "the ruleset must apply to refs/heads/trunk and nothing else",
    )
    rules = {
        rule.get("type"): rule.get("parameters", {})
        for rule in ruleset.get("rules", [])
    }
    for rule_type in ("deletion", "non_fast_forward"):
        need(rule_type in rules, f"rule `{rule_type}` is missing")
    pull_request = rules.get("pull_request")
    if pull_request is None:
        need(False, "rule `pull_request` is missing")
    else:
        need(
            pull_request.get("allowed_merge_methods") == ["merge"],
            "merge commits must be the only allowed merge method",
        )
    checks = rules.get("required_status_checks")
    if checks is None:
        need(False, "rule `required_status_checks` is missing")
    else:
        need(
            checks.get("required_status_checks")
            == [
                {
                    "context": REQUIRED_CHECK,
                    "integration_id": ACTIONS_INTEGRATION_ID,
                }
            ],
            f"the one required check must be `{REQUIRED_CHECK}` from GitHub "
            "Actions",
        )
        need(
            checks.get("strict_required_status_checks_policy") is True,
            "the branch must be required to be up to date with trunk",
        )
    return errors


def compare_with_live(
    record: dict[str, Any], live: dict[str, Any]
) -> list[str]:
    """Return the fields in which the record and a fetched ruleset differ."""

    def canonical(field: str, value: Any) -> str:
        if field == "rules" and isinstance(value, list):
            value = sorted(value, key=lambda rule: str(rule.get("type")))
        return json.dumps(value, sort_keys=True)

    errors: list[str] = []
    for field in RULESET_FIELDS:
        if field not in live:
            # Only a token with admin access is shown `bypass_actors`.
            errors.append(
                f"[live] the fetched ruleset has no `{field}`: fetch it with "
                "a token that can read the whole ruleset"
            )
        elif canonical(field, record.get(field)) != canonical(
            field, live[field]
        ):
            errors.append(
                f"[live] `{field}` differs: the record has "
                f"{canonical(field, record.get(field))} and the live ruleset "
                f"has {canonical(field, live[field])}"
            )
    return errors


def load_workflows(repo: Path) -> dict[str, dict[str, Any]]:
    """Parse every workflow file of the checkout."""
    workflows: dict[str, dict[str, Any]] = {}
    directory = repo / ".github" / "workflows"
    for path in sorted(directory.iterdir()):
        # The name is compared: `Path(".yml").suffix` is empty.
        if path.is_file() and path.name.lower().endswith(WORKFLOW_SUFFIXES):
            loaded = yaml.safe_load(path.read_text("utf-8"))
            workflows[path.relative_to(repo).as_posix()] = loaded or {}
    return workflows


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--repo", type=Path, default=Path(__file__).resolve().parents[2]
    )
    parser.add_argument(
        "--print-aggregator",
        action="store_true",
        help="print the generated aggregator job and exit",
    )
    parser.add_argument(
        "--print-classifier",
        action="store_true",
        help="print the two fixed steps of the lint job and exit",
    )
    parser.add_argument(
        "--live",
        type=Path,
        metavar="FILE",
        help="also compare the record with a ruleset fetched from the API",
    )
    args = parser.parse_args()
    if args.print_aggregator or args.print_classifier:
        if args.print_aggregator:
            sys.stdout.write(print_aggregator())
        if args.print_classifier:
            sys.stdout.write(print_classifier())
        return 0
    workflows = load_workflows(args.repo)
    errors = check_workflows(workflows)
    record_path = args.repo / RULESET_RECORD
    if record_path.is_file():
        record = json.loads(record_path.read_text("utf-8"))
        errors.extend(check_ruleset(record))
        if args.live is not None:
            live = json.loads(args.live.read_text("utf-8"))
            errors.extend(compare_with_live(record, live))
    else:
        errors.append(f"[ruleset] {RULESET_RECORD} is missing")
    for error in errors:
        print(f"check_gate_wiring: {error}", file=sys.stderr)
    if errors:
        return 1
    print(
        f"check_gate_wiring: OK ({GATE_WORKFLOW} holds the generated "
        "aggregator job, the fixed checkout and classifying step, the fixed "
        "triggers and a read-only token; no other job name in the "
        f"{len(workflows)} workflow files holds `{REQUIRED_CHECK}` as whole "
        "words; the ruleset record requires that check"
        + ("; the record matches the live ruleset" if args.live else "")
        + ")"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
