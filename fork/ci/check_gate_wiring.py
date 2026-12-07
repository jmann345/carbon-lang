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
# status check, `Gate Result`. GitHub accepts a skipped check as passing, and
# it matches the check by name alone, so the name is the gate. This script
# reads every workflow file and the ruleset record and fails unless:
#
#   - the only job that can report under that name is the aggregator of
#     fork_ci.yaml, and only in a pull_request run of a non-draft pull request;
#   - that job runs whenever such a run exists, waits for every job that can
#     run on a pull request, and no job it waits for can mask a failure;
#   - its script, run here with each combination of job results, passes only
#     for the combinations the policy below allows;
#   - the ruleset record requires exactly that check, with no bypass.
#
# Measured on GitHub Actions (2026-12-07, pull request #94): a job skipped by
# its `if` is reported with its name expression unevaluated, so a skipped
# aggregator does not report as `Gate Result`. The expression also names the
# draft case, so the same holds if GitHub starts to evaluate it.
#
# Not covered: a job whose name is built at run time (a matrix or `format()`),
# and the live ruleset itself, which only the repository owner can read in
# full.
#
# Usage: uv run --script fork/ci/check_gate_wiring.py [--repo DIR]

import argparse
import json
import re
import subprocess
import sys
from pathlib import Path
from typing import Any

import yaml  # ty: ignore[unresolved-import]

REQUIRED_CHECK = "Gate Result"
GATE_WORKFLOW = ".github/workflows/fork_ci.yaml"
AGGREGATOR = "gate-result"
RULESET_RECORD = "fork/ci/trunk_ruleset.json"
# The GitHub Actions app: the required check must come from a workflow run.
ACTIONS_INTEGRATION_ID = 15368

NAME_RE = re.compile(
    r"\$\{\{ github\.event_name == 'pull_request' && "
    r"github\.event\.pull_request\.draft == false && "
    r"'" + re.escape(REQUIRED_CHECK) + r"' \|\| '([^']+)' \}\}"
)
AGGREGATOR_IF = (
    "always() && ((github.event_name == 'workflow_dispatch' && "
    "inputs.mode == 'gate') || (github.event_name == 'pull_request' && "
    "github.event.pull_request.draft == false))"
)
# A job with this condition never runs on a pull request.
DISPATCH_ONLY_IF_RE = re.compile(
    r"github\.event_name == 'workflow_dispatch' && inputs\.mode == '(?!gate')"
    r"[\w-]+'"
)
REQUIRED_PR_TYPES = frozenset(
    {"opened", "synchronize", "reopened", "ready_for_review"}
)

# The gate's policy. Every job the aggregator waits for must succeed, except
# that a job listed here may be skipped when the named output of another job
# is exactly "false" (the diff has no code, or no C++ file).
SKIP_ALLOWED_WHEN: dict[str, tuple[str, str]] = {
    "toolchain-gate": ("lint", "has_code"),
    "tidy": ("lint", "has_cpp"),
}

RESULT_ENV_RE = re.compile(r"\$\{\{ needs\.([\w-]+)\.result \}\}")
OUTPUT_ENV_RE = re.compile(r"\$\{\{ needs\.([\w-]+)\.outputs\.(\w+) \}\}")
EVENT_ENV = "${{ github.event_name }}"


def _flat(value: Any) -> str:
    """Return a scalar as one line with single spaces."""
    return " ".join(str(value).split())


def _triggers(workflow: dict[Any, Any]) -> dict[str, Any]:
    """Return the `on:` mapping (YAML 1.1 reads the key `on` as true)."""
    raw = workflow.get("on", workflow.get(True))
    if isinstance(raw, str):
        return {raw: None}
    if isinstance(raw, list):
        return {name: None for name in raw}
    return raw if isinstance(raw, dict) else {}


def _needs(job: dict[str, Any]) -> list[str]:
    raw = job.get("needs", [])
    return [raw] if isinstance(raw, str) else list(raw)


def _masks_failure(job: dict[str, Any]) -> bool:
    if "continue-on-error" in job:
        return True
    return any(
        isinstance(step, dict) and "continue-on-error" in step
        for step in job.get("steps", [])
    )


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


def _script_cases(
    needs: list[str],
) -> list[tuple[str, dict[str, str], dict[tuple[str, str], str], bool]]:
    """Return (label, job results, job outputs, must pass) for the policy."""
    all_ok = {job: "success" for job in needs}
    flags = {flag: "true" for flag in SKIP_ALLOWED_WHEN.values()}
    cases = [("every job succeeds", all_ok, flags, True)]
    for job in needs:
        for bad in ("failure", "cancelled", ""):
            label = f"{job} is `{bad}`" if bad else f"{job} has no result"
            cases.append((label, {**all_ok, job: bad}, flags, False))
        skipped = {**all_ok, job: "skipped"}
        cases.append((f"{job} is skipped", skipped, flags, False))
        flag = SKIP_ALLOWED_WHEN.get(job)
        if flag is not None:
            name = flag[1]
            cases.append(
                (
                    f"{job} is skipped and {name} is false",
                    skipped,
                    {**flags, flag: "false"},
                    True,
                )
            )
            cases.append(
                (
                    f"{job} is skipped and {name} is empty",
                    skipped,
                    {**flags, flag: ""},
                    False,
                )
            )
    return cases


def check_aggregator_script(job: dict[str, Any], needs: list[str]) -> list[str]:
    """Run the aggregator's script against the policy; return the failures."""
    steps = [s for s in job.get("steps", []) if isinstance(s, dict)]
    if len(steps) != 1 or "run" not in steps[0] or "uses" in steps[0]:
        return ["[script] the aggregator must be exactly one `run` step"]
    step = steps[0]
    if step.get("shell", "bash") != "bash" or "if" in step:
        return ["[script] the aggregator's step must run in bash, with no `if`"]

    result_vars: dict[str, str] = {}
    output_vars: dict[tuple[str, str], str] = {}
    event_vars: list[str] = []
    errors: list[str] = []
    for var, raw in (step.get("env") or {}).items():
        value = _flat(raw)
        result = RESULT_ENV_RE.fullmatch(value)
        output = OUTPUT_ENV_RE.fullmatch(value)
        if result is not None:
            result_vars[result.group(1)] = var
        elif output is not None:
            output_vars[(output.group(1), output.group(2))] = var
        elif value == EVENT_ENV:
            event_vars.append(var)
        else:
            errors.append(
                f"[env] `{var}` is `{value}`: the aggregator may read only "
                "job results, job outputs and the event name"
            )
    for needed in needs:
        if needed not in result_vars:
            errors.append(
                f"[env] the result of `{needed}` does not reach the "
                "aggregator's step"
            )
    for flag in SKIP_ALLOWED_WHEN.values():
        if flag not in output_vars:
            errors.append(
                f"[env] the output `{flag[1]}` of `{flag[0]}` does not reach "
                "the aggregator's step"
            )
    if errors:
        return errors

    for label, results, outputs, must_pass in _script_cases(needs):
        env = {"PATH": "/usr/bin:/bin"}
        env.update({var: "pull_request" for var in event_vars})
        env.update(
            {var: results.get(job, "") for job, var in result_vars.items()}
        )
        env.update(
            {var: outputs.get(key, "") for key, var in output_vars.items()}
        )
        try:
            done = subprocess.run(
                ["bash", "-c", step["run"]],
                env=env,
                capture_output=True,
                text=True,
                timeout=30,
                check=False,
            )
        except subprocess.TimeoutExpired:
            errors.append(f"[script] timed out when {label}")
            continue
        if (done.returncode == 0) != must_pass:
            want = "pass" if must_pass else "fail"
            errors.append(
                f"[script] the aggregator must {want} when {label}, and it "
                f"exited {done.returncode}"
            )
    return errors


def check_workflows(workflows: dict[str, dict[str, Any]]) -> list[str]:
    """Return what is wrong with the workflow files (path -> parsed YAML)."""
    errors: list[str] = []
    gate = workflows.get(GATE_WORKFLOW)
    if gate is None:
        return [f"[workflow] {GATE_WORKFLOW} is missing"]

    # No job but the aggregator may carry the required name.
    for path, workflow in sorted(workflows.items()):
        for job_id, job in (workflow.get("jobs") or {}).items():
            if (path, job_id) == (GATE_WORKFLOW, AGGREGATOR):
                continue
            name = _flat((job or {}).get("name", job_id))
            if REQUIRED_CHECK in name:
                errors.append(
                    f"[other-job] job `{job_id}` of {path} is named `{name}`: "
                    f"only `{AGGREGATOR}` of {GATE_WORKFLOW} may report as "
                    f"`{REQUIRED_CHECK}`"
                )

    triggers = _triggers(gate)
    if "pull_request_target" in triggers:
        errors.append("[triggers] `pull_request_target` must not be used")
    pull_request = triggers.get("pull_request") or {}
    missing = REQUIRED_PR_TYPES - set(pull_request.get("types") or [])
    if missing:
        errors.append(
            "[triggers] `pull_request` must list the types "
            f"{sorted(REQUIRED_PR_TYPES)}; missing {sorted(missing)} (without "
            "`ready_for_review` no run follows `gh pr ready`)"
        )

    jobs: dict[str, dict[str, Any]] = gate.get("jobs") or {}
    job = jobs.get(AGGREGATOR)
    if job is None:
        return errors + [f"[workflow] job `{AGGREGATOR}` is missing"]

    name = _flat(job.get("name", AGGREGATOR))
    match = NAME_RE.fullmatch(name)
    if match is None:
        errors.append(
            f"[name] the aggregator's name is `{name}`. It must be the "
            f"expression that yields `{REQUIRED_CHECK}` only in a "
            "pull_request run of a non-draft pull request: "
            "${{ github.event_name == 'pull_request' && "
            "github.event.pull_request.draft == false && "
            f"'{REQUIRED_CHECK}' || '<another name>' }}}}"
        )
    elif REQUIRED_CHECK in match.group(1):
        errors.append(
            f"[name] the aggregator's other name `{match.group(1)}` must not "
            f"contain `{REQUIRED_CHECK}`"
        )

    if _flat(job.get("if", "")) != AGGREGATOR_IF:
        errors.append(
            f"[if] the aggregator's `if` must be `{AGGREGATOR_IF}`, so that "
            "it runs in every run that can report the required name"
        )

    needs = _needs(job)
    expected = sorted(
        job_id
        for job_id, other in jobs.items()
        if job_id != AGGREGATOR
        and DISPATCH_ONLY_IF_RE.fullmatch(_flat((other or {}).get("if", "")))
        is None
    )
    if sorted(needs) != expected:
        errors.append(
            f"[needs] the aggregator needs {sorted(needs)}, and the jobs that "
            f"can run on a pull request are {expected}"
        )
    for job_id in sorted(set(needs) | {AGGREGATOR}):
        if _masks_failure(jobs.get(job_id) or {}):
            errors.append(
                f"[masking] job `{job_id}` sets `continue-on-error`, which "
                "hides a failure from the aggregator"
            )
    unknown = sorted(set(SKIP_ALLOWED_WHEN) - set(needs))
    if unknown:
        errors.append(f"[needs] the skip policy names unknown job(s) {unknown}")
    if not any(error.startswith("[needs]") for error in errors):
        errors.extend(check_aggregator_script(job, needs))
    return errors


def load_workflows(repo: Path) -> dict[str, dict[str, Any]]:
    """Parse every workflow file of the checkout."""
    workflows: dict[str, dict[str, Any]] = {}
    directory = repo / ".github" / "workflows"
    for path in sorted(directory.glob("*.y*ml")):
        loaded = yaml.safe_load(path.read_text("utf-8"))
        workflows[path.relative_to(repo).as_posix()] = loaded or {}
    return workflows


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--repo", type=Path, default=Path(__file__).resolve().parents[2]
    )
    args = parser.parse_args()
    errors = check_workflows(load_workflows(args.repo))
    record = args.repo / RULESET_RECORD
    if record.is_file():
        errors.extend(check_ruleset(json.loads(record.read_text("utf-8"))))
    else:
        errors.append(f"[ruleset] {RULESET_RECORD} is missing")
    for error in errors:
        print(f"check_gate_wiring: {error}", file=sys.stderr)
    if errors:
        return 1
    print(
        f"check_gate_wiring: OK (`{REQUIRED_CHECK}` can come only from a "
        "non-draft pull_request run that waited for every gate job)"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
