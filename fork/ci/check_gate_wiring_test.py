#!/usr/bin/env -S uv run --script
"""Tests for check_gate_wiring.py: each way of breaking the gate is caught."""

__copyright__ = """
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
"""

# /// script
# requires-python = ">=3.12"
# dependencies = ["pyyaml==6.0.2"]
# ///

# Every test starts from the checkout's own workflow files and ruleset record,
# parsed, breaks one thing in the parsed data, and expects the matching error.
# Nothing here depends on how the files are formatted.
#
# Usage: uv run --script fork/ci/check_gate_wiring_test.py

import copy
import json
import sys
import unittest
from pathlib import Path
from typing import Any

sys.path.insert(0, str(Path(__file__).resolve().parent))

import check_gate_wiring as wiring  # noqa: E402

REPO = Path(__file__).resolve().parents[2]
GATE = wiring.GATE_WORKFLOW
OTHER_WORKFLOW = ".github/workflows/tests.yaml"


class WorkflowTest(unittest.TestCase):
    def setUp(self) -> None:
        self.workflows = copy.deepcopy(_WORKFLOWS)
        self.jobs: dict[str, Any] = self.workflows[GATE]["jobs"]
        self.aggregator: dict[str, Any] = self.jobs[wiring.AGGREGATOR]
        self.step: dict[str, Any] = self.aggregator["steps"][0]

    def errors(self) -> list[str]:
        return wiring.check_workflows(self.workflows)

    def assert_caught(self, tag: str, fragment: str = "") -> None:
        errors = self.errors()
        hits = [e for e in errors if e.startswith(f"[{tag}]") and fragment in e]
        self.assertTrue(
            hits, f"no [{tag}] error containing {fragment!r}: {errors}"
        )

    def test_checkout_passes(self) -> None:
        self.assertEqual(self.errors(), [])

    # The name.

    def test_literal_name(self) -> None:
        self.aggregator["name"] = "Gate Result"
        self.assert_caught("name")

    def test_default_name(self) -> None:
        del self.aggregator["name"]
        self.assert_caught("name")

    def test_name_without_the_draft_clause(self) -> None:
        self.aggregator["name"] = (
            "${{ github.event_name == 'pull_request' && 'Gate Result' || "
            "'Fork CI Summary' }}"
        )
        self.assert_caught("name")

    def test_name_that_is_required_for_a_dispatch(self) -> None:
        self.aggregator["name"] = (
            "${{ github.event_name == 'pull_request' && "
            "github.event.pull_request.draft == false && 'Fork CI Summary' "
            "|| 'Gate Result' }}"
        )
        self.assert_caught("name")

    def test_other_name_contains_the_required_one(self) -> None:
        self.aggregator["name"] = self.aggregator["name"].replace(
            "|| 'Fork CI Summary", "|| 'Gate Result"
        )
        self.assertIn("|| 'Gate Result", self.aggregator["name"])
        self.assert_caught("name", "must not contain")

    def test_folded_name_is_accepted(self) -> None:
        self.aggregator["name"] = self.aggregator["name"].replace(" ", "\n  ")
        self.assertEqual(self.errors(), [])

    def test_second_job_with_the_required_name(self) -> None:
        self.jobs["lint"]["name"] = "Gate Result"
        self.assert_caught("other-job", "job `lint`")

    def test_job_id_used_as_the_name(self) -> None:
        self.jobs["Gate Result"] = {
            "if": "github.event_name == 'workflow_dispatch' && "
            "inputs.mode == 'autoupdate'",
            "runs-on": "ubuntu-22.04",
            "steps": [{"run": "true"}],
        }
        self.assert_caught("other-job", "job `Gate Result`")

    def test_other_workflow_with_the_required_name(self) -> None:
        jobs = self.workflows[OTHER_WORKFLOW]["jobs"]
        first = next(iter(jobs))
        jobs[first]["name"] = "Gate Result (tests)"
        self.assert_caught("other-job", OTHER_WORKFLOW)

    # The condition and the triggers.

    def test_if_without_always(self) -> None:
        self.aggregator["if"] = self.aggregator["if"].replace(
            "always() && ", ""
        )
        self.assert_caught("if")

    def test_if_missing(self) -> None:
        del self.aggregator["if"]
        self.assert_caught("if")

    def test_if_that_runs_on_drafts(self) -> None:
        self.aggregator["if"] = "always()"
        self.assert_caught("if")

    def test_no_run_after_ready(self) -> None:
        triggers = wiring._triggers(self.workflows[GATE])
        triggers["pull_request"]["types"].remove("ready_for_review")
        self.assert_caught("triggers", "ready_for_review")

    def test_pull_request_target(self) -> None:
        wiring._triggers(self.workflows[GATE])["pull_request_target"] = {}
        self.assert_caught("triggers", "pull_request_target")

    # The jobs it waits for.

    def test_needed_job_dropped(self) -> None:
        for job_id in ("lint", "toolchain-gate", "tidy"):
            with self.subTest(job=job_id):
                self.setUp()
                self.aggregator["needs"].remove(job_id)
                self.assert_caught("needs")

    def test_new_pull_request_job_not_needed(self) -> None:
        self.jobs["new-check"] = {
            "if": "github.event_name == 'pull_request'",
            "runs-on": "ubuntu-22.04",
            "steps": [{"run": "true"}],
        }
        self.assert_caught("needs", "new-check")

    def test_new_job_without_a_condition_not_needed(self) -> None:
        self.jobs["new-check"] = {
            "runs-on": "ubuntu-22.04",
            "steps": [{"run": "true"}],
        }
        self.assert_caught("needs", "new-check")

    def test_gate_dispatch_job_is_not_dispatch_only(self) -> None:
        self.jobs["new-check"] = {
            "if": "github.event_name == 'workflow_dispatch' && "
            "inputs.mode == 'gate'",
            "runs-on": "ubuntu-22.04",
            "steps": [{"run": "true"}],
        }
        self.assert_caught("needs", "new-check")

    def test_dispatch_only_jobs_are_not_needed(self) -> None:
        needs = set(self.aggregator["needs"])
        self.assertEqual(needs, {"lint", "toolchain-gate", "tidy"})
        self.assertGreater(len(self.jobs), len(needs) + 1)

    def test_job_level_continue_on_error(self) -> None:
        for job_id in ("lint", "toolchain-gate", "tidy", wiring.AGGREGATOR):
            with self.subTest(job=job_id):
                self.setUp()
                self.jobs[job_id]["continue-on-error"] = True
                self.assert_caught("masking", f"`{job_id}`")

    def test_step_level_continue_on_error(self) -> None:
        self.jobs["toolchain-gate"]["steps"][-1]["continue-on-error"] = (
            "${{ github.event_name == 'pull_request' }}"
        )
        self.assert_caught("masking", "`toolchain-gate`")

    # The script.

    def test_result_not_passed(self) -> None:
        for var in ("LINT_RESULT", "GATE_RESULT", "TIDY_RESULT"):
            with self.subTest(var=var):
                self.setUp()
                del self.step["env"][var]
                self.assert_caught("env", "does not reach")

    def test_result_of_the_wrong_job(self) -> None:
        self.step["env"]["TIDY_RESULT"] = "${{ needs.lint.result }}"
        self.assert_caught("env", "`tidy`")

    def test_output_not_passed(self) -> None:
        for var in ("HAS_CODE", "HAS_CPP"):
            with self.subTest(var=var):
                self.setUp()
                del self.step["env"][var]
                self.assert_caught("env", "does not reach")

    def test_unexpected_input(self) -> None:
        self.step["env"]["FORCE"] = "${{ vars.FORCE_GREEN }}"
        self.assert_caught("env", "`FORCE`")

    def test_script_that_always_passes(self) -> None:
        self.step["run"] = "exit 0\n"
        self.assert_caught("script", "must fail when lint is `failure`")

    def test_script_that_always_fails(self) -> None:
        self.step["run"] = "exit 1\n"
        self.assert_caught("script", "must pass when every job succeeds")

    def test_script_that_ignores_one_job(self) -> None:
        for var, job_id in (
            ("LINT_RESULT", "lint"),
            ("GATE_RESULT", "toolchain-gate"),
            ("TIDY_RESULT", "tidy"),
        ):
            with self.subTest(job=job_id):
                self.setUp()
                self.step["run"] = f"{var}=success\n" + self.step["run"]
                self.assert_caught("script", f"when {job_id} is `failure`")

    def test_script_that_accepts_any_skip(self) -> None:
        self.step["run"] = "HAS_CODE=false\nHAS_CPP=false\n" + self.step["run"]
        self.assert_caught("script", "must fail when toolchain-gate is skipped")
        self.assert_caught("script", "must fail when tidy is skipped")

    def test_script_that_accepts_a_skipped_lint_job(self) -> None:
        self.step["run"] = (
            'if [ "$LINT_RESULT" = skipped ]; then LINT_RESULT=success; fi\n'
            + self.step["run"]
        )
        errors = self.errors()
        self.assertEqual(
            [e for e in errors if "lint is skipped" in e],
            [
                "[script] the aggregator must fail when lint is skipped, and "
                "it exited 0"
            ],
            errors,
        )

    def test_script_that_accepts_a_skip_the_diff_does_not_explain(self) -> None:
        # Skipped although the lint job said the diff has C++ files.
        self.step["run"] = (
            'if [ "$TIDY_RESULT:$HAS_CPP" = skipped:true ]; then '
            "TIDY_RESULT=success; fi\n" + self.step["run"]
        )
        self.assertEqual(
            self.errors(),
            [
                "[script] the aggregator must fail when tidy is skipped, and "
                "it exited 0"
            ],
        )

    def test_script_that_accepts_cancelled(self) -> None:
        self.step["run"] = self.step["run"].replace(
            "success:* | skipped:false)",
            "success:* | cancelled:* | skipped:false)",
        )
        self.assert_caught("script", "toolchain-gate is `cancelled`")

    def test_script_without_errexit_on_fail(self) -> None:
        self.step["run"] = self.step["run"].replace("exit 1", "true")
        self.assert_caught("script")

    def test_extra_step(self) -> None:
        self.aggregator["steps"].append({"run": "true"})
        self.assert_caught("script", "exactly one")

    def test_step_with_a_condition(self) -> None:
        self.step["if"] = "failure()"
        self.assert_caught("script")


class RulesetTest(unittest.TestCase):
    def setUp(self) -> None:
        self.ruleset = copy.deepcopy(_RULESET)
        self.rules = {rule["type"]: rule for rule in self.ruleset["rules"]}

    def assert_caught(self, fragment: str) -> None:
        errors = wiring.check_ruleset(self.ruleset)
        hits = [
            e for e in errors if e.startswith("[ruleset]") and fragment in e
        ]
        self.assertTrue(
            hits, f"no [ruleset] error containing {fragment!r}: {errors}"
        )

    def test_record_passes(self) -> None:
        self.assertEqual(wiring.check_ruleset(self.ruleset), [])

    def test_disabled(self) -> None:
        for value in ("disabled", "evaluate"):
            with self.subTest(enforcement=value):
                self.ruleset["enforcement"] = value
                self.assert_caught("enforcement")

    def test_bypass_actor(self) -> None:
        self.ruleset["bypass_actors"] = [
            {
                "actor_id": 5,
                "actor_type": "RepositoryRole",
                "bypass_mode": "always",
            }
        ]
        self.assert_caught("bypass_actors")

    def test_other_branch(self) -> None:
        self.ruleset["conditions"]["ref_name"]["include"] = ["refs/heads/main"]
        self.assert_caught("refs/heads/trunk")

    def test_trunk_excluded(self) -> None:
        self.ruleset["conditions"]["ref_name"]["exclude"] = ["refs/heads/trunk"]
        self.assert_caught("refs/heads/trunk")

    def test_rule_removed(self) -> None:
        for rule_type in (
            "deletion",
            "non_fast_forward",
            "pull_request",
            "required_status_checks",
        ):
            with self.subTest(rule=rule_type):
                self.setUp()
                self.ruleset["rules"] = [
                    r for r in self.ruleset["rules"] if r["type"] != rule_type
                ]
                self.assert_caught(f"`{rule_type}` is missing")

    def test_squash_allowed(self) -> None:
        self.rules["pull_request"]["parameters"]["allowed_merge_methods"] = [
            "merge",
            "squash",
        ]
        self.assert_caught("merge commits")

    def test_required_check_changed(self) -> None:
        parameters = self.rules["required_status_checks"]["parameters"]
        for checks in (
            [],
            [{"context": "Lint", "integration_id": 15368}],
            [{"context": "Gate Result"}],
            [{"context": "Gate Result", "integration_id": 1}],
            [
                {"context": "Gate Result", "integration_id": 15368},
                {"context": "Lint", "integration_id": 15368},
            ],
        ):
            with self.subTest(checks=checks):
                parameters["required_status_checks"] = checks
                self.assert_caught("the one required check")

    def test_not_strict(self) -> None:
        parameters = self.rules["required_status_checks"]["parameters"]
        parameters["strict_required_status_checks_policy"] = False
        self.assert_caught("up to date")


_WORKFLOWS = wiring.load_workflows(REPO)
_RULESET = json.loads((REPO / wiring.RULESET_RECORD).read_text("utf-8"))

if __name__ == "__main__":
    unittest.main()
