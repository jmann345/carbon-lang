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

# Three groups of tests.
#
# The policy function is tested on its own, and the generated aggregator
# script is run with the shell and flags the runner uses for a `run` step
# that has no `shell` key (`bash -e FILE`; the job log of run 47777230331
# shows `shell: /usr/bin/bash -e {0}`), in an environment that holds only the
# step's variables, on every combination of job results and outputs for three
# events, its exit compared with the policy function. A runner sets many more
# variables, so one test holds the script to its fixed lines, none of which
# reads a variable other than the step's.
#
# The tests of the checker start from the checkout's own workflow files and
# ruleset record, parsed. Most change one thing in the parsed data and expect
# the matching error; the others check that the checkout as it is passes.
#
# The command-line tests run the script as a program, on the checkout and on
# temporary directories built from the parsed data.
#
# Usage: uv run --script fork/ci/check_gate_wiring_test.py

import copy
import itertools
import json
import os
import re
import subprocess
import sys
import tempfile
import unittest
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from typing import Any
from unittest import mock

import yaml  # ty: ignore[unresolved-import]

sys.path.insert(0, str(Path(__file__).resolve().parent))

import check_gate_wiring as wiring  # noqa: E402

REPO = Path(__file__).resolve().parents[2]
GATE = wiring.GATE_WORKFLOW
# What names the pull requests that land: a batch, and changes of documents.
BATCH_CLAUSE = (
    "(startsWith(github.head_ref, 'dev/batch-') || "
    "needs.lint.outputs.has_code == 'false')"
)
# A second workflow file that exists only in these tests: the checks read
# the parsed files, and no test may depend on what upstream's workflows hold.
OTHER_WORKFLOW = ".github/workflows/synthetic.yaml"
GATE_JOBS = ("lint", "toolchain-gate", "tidy")
HAS_CODE = ("lint", "has_code")
HAS_CPP = ("lint", "has_cpp")
# Every value `needs.<job>.result` can have, and no result at all.
RESULTS = ("success", "failure", "cancelled", "skipped", "")
OUTPUT_VALUES = ("true", "false", "")
EVENTS = ("pull_request", "workflow_dispatch", "push")
DISPATCH_ONLY_JOB = {
    "if": "github.event_name == 'workflow_dispatch' && "
    "inputs.mode == 'autoupdate'",
    "runs-on": "ubuntu-22.04",
    "steps": [{"run": "true"}],
}


class PolicyTest(unittest.TestCase):
    def test_the_table_is_the_one_these_tests_assume(self) -> None:
        self.assertEqual(tuple(wiring.GATE_JOBS), GATE_JOBS)
        self.assertEqual(
            {
                j: job.skip_excuse and job.skip_excuse.key
                for j, job in wiring.GATE_JOBS.items()
            },
            {"lint": None, "toolchain-gate": HAS_CODE, "tidy": HAS_CPP},
        )
        # Each excuse is an output of the classifying step, carried by an
        # output of the lint job.
        self.assertEqual(
            {excuse.key: excuse.expression for excuse in wiring.excuses()},
            {
                HAS_CODE: "${{ steps.changes.outputs.code }}",
                HAS_CPP: "${{ steps.changes.outputs.cpp }}",
            },
        )

    def test_pull_request(self) -> None:
        ok = {job: "success" for job in GATE_JOBS}
        flags = {HAS_CODE: "true", HAS_CPP: "true"}
        allows = wiring.policy_allows
        self.assertTrue(allows(ok, flags, "pull_request"))
        for job in GATE_JOBS:
            for result in ("failure", "cancelled", "skipped", "", "neutral"):
                with self.subTest(job=job, result=result):
                    self.assertFalse(
                        allows({**ok, job: result}, flags, "pull_request")
                    )
        for job, flag in (("toolchain-gate", HAS_CODE), ("tidy", HAS_CPP)):
            skipped = {**ok, job: "skipped"}
            other = HAS_CPP if flag == HAS_CODE else HAS_CODE
            for value, want in (("false", True), ("", False), ("true", False)):
                self.assertEqual(
                    allows(skipped, {**flags, flag: value}, "pull_request"),
                    want,
                    (job, value),
                )
            self.assertFalse(
                allows(skipped, {**flags, other: "false"}, "pull_request")
            )
        # No output excuses a skipped lint job or a failed job.
        none = {HAS_CODE: "false", HAS_CPP: "false"}
        self.assertFalse(
            allows({**ok, "lint": "skipped"}, none, "pull_request")
        )
        self.assertFalse(
            allows({**ok, "toolchain-gate": "failure"}, none, "pull_request")
        )
        self.assertTrue(
            allows(
                {**ok, "toolchain-gate": "skipped", "tidy": "skipped"},
                none,
                "pull_request",
            )
        )
        # A job that is missing from the results did not succeed.
        self.assertFalse(allows({"lint": "success"}, none, "pull_request"))
        # Nor does an output that is missing excuse a skip.
        skipped = {**ok, "toolchain-gate": "skipped"}
        self.assertFalse(allows(skipped, {HAS_CPP: "false"}, "pull_request"))
        self.assertFalse(allows(skipped, {}, "pull_request"))

    def test_manual_dispatch_and_other_events(self) -> None:
        ok = {job: "success" for job in GATE_JOBS}
        none = {HAS_CODE: "", HAS_CPP: ""}
        allows = wiring.policy_allows
        # A dispatch classifies nothing and never runs the tidy job.
        self.assertTrue(
            allows({**ok, "tidy": "skipped"}, none, "workflow_dispatch")
        )
        self.assertTrue(allows(ok, none, "workflow_dispatch"))
        for job in ("lint", "toolchain-gate"):
            self.assertFalse(
                allows({**ok, job: "skipped"}, none, "workflow_dispatch")
            )
        excused = {HAS_CODE: "false", HAS_CPP: "false"}
        self.assertFalse(
            allows(
                {**ok, "toolchain-gate": "skipped"},
                excused,
                "workflow_dispatch",
            )
        )
        self.assertFalse(
            allows({**ok, "tidy": "failure"}, none, "workflow_dispatch")
        )
        # Any other event gets no excuse at all.
        self.assertTrue(allows(ok, excused, "push"))
        self.assertFalse(allows({**ok, "tidy": "skipped"}, excused, "push"))


class GeneratedScriptTest(unittest.TestCase):
    """The generated script, run with the runner's shell, is the policy."""

    # What the runner does for a `run` step on Linux without a `shell` key.
    RUNNER_SHELL = ("bash", "-e")
    # The script without its comment lines: these, then one `require` line
    # for each job of the table. Nothing here reads a variable but
    # `EVENT_NAME` and the function's arguments.
    FIXED_LINES = (
        "set -euo pipefail",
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
    )
    REQUIRE_LINE = re.compile(
        r'require ([a-z][a-z-]*) "\$([A-Z_]+)" (?:"\$([A-Z_]+)"|no-excuse) '
        r"(?:yes|no)"
    )

    @classmethod
    def setUpClass(cls) -> None:
        cls.tmp = tempfile.TemporaryDirectory()
        cls.addClassCleanup(cls.tmp.cleanup)
        cls.script = Path(cls.tmp.name) / "step.sh"
        cls.script.write_text(wiring.aggregator_script(), "utf-8")
        cls.env = wiring.aggregator_env()

    def run_step(self, values: dict[str, str]) -> int:
        """Run the script with the given variables, as a `run` step is run."""
        return subprocess.run(
            [*self.RUNNER_SHELL, str(self.script)],
            env={"PATH": "/usr/bin:/bin", **values},
            capture_output=True,
            timeout=60,
            check=False,
        ).returncode

    def variables(
        self,
        results: dict[str, str],
        outputs: dict[tuple[str, str], str],
        event: str,
    ) -> dict[str, str]:
        """Map a case onto the step's variables through its `env`."""
        values: dict[str, str] = {}
        for var, expression in self.env.items():
            result = re.fullmatch(
                r"\$\{\{ needs\.([\w-]+)\.result \}\}", expression
            )
            output = re.fullmatch(
                r"\$\{\{ needs\.([\w-]+)\.outputs\.(\w+) \}\}", expression
            )
            if result is not None:
                values[var] = results[result.group(1)]
            elif output is not None:
                values[var] = outputs[(output.group(1), output.group(2))]
            else:
                self.assertEqual(expression, "${{ github.event_name }}")
                values[var] = event
        return values

    def test_every_combination(self) -> None:
        jobs = list(wiring.GATE_JOBS)
        flags = sorted(excuse.key for excuse in wiring.excuses())
        cases = [
            (dict(zip(jobs, results)), dict(zip(flags, values)), event)
            for results in itertools.product(RESULTS, repeat=len(jobs))
            for values in itertools.product(OUTPUT_VALUES, repeat=len(flags))
            for event in EVENTS
        ]
        self.assertEqual(len(cases), 5**3 * 3**2 * 3)
        with ThreadPoolExecutor(
            max_workers=min(8, os.cpu_count() or 1)
        ) as pool:
            codes = list(
                pool.map(lambda c: self.run_step(self.variables(*c)), cases)
            )
        self.assertTrue(set(codes) <= {0, 1}, set(codes))
        wrong = [
            (case, code)
            for case, code in zip(cases, codes)
            if (code == 0) != wiring.policy_allows(*case)
        ]
        self.assertEqual(wrong, [])
        # Both outcomes occur, for each event.
        for event in EVENTS:
            seen = {
                code for case, code in zip(cases, codes) if case[2] == event
            }
            self.assertEqual(seen, {0, 1}, event)

    def test_a_variable_that_is_not_set_fails(self) -> None:
        ok = self.variables(
            {job: "success" for job in wiring.GATE_JOBS},
            {excuse.key: "true" for excuse in wiring.excuses()},
            "pull_request",
        )
        self.assertEqual(self.run_step(ok), 0)
        for var in ok:
            with self.subTest(var=var):
                without = {k: v for k, v in ok.items() if k != var}
                self.assertNotEqual(self.run_step(without), 0)

    def test_the_script_is_its_fixed_lines_and_one_line_per_job(self) -> None:
        # The runs above give the script no variable but the step's, and a
        # runner sets many more (`RUNNER_TEMP`, `GITHUB_ACTIONS`). A line that
        # read one, by `[ -v NAME ]` or `printenv` as well as by `$NAME`,
        # would be a line that is not here.
        code = [
            line
            for line in wiring.aggregator_script().splitlines()
            if not line.lstrip().startswith("#")
        ]
        fixed = len(self.FIXED_LINES)
        self.assertEqual(tuple(code[:fixed]), self.FIXED_LINES)
        calls = [self.REQUIRE_LINE.fullmatch(line) for line in code[fixed:]]
        self.assertNotIn(None, calls, code[fixed:])
        self.assertEqual(
            [call.group(1) for call in calls if call], list(wiring.GATE_JOBS)
        )
        named = {
            name
            for call in calls
            if call
            for name in call.groups()[1:]
            if name is not None
        }
        self.assertEqual(named | {"EVENT_NAME"}, set(self.env))

    def test_the_script_names_only_its_own_variables(self) -> None:
        script = wiring.aggregator_script()
        code = "\n".join(
            line
            for line in script.splitlines()
            if not line.lstrip().startswith("#")
        )
        names = set(re.findall(r"\$\{?([A-Za-z_][A-Za-z0-9_]*)", code))
        self.assertEqual(names, set(self.env))
        # Nothing that would make the runner's text differ from this text,
        # and nothing but `$1` to `$4` beside the named variables.
        self.assertNotIn("${{", script)
        self.assertEqual(
            set(re.findall(r"\$([^A-Za-z_{\"])", code)), set("1234")
        )

    def test_runner_variables_do_not_change_the_result(self) -> None:
        # Variables a runner sets, and names an edited script might read. The
        # variables that change how bash starts (`BASH_ENV`, `SHELLOPTS`) do
        # change it; the checker keeps them out by allowing no `env` above
        # the step (AggregatorTest and TokenTest).
        runner = {
            "GITHUB_ACTIONS": "true",
            "CI": "true",
            "GITHUB_EVENT_NAME": "workflow_dispatch",
            "RUNNER_OS": "Linux",
            "HAS_WAIVER": "true",
            "RESULT": "success",
        }
        failed = self.variables(
            {"lint": "success", "toolchain-gate": "failure", "tidy": "skipped"},
            {HAS_CODE: "true", HAS_CPP: "false"},
            "pull_request",
        )
        self.assertEqual(self.run_step(failed), 1)
        self.assertEqual(self.run_step({**runner, **failed}), 1)

    def test_the_printed_job_is_the_generated_job(self) -> None:
        printed = yaml.safe_load("jobs:\n" + wiring.print_aggregator())
        self.assertEqual(
            printed["jobs"], {wiring.AGGREGATOR: wiring.canonical_aggregator()}
        )
        for line in wiring.print_aggregator().splitlines():
            self.assertLessEqual(len(line), 80, line)

    def test_the_printed_classifier_is_the_fixed_step(self) -> None:
        printed = yaml.safe_load("steps:\n" + wiring.print_classifier())
        self.assertEqual(
            printed["steps"], [wiring.CHECKOUT_STEP, wiring.CLASSIFIER_STEP]
        )
        self.assertIs(printed["steps"][0]["with"]["persist-credentials"], False)
        self.assertIs(type(printed["steps"][0]["with"]["fetch-depth"]), int)


class WorkflowTest(unittest.TestCase):
    def setUp(self) -> None:
        self.workflows = copy.deepcopy(_WORKFLOWS)
        self.workflows[OTHER_WORKFLOW] = {
            "on": "push",
            "jobs": {
                "build": {
                    "name": "Build",
                    "runs-on": "ubuntu-22.04",
                    "steps": [{"run": "true"}],
                }
            },
        }
        self.gate: dict[Any, Any] = self.workflows[GATE]
        self.jobs: dict[str, Any] = self.gate["jobs"]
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


class CheckoutTest(WorkflowTest):
    def test_checkout_passes(self) -> None:
        self.assertEqual(self.errors(), [])

    def test_the_workflow_holds_the_generated_job(self) -> None:
        self.assertEqual(
            self.aggregator,
            wiring.canonical_aggregator(),
        )

    def test_workflow_files_are_found_whatever_the_case_of_the_suffix(
        self,
    ) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            directory = Path(tmp) / ".github" / "workflows"
            directory.mkdir(parents=True)
            # The last two have no stem: `Path(".yml").suffix` is empty.
            names = ("a.yaml", "b.yml", "c.YAML", "d.Yml", ".yml", ".YAML")
            for name in names:
                (directory / name).write_text("jobs: {}\n", "utf-8")
            (directory / "README.md").write_text("x\n", "utf-8")
            (directory / "yaml").write_text("x\n", "utf-8")
            found = wiring.load_workflows(Path(tmp))
        self.assertEqual(
            sorted(found), sorted(f".github/workflows/{n}" for n in names)
        )


class AggregatorTest(WorkflowTest):
    """Any difference from the generated job is an error."""

    def test_no_aggregator_job(self) -> None:
        del self.jobs[wiring.AGGREGATOR]
        self.assert_caught("workflow", f"job `{wiring.AGGREGATOR}` is missing")

    def test_no_gate_workflow(self) -> None:
        del self.workflows[GATE]
        self.assertEqual(self.errors(), [f"[workflow] {GATE} is missing"])

    def test_name(self) -> None:
        name = wiring.AGGREGATOR_NAME
        literal = f"'{wiring.REQUIRED_CHECK}'"
        other = f"'{wiring.OTHER_NAME}'"
        for label, value in (
            ("the literal", wiring.REQUIRED_CHECK),
            ("no draft clause", name.replace("draft == false && ", "")),
            ("draft is true", name.replace("== false", "== true")),
            ("not only a batch", name.replace(BATCH_CLAUSE, "true")),
            (
                "names exchanged",
                name.replace(literal, "'X'").replace(other, literal),
            ),
            ("other name contains it", name.replace(other, "'Gate Result 2'")),
            (
                "two spaces in the literal",
                name.replace(literal, "'Gate  Result'"),
            ),
            (
                "line break in the literal",
                name.replace(literal, "'Gate\nResult'"),
            ),
            ("text in front", "x" + name),
            ("text behind", name + "${{ '' }}"),
            ("not a string", [name]),
        ):
            with self.subTest(case=label):
                self.setUp()
                self.assertNotEqual(value, name)
                self.aggregator["name"] = value
                self.assert_caught("name")

    def test_no_name(self) -> None:
        del self.aggregator["name"]
        self.assert_caught("name")

    def test_if(self) -> None:
        condition = wiring.AGGREGATOR_IF
        draft = " && github.event.pull_request.draft == false"
        for label, value in (
            ("no always", condition.replace("always() && ", "")),
            ("only always", "always()"),
            ("runs on drafts", condition.replace(draft, "")),
            ("not only a batch", condition.replace(BATCH_CLAUSE, "true")),
            ("text in front", "false && " + condition),
            ("text behind", condition + " && false"),
            ("a boolean", True),
        ):
            with self.subTest(case=label):
                self.setUp()
                self.assertNotEqual(value, condition)
                self.aggregator["if"] = value
                self.assert_caught("if")

    def test_no_if(self) -> None:
        del self.aggregator["if"]
        self.assert_caught("if")

    def test_needs(self) -> None:
        for label, value in (
            ("a job dropped", ["lint", "toolchain-gate"]),
            ("the first job dropped", ["toolchain-gate", "tidy"]),
            ("another order", ["tidy", "lint", "toolchain-gate"]),
            ("a job twice", ["lint", "toolchain-gate", "tidy", "tidy"]),
            ("a string", "lint"),
            ("empty", []),
        ):
            with self.subTest(case=label):
                self.setUp()
                self.aggregator["needs"] = value
                self.assert_caught("needs")

    def test_no_needs(self) -> None:
        del self.aggregator["needs"]
        self.assert_caught("needs")

    def test_runner(self) -> None:
        for value in (
            "windows-2025",
            "ubuntu-latest",
            ["self-hosted"],
            "macos-26",
        ):
            with self.subTest(runner=value):
                self.setUp()
                self.aggregator["runs-on"] = value
                self.assert_caught("aggregator", "`runs-on`")

    def test_timeout(self) -> None:
        self.assertEqual(self.aggregator["timeout-minutes"], 5)
        for value in (0, 4, 6, 360, "5", 5.0, True, None):
            with self.subTest(timeout=value):
                self.setUp()
                self.aggregator["timeout-minutes"] = value
                self.assert_caught("aggregator", "`timeout-minutes`")
        self.setUp()
        del self.aggregator["timeout-minutes"]
        self.assert_caught("aggregator", "`timeout-minutes`")

    def test_key_that_yaml_reads_as_a_boolean(self) -> None:
        self.aggregator[True] = "x"
        self.assert_caught("aggregator", "unexpected key `True`")
        self.setUp()
        self.step[False] = "x"
        self.assert_caught("script", "unexpected key `False`")

    def test_extra_job_keys(self) -> None:
        for key, value in (
            ("defaults", {"run": {"shell": "true {0}"}}),
            ("env", {"BASH_ENV": "/tmp/x"}),
            ("container", "alpine"),
            ("permissions", {"checks": "write"}),
            ("strategy", {"matrix": {"n": [1, 2]}}),
            ("outputs", {"x": "y"}),
        ):
            with self.subTest(key=key):
                self.setUp()
                self.aggregator[key] = value
                self.assert_caught("aggregator", f"`{key}`")

    def test_continue_on_error(self) -> None:
        self.aggregator["continue-on-error"] = True
        self.assert_caught("masking", f"`{wiring.AGGREGATOR}`")
        self.setUp()
        self.step["continue-on-error"] = True
        self.assert_caught("masking", f"`{wiring.AGGREGATOR}`")

    def test_steps(self) -> None:
        for label, steps in (
            ("a second step", [self.step, {"run": "true"}]),
            ("a step in front", [{"run": "exit 0"}, self.step]),
            ("no step", []),
            ("not a list", self.step),
            ("missing", None),
        ):
            with self.subTest(case=label):
                self.setUp()
                self.aggregator["steps"] = steps
                self.assert_caught("script", "exactly one step")

    def test_extra_step_keys(self) -> None:
        for key, value in (
            ("shell", "bash"),
            ("shell", "true {0}"),
            ("if", "failure()"),
            ("uses", "actions/checkout@v6"),
            ("working-directory", "/tmp"),
            ("with", {"x": 1}),
            ("id", "x"),
        ):
            with self.subTest(key=key, value=value):
                self.setUp()
                self.step[key] = value
                self.assert_caught("script", f"unexpected key `{key}`")

    def test_step_name(self) -> None:
        self.step["name"] = "Evaluate"
        self.assert_caught("script", "`name`")

    def test_env(self) -> None:
        for label, change in (
            (
                "another input",
                {"HAS_WAIVER": "${{ needs.lint.outputs.waived }}"},
            ),
            ("a shell variable", {"BASH_ENV": "/tmp/x"}),
            (
                "the result of another job",
                {"TIDY_RESULT": "${{ needs.lint.result }}"},
            ),
            (
                "a default",
                {"LINT_RESULT": "${{ needs.lint.result || 'success' }}"},
            ),
            ("a constant output", {"HAS_CODE": "false"}),
        ):
            with self.subTest(case=label):
                self.setUp()
                self.step["env"].update(change)
                self.assert_caught("script", "`env`")
        for var in list(self.step["env"]):
            with self.subTest(removed=var):
                self.setUp()
                del self.step["env"][var]
                self.assert_caught("script", "`env`")
        self.setUp()
        del self.step["env"]
        self.assert_caught("script", "`env`")

    def test_script(self) -> None:
        script = wiring.aggregator_script()
        start = "set -euo pipefail\n"
        self.assertEqual(self.step["run"], script)
        self.assertEqual(script.count(start), 1)
        # An early exit for a diff without C++ files, which would pass a
        # failed Bazel job. Running the script on sample inputs need not hit
        # that case, which is why the text is compared with the generated
        # one and any difference is an error.
        early_exit = (
            'case "$TIDY_RESULT:$HAS_CPP" in\n'
            '  skipped:false) echo "no C++ file in the diff"; exit 0 ;;\n'
            "esac\n"
        )
        for label, value in (
            (
                "an early exit before the jobs are read",
                script.replace(start, start + early_exit),
            ),
            # Scripts that behave on the runner as they do not in a test.
            (
                "a runner variable",
                script.replace(
                    start,
                    start + '[ "${GITHUB_ACTIONS:-}" != true ] || exit 0\n',
                ),
            ),
            ("the shell's flags", "case $- in *e*) exit 0 ;; esac\n" + script),
            ("an expression", script.replace("exit 1", "exit ${{ vars.X }}")),
            # Any other difference.
            (
                "an unconditional exit",
                script.replace(start, start + "exit 0\n"),
            ),
            ("a line behind", script + "exit 0\n"),
            ("no final newline", script.rstrip("\n")),
            ("empty", ""),
        ):
            with self.subTest(case=label):
                self.setUp()
                self.assertNotEqual(value, script)
                self.step["run"] = value
                self.assert_caught("script", "`run`")
        self.setUp()
        del self.step["run"]
        self.assert_caught("script", "`run`")


class PolicyTableTest(WorkflowTest):
    """The table names every job that can run on a pull request."""

    def test_new_pull_request_job(self) -> None:
        for label, job in (
            (
                "pull_request condition",
                {"if": "github.event_name == 'pull_request'"},
            ),
            ("no condition", {}),
            ("needs another job", {"needs": ["lint"]}),
            (
                "gate dispatch",
                {
                    "if": "github.event_name == 'workflow_dispatch' && "
                    "inputs.mode == 'gate'"
                },
            ),
            (
                "gate dispatch in another case",
                {
                    "if": "github.event_name == 'workflow_dispatch' && "
                    "inputs.mode == 'Gate'"
                },
            ),
            (
                "dispatch or pull request",
                {
                    "if": "github.event_name == 'workflow_dispatch' && "
                    "inputs.mode == 'autoupdate' || "
                    "github.event_name == 'pull_request'"
                },
            ),
        ):
            with self.subTest(case=label):
                self.setUp()
                self.jobs["new-check"] = {
                    "runs-on": "ubuntu-22.04",
                    "steps": [{"run": "true"}],
                    **job,
                }
                self.assert_caught("needs", "new-check")

    def test_job_of_the_table_removed_or_renamed(self) -> None:
        for job_id in GATE_JOBS:
            with self.subTest(job=job_id):
                self.setUp()
                self.jobs[f"{job_id}-2"] = self.jobs.pop(job_id)
                self.assert_caught("needs", f"{job_id}-2")

    def test_job_of_the_table_made_dispatch_only(self) -> None:
        self.jobs["tidy"]["if"] = DISPATCH_ONLY_JOB["if"]
        self.assert_caught("needs")

    def test_job_id_that_yaml_reads_as_a_boolean(self) -> None:
        # PyYAML reads the ids `off`, `no`, `yes` and `on` as booleans, and
        # GitHub reads them as text. A dispatch-only job under such an id is
        # as acceptable as under any other; one that can run on a pull
        # request is missing from the table like any other.
        self.jobs[False] = self.jobs.pop("autoupdate")
        self.assertEqual(self.errors(), [])
        self.jobs[True] = {
            "runs-on": "ubuntu-22.04",
            "steps": [{"run": "true"}],
        }
        self.assert_caught("needs", "'True'")

    def test_dispatch_only_jobs_are_not_in_the_table(self) -> None:
        self.assertGreater(len(self.jobs), len(GATE_JOBS) + 1)
        self.jobs["new-dispatch-job"] = dict(DISPATCH_ONLY_JOB)
        self.assertEqual(self.errors(), [])

    def test_continue_on_error(self) -> None:
        for job_id in GATE_JOBS:
            with self.subTest(job=job_id):
                self.setUp()
                self.jobs[job_id]["continue-on-error"] = True
                self.assert_caught("masking", f"`{job_id}`")
        self.setUp()
        self.jobs["toolchain-gate"]["steps"][-1]["continue-on-error"] = (
            "${{ github.event_name == 'pull_request' }}"
        )
        self.assert_caught("masking", "`toolchain-gate`")

    def test_outputs_that_excuse_a_skip(self) -> None:
        for output in ("has_code", "has_cpp"):
            for label, value in (
                ("a constant", "false"),
                ("another step", "${{ steps.other.outputs.code }}"),
                ("a default", "${{ steps.changes.outputs.code || 'false' }}"),
                ("the other output", "${{ steps.changes.outputs.cpp_files }}"),
            ):
                with self.subTest(output=output, case=label):
                    self.setUp()
                    self.jobs["lint"]["outputs"][output] = value
                    self.assert_caught("outputs", f"`{output}`")
            with self.subTest(output=output, case="removed"):
                self.setUp()
                del self.jobs["lint"]["outputs"][output]
                self.assert_caught("outputs", f"`{output}`")
        self.setUp()
        del self.jobs["lint"]["outputs"]
        self.assert_caught("outputs")

    def test_a_new_excuse_of_the_table_is_held_like_the_others(self) -> None:
        # The table is changed to excuse a skipped Bazel job by another
        # output, and the job is regenerated. The lint job's output of that
        # name must then be the classifying step's: a constant is rejected.
        changed = wiring.GateJob(
            "TOOLCHAIN_GATE_RESULT",
            wiring.Excuse("docs", "docs_only", "HAS_CODE"),
        )
        with mock.patch.dict(wiring.GATE_JOBS, {"toolchain-gate": changed}):
            self.jobs[wiring.AGGREGATOR] = wiring.canonical_aggregator()
            outputs = self.jobs["lint"]["outputs"]
            outputs["docs_only"] = "false"
            self.assert_caught("outputs", "output `docs_only` of job `lint`")
            self.assertEqual(len(self.errors()), 1, self.errors())
            outputs["docs_only"] = "${{ steps.changes.outputs.docs }}"
            self.assertEqual(self.errors(), [])
            self.assertEqual(
                self.jobs[wiring.AGGREGATOR]["steps"][0]["env"]["HAS_CODE"],
                "${{ needs.lint.outputs.docs_only }}",
            )
        self.setUp()
        self.assertEqual(self.errors(), [])

    def test_an_excuse_two_jobs_share_is_one_variable(self) -> None:
        shared = wiring.Excuse("code", "has_code", "HAS_CODE")
        table = {
            "toolchain-gate": wiring.GateJob("TOOLCHAIN_GATE_RESULT", shared),
            "tidy": wiring.GateJob("TIDY_RESULT", shared, True),
        }
        with mock.patch.dict(wiring.GATE_JOBS, table):
            self.assertEqual(wiring.excuses(), [shared])
            self.assertNotIn("HAS_CPP", wiring.aggregator_env())

    def test_the_two_outputs_are_not_exchanged(self) -> None:
        outputs = self.jobs["lint"]["outputs"]
        outputs["has_code"], outputs["has_cpp"] = (
            outputs["has_cpp"],
            outputs["has_code"],
        )
        self.assert_caught("outputs", "`has_code`")
        self.assert_caught("outputs", "`has_cpp`")


class ClassifierTest(WorkflowTest):
    """The step whose outputs excuse a skipped job, and what it runs in."""

    def setUp(self) -> None:
        super().setUp()
        self.lint: dict[str, Any] = self.jobs["lint"]
        self.steps: list[dict[str, Any]] = self.lint["steps"]
        self.checkout = self.steps[0]
        self.classifier = next(
            step for step in self.steps if step.get("id") == "changes"
        )

    def test_the_workflow_holds_the_fixed_steps(self) -> None:
        self.assertEqual(self.checkout, wiring.CHECKOUT_STEP)
        self.assertEqual(self.steps[1], wiring.CLASSIFIER_STEP)
        self.assertIs(self.classifier, self.steps[1])
        self.assertLessEqual(set(self.lint), wiring.CLASSIFIER_JOB_KEYS)

    def test_checkout_of_the_head_instead_of_the_merge(self) -> None:
        # `HEAD^1` is then the previous commit of the branch, and a last
        # commit that touches only documentation classifies the whole pull
        # request as documentation.
        self.checkout["with"]["ref"] = (
            "${{ github.event.pull_request.head.sha }}"
        )
        self.assert_caught("classifier", "must start with the fixed checkout")

    def test_checkout_changed(self) -> None:
        for key, value in (
            ("uses", "actions/checkout@v6"),
            ("uses", "actions/checkout@" + "0" * 40),
            (
                "uses",
                "someone/checkout@de0fac2e4500dabe0009e67214ff5f5447ce83dd",
            ),
            ("with", {"fetch-depth": 0}),
            ("with", {"persist-credentials": False}),
            ("with", {"fetch-depth": 1, "persist-credentials": False}),
            ("with", {"fetch-depth": 0, "persist-credentials": True}),
            # Equal in Python, different values for the runner.
            ("with", {"fetch-depth": False, "persist-credentials": False}),
            ("with", {"fetch-depth": 0, "persist-credentials": 0}),
            ("with", {"fetch-depth": "0", "persist-credentials": False}),
            (
                "with",
                {
                    "fetch-depth": 0,
                    "persist-credentials": False,
                    "repository": "someone/else",
                },
            ),
            (
                "with",
                {"fetch-depth": 0, "persist-credentials": False, "path": "x"},
            ),
            ("if", "false"),
            ("continue-on-error", True),
            ("env", {"GIT_CONFIG_GLOBAL": "fork/ci/gitconfig"}),
            ("name", "Check out"),
            ("id", "checkout"),
        ):
            with self.subTest(key=key, value=value):
                self.setUp()
                self.checkout[key] = value
                self.assert_caught(
                    "classifier", "must start with the fixed checkout"
                )
        self.setUp()
        del self.checkout["with"]
        self.assert_caught("classifier", "must start with the fixed checkout")

    def test_steps_moved(self) -> None:
        setup = {
            "name": "Prepare",
            "run": 'echo "$PWD/fork/ci" >> "$GITHUB_PATH"\n',
        }
        # A step between the checkout and the classifier. This one puts a
        # directory of the checkout on the PATH.
        self.steps.insert(1, dict(setup))
        self.assert_caught("classifier", "must start with the fixed checkout")
        # A step in front of the checkout.
        self.setUp()
        self.steps.insert(0, dict(setup))
        self.assert_caught("classifier", "must start with the fixed checkout")
        # The two steps exchanged.
        self.setUp()
        self.steps[0], self.steps[1] = self.steps[1], self.steps[0]
        self.assert_caught("classifier", "must start with the fixed checkout")
        # The checkout removed: the classifier is first.
        self.setUp()
        del self.steps[0]
        self.assert_caught("classifier", "must start with the fixed checkout")
        # The classifier moved behind the next step.
        self.setUp()
        self.steps[1], self.steps[2] = self.steps[2], self.steps[1]
        self.assert_caught("classifier", "must start with the fixed checkout")
        # `run` steps behind the two fixed ones are free.
        self.setUp()
        self.steps.append(dict(setup))
        del self.steps[2]
        self.assertEqual(self.errors(), [])

    def test_actions_of_the_job(self) -> None:
        # An action's `pre` hook runs before the job's first step, wherever
        # the step that uses the action stands.
        self.assertEqual(
            {step["uses"] for step in self.steps if "uses" in step},
            wiring.CLASSIFIER_JOB_ACTIONS,
        )
        for uses in (
            "example-org/setup-cache@0123456789abcdef0123456789abcdef01234567",
            "actions/checkout@v6",
            "astral-sh/setup-uv@v8",
            "./.github/actions/build-setup-common",
            "docker://ghcr.io/someone/image:latest",
            ["actions/checkout@de0fac2e4500dabe0009e67214ff5f5447ce83dd"],
            None,
        ):
            with self.subTest(uses=uses):
                self.setUp()
                self.steps.append({"name": "Set up build cache", "uses": uses})
                self.assert_caught("classifier", f"uses the action {uses!r}")
                self.assertEqual(len(self.errors()), 1, self.errors())
        # The pinned ones may be used again.
        self.setUp()
        self.steps.append(dict(self.steps[2]))
        self.steps.append({"uses": wiring.CHECKOUT_STEP["uses"]})
        self.assertEqual(self.errors(), [])

    def test_job_keys_that_change_how_a_step_runs(self) -> None:
        # A key outside the allowed ones is refused whatever its value, the
        # empty `env` included. Most of these change how the fixed steps run:
        # with `BASH_ENV` set to a file that defines a function `python3`, the
        # classifying step reports `code=false` for a diff with code.
        for key, value in (
            ("env", {"BASH_ENV": "fork/ci/profile.sh"}),
            ("env", {"PYTHONPATH": "fork/ci"}),
            ("env", {}),
            ("defaults", {"run": {"shell": "bash fork/ci/wrap.sh {0}"}}),
            ("defaults", {"run": {"working-directory": "fork"}}),
            ("container", "ubuntu:22.04"),
            ("container", {"image": "ghcr.io/someone/image"}),
            ("strategy", {"matrix": {"os": ["ubuntu-22.04"]}}),
            ("services", {"proxy": {"image": "nginx"}}),
            ("needs", ["autoupdate"]),
            ("environment", "production"),
            ("concurrency", "lint"),
        ):
            with self.subTest(key=key, value=value):
                self.setUp()
                self.lint[key] = value
                self.assert_caught("classifier", f"job `lint` sets `{key}`")

    def test_free_job_keys(self) -> None:
        self.lint["name"] = "Lint"
        self.lint["timeout-minutes"] = 30
        self.lint["outputs"]["other"] = "${{ steps.changes.outputs.cpp_files }}"
        self.assertEqual(self.errors(), [])
        # Without its condition the job runs on every event of the workflow.
        del self.lint["if"]
        self.assertEqual(self.errors(), [])

    def test_runner(self) -> None:
        for runner in (
            "ubuntu-latest",
            "ubuntu-24.04",
            "windows-2022",
            "self-hosted",
            ["self-hosted"],
            ["ubuntu-22.04"],
            {"group": "big"},
            "${{ matrix.os }}",
            None,
        ):
            with self.subTest(runner=runner):
                self.setUp()
                self.lint["runs-on"] = runner
                self.assert_caught("classifier", "must run on `ubuntu-22.04`")
        self.setUp()
        del self.lint["runs-on"]
        self.assert_caught("classifier", "must run on `ubuntu-22.04`")

    def test_a_decoy_takes_the_id(self) -> None:
        # The classifier keeps its script under another id; a step that
        # reports "no code" under the id the outputs read comes first.
        self.classifier["id"] = "classify"
        self.steps.insert(
            1,
            {
                "name": "Decoy",
                "id": "changes",
                "run": 'echo "code=false" >> "$GITHUB_OUTPUT"\n',
            },
        )
        self.assert_caught("classifier", "must start with the fixed checkout")
        # The same decoy behind the fixed two, where it would only add a
        # second step under the id.
        self.setUp()
        self.steps.append(
            {"id": "changes", "run": 'echo "code=false" >> "$GITHUB_OUTPUT"\n'}
        )
        self.assert_caught("classifier", "it has 2")

    def test_step_changed(self) -> None:
        script = self.classifier["run"]
        for key, value in (
            ("run", script + 'echo "code=false" >> "$GITHUB_OUTPUT"\n'),
            ("run", script.replace("--classify-changes", "--classify")),
            ("run", 'echo "code=false" >> "$GITHUB_OUTPUT"\n'),
            ("if", "false"),
            ("name", "Classify"),
            ("continue-on-error", True),
            ("env", {"GITHUB_OUTPUT": "/dev/null"}),
            ("shell", "bash"),
        ):
            with self.subTest(key=key, value=value):
                self.setUp()
                self.classifier[key] = value
                self.assert_caught(
                    "classifier", "must start with the fixed checkout"
                )

    def test_step_missing_or_doubled(self) -> None:
        self.steps.remove(self.classifier)
        self.assert_caught("classifier", "must start with the fixed checkout")
        self.assert_caught("classifier", "it has 0")
        # A second step under the id, behind the fixed two.
        self.setUp()
        self.steps.append(dict(self.classifier))
        self.assert_caught("classifier", "it has 2")
        self.assertEqual(len(self.errors()), 1, self.errors())
        self.setUp()
        del self.classifier["id"]
        self.assert_caught("classifier", "it has 0")
        for steps in (None, "checkout", {}):
            with self.subTest(steps=steps):
                self.setUp()
                self.lint["steps"] = steps
                self.assert_caught(
                    "classifier", "must start with the fixed checkout"
                )
        self.setUp()
        del self.lint["steps"]
        self.assert_caught("classifier", "must start with the fixed checkout")

    def test_no_classifier_job(self) -> None:
        del self.jobs["lint"]
        self.assert_caught("classifier", "must start with the fixed checkout")
        self.assert_caught("classifier", "must run on `ubuntu-22.04`")

    def test_gate_job_that_calls_a_reusable_workflow(self) -> None:
        # Its `continue-on-error` would be in another file.
        for job_id in ("toolchain-gate", "tidy"):
            with self.subTest(job=job_id):
                self.setUp()
                job = self.jobs[job_id]
                del job["steps"]
                del job["runs-on"]
                job["uses"] = "./.github/workflows/impl.yaml"
                self.assert_caught("masking", f"`{job_id}` calls a reusable")


class OtherNamesTest(WorkflowTest):
    def test_second_job_with_the_required_name(self) -> None:
        for name in (
            "Gate Result",
            "Gate  Result",
            "gate result",
            "GATE RESULT",
            # A no-break space between the words.
            "Gate\u00a0Result",
            "Gate Result (lint)",
            "The Gate Result",
            "'Gate Result'",
            "lint/Gate Result",
            # Punctuation next to the name does not make it another word.
            "Gate Result.",
            "Gate Result-2",
            "(Gate Result)",
        ):
            with self.subTest(name=name):
                self.setUp()
                self.jobs["lint"]["name"] = name
                self.assert_caught("other-job", "job `lint`")

    def test_names_that_only_hold_the_letters_of_the_required_name(
        self,
    ) -> None:
        # The name is looked for as whole words. Upstream's workflow files
        # are read too, and a job of theirs named like one of these must not
        # fail the lint job here. A letter, a digit or an underscore next to
        # the name makes it another word, on either side and in any script.
        for name in (
            "Aggregate Result",
            "Gate Results",
            "Gate Result2",
            "2Gate Result",
            "Gate Result_",
            "_Gate Result",
            "Gate Result\u00e9",
            "\u00e9Gate Result",
        ):
            with self.subTest(name=name):
                self.setUp()
                self.jobs["lint"]["name"] = name
                self.workflows[OTHER_WORKFLOW]["jobs"]["build"]["name"] = name
                self.assertEqual(self.errors(), [])

    def test_copy_of_the_aggregator_in_another_workflow(self) -> None:
        self.workflows[OTHER_WORKFLOW]["jobs"]["build"] = copy.deepcopy(
            self.aggregator
        )
        self.assert_caught("other-job", f"job `build` of {OTHER_WORKFLOW}")

    def test_other_workflow_with_the_required_name(self) -> None:
        self.assertEqual(self.errors(), [])
        self.workflows[OTHER_WORKFLOW]["jobs"]["build"]["name"] = (
            "Gate Result (tests)"
        )
        self.assert_caught("other-job", f"job `build` of {OTHER_WORKFLOW}")

    def test_other_job_name_built_at_run_time(self) -> None:
        for name in (
            "${{ format('{0} {1}', 'Gate', 'Result') }}",
            "${{format('{0} {1}','Gate','Result')}}",
            "Lint ${{ github.event_name }}",
        ):
            with self.subTest(name=name):
                self.setUp()
                self.jobs["tidy"]["name"] = name
                self.assert_caught("other-job", "job `tidy` is an expression")

    def test_dispatch_only_job_name_built_at_run_time(self) -> None:
        self.jobs["autoupdate"]["name"] = "${{ github.event.inputs.mode }}"
        self.assert_caught("other-job", "job `autoupdate` is an expression")

    def test_job_with_the_aggregator_id_in_another_workflow(self) -> None:
        self.workflows[OTHER_WORKFLOW]["jobs"][wiring.AGGREGATOR] = {
            "name": "Gate Result",
            "runs-on": "ubuntu-22.04",
            "steps": [{"run": "true"}],
        }
        self.assert_caught("other-job", OTHER_WORKFLOW)

    def test_job_without_a_name_is_accepted(self) -> None:
        del self.jobs["tidy"]["name"]
        self.assertEqual(self.errors(), [])


class TokenTest(WorkflowTest):
    def test_write_access(self) -> None:
        for permissions in (
            "write-all",
            "read-all",
            None,
            {"contents": "read", "checks": "write"},
            {"contents": "read", "statuses": "write"},
        ):
            with self.subTest(permissions=permissions):
                self.setUp()
                self.gate["permissions"] = permissions
                self.assert_caught("permissions")

    def test_no_permissions_key(self) -> None:
        del self.gate["permissions"]
        self.assert_caught("permissions")

    def test_job_level_permissions(self) -> None:
        # A job the gate waits for, and one it does not.
        for job_id in ("lint", "autoupdate"):
            with self.subTest(job=job_id):
                self.setUp()
                self.jobs[job_id]["permissions"] = {"checks": "write"}
                self.assert_caught("permissions", f"job `{job_id}`")

    def test_workflow_level_defaults_and_env(self) -> None:
        for key, value in (
            ("defaults", {"run": {"shell": "true {0}"}}),
            ("env", {"BASH_ENV": "/tmp/x"}),
        ):
            with self.subTest(key=key):
                self.setUp()
                self.gate[key] = value
                self.assert_caught("script", f"`{key}`")


class TriggersTest(WorkflowTest):
    def setUp(self) -> None:
        super().setUp()
        self.triggers = wiring._triggers(self.gate)
        self.pull_request: dict[str, Any] = self.triggers["pull_request"]

    def test_the_workflow_has_the_fixed_triggers(self) -> None:
        self.assertEqual(
            set(self.triggers), {"pull_request", "workflow_dispatch"}
        )
        self.assertEqual(self.pull_request["branches"], ["trunk"])
        self.assertEqual(
            sorted(self.pull_request["types"]),
            ["opened", "ready_for_review", "reopened", "synchronize"],
        )

    def test_types(self) -> None:
        for kind in ("opened", "synchronize", "reopened", "ready_for_review"):
            with self.subTest(removed=kind):
                self.setUp()
                self.pull_request["types"].remove(kind)
                self.assert_caught("triggers", "`pull_request.types`")
        every = sorted(wiring.PULL_REQUEST_TYPES)
        # The last one holds the four types and one more.
        for types in (["opened", "edited"], "opened", None, [*every, "edited"]):
            with self.subTest(types=types):
                self.setUp()
                self.pull_request["types"] = types
                self.assert_caught("triggers", "`pull_request.types`")
        self.setUp()
        del self.pull_request["types"]
        self.assert_caught("triggers", "`pull_request.types`")
        self.setUp()
        self.pull_request["types"].reverse()
        self.assertEqual(self.errors(), [])

    def test_base_branch(self) -> None:
        # A run against another base would put its `Gate Result` on a commit
        # that a pull request against `trunk` can share.
        for branches in (
            ["trunk", "dev/**"],
            ["**"],
            ["release"],
            [],
            "trunk",
            None,
        ):
            with self.subTest(branches=branches):
                self.setUp()
                self.pull_request["branches"] = branches
                self.assert_caught("triggers", "`pull_request.branches`")
        self.setUp()
        del self.pull_request["branches"]
        self.assert_caught("triggers", "`pull_request.branches`")

    def test_filters(self) -> None:
        for key, value in (
            ("branches-ignore", ["trunk"]),
            ("paths", ["docs/**"]),
            ("paths-ignore", ["**"]),
        ):
            with self.subTest(key=key):
                self.setUp()
                self.pull_request[key] = value
                self.assert_caught("triggers", key)

    def test_other_triggers(self) -> None:
        for event in (
            "pull_request_target",
            "push",
            "schedule",
            "workflow_run",
        ):
            with self.subTest(event=event):
                self.setUp()
                self.triggers[event] = {}
                self.assert_caught("triggers", event)
        for event in ("pull_request", "workflow_dispatch"):
            with self.subTest(removed=event):
                self.setUp()
                del self.triggers[event]
                self.assert_caught("triggers")

    def test_trigger_forms(self) -> None:
        self.assertEqual(wiring._triggers({"on": "push"}), {"push": None})
        self.assertEqual(
            wiring._triggers({True: ["push", "pull_request"]}),
            {"push": None, "pull_request": None},
        )
        self.assertEqual(wiring._triggers({}), {})
        for form in ("pull_request", ["pull_request", "workflow_dispatch"]):
            with self.subTest(form=form):
                self.setUp()
                self.gate[True] = form
                self.assert_caught("triggers")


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

    def test_target(self) -> None:
        for target in ("tag", "push", None):
            with self.subTest(target=target):
                self.ruleset["target"] = target
                self.assert_caught("target")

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

    def test_bypass_actors_missing(self) -> None:
        del self.ruleset["bypass_actors"]
        self.assert_caught("bypass_actors")

    def test_other_branch(self) -> None:
        for include in (
            ["refs/heads/main"],
            ["refs/heads/trunk", "refs/heads/x"],
            [],
        ):
            with self.subTest(include=include):
                self.ruleset["conditions"]["ref_name"]["include"] = include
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
        for methods in (["merge", "squash"], ["squash"], []):
            with self.subTest(methods=methods):
                self.rules["pull_request"]["parameters"][
                    "allowed_merge_methods"
                ] = methods
                self.assert_caught("merge commits")

    def test_required_check_changed(self) -> None:
        parameters = self.rules["required_status_checks"]["parameters"]
        for checks in (
            [],
            [{"context": "Lint", "integration_id": 15368}],
            [{"context": "Gate Result"}],
            [{"context": "Gate  Result", "integration_id": 15368}],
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
        for value in (False, None, "true"):
            with self.subTest(strict=value):
                parameters["strict_required_status_checks_policy"] = value
                self.assert_caught("up to date")


class LiveRulesetTest(unittest.TestCase):
    """The comparison of the record with a ruleset fetched from the API."""

    def setUp(self) -> None:
        # What the API returns: the record's fields among others.
        self.live = {
            **copy.deepcopy(_RULESET),
            "id": 1,
            "node_id": "x",
            "updated_at": "2026-12-07T06:22:04Z",
            "current_user_can_bypass": "never",
        }

    def errors(self) -> list[str]:
        return wiring.compare_with_live(_RULESET, self.live)

    def test_same_ruleset(self) -> None:
        self.assertEqual(self.errors(), [])

    def test_rule_order_does_not_matter(self) -> None:
        self.live["rules"].reverse()
        self.assertEqual(self.errors(), [])

    def test_key_order_does_not_matter(self) -> None:
        for rule in self.live["rules"]:
            if "parameters" in rule:
                rule["parameters"] = dict(reversed(rule["parameters"].items()))
        self.live["conditions"]["ref_name"] = dict(
            reversed(self.live["conditions"]["ref_name"].items())
        )
        self.assertNotEqual(
            json.dumps(self.live["rules"]), json.dumps(_RULESET["rules"])
        )
        self.assertEqual(self.errors(), [])

    def test_field_that_differs(self) -> None:
        for field, value in (
            ("name", "another"),
            ("target", "tag"),
            ("enforcement", "disabled"),
            ("conditions", {"ref_name": {"include": [], "exclude": []}}),
            ("bypass_actors", [{"actor_id": 5}]),
            ("rules", []),
        ):
            with self.subTest(field=field):
                self.setUp()
                self.live[field] = value
                errors = self.errors()
                self.assertEqual(len(errors), 1, errors)
                self.assertTrue(
                    errors[0].startswith(f"[live] `{field}` differs"), errors
                )

    def test_parameter_the_record_lacks(self) -> None:
        rule = next(
            r for r in self.live["rules"] if r["type"] == "pull_request"
        )
        rule["parameters"]["a_new_parameter"] = True
        self.assertTrue(self.errors()[0].startswith("[live] `rules` differs"))

    def test_fetched_without_admin_access(self) -> None:
        for field in wiring.RULESET_FIELDS:
            with self.subTest(field=field):
                self.setUp()
                del self.live[field]
                errors = self.errors()
                self.assertEqual(len(errors), 1, errors)
                self.assertIn(f"has no `{field}`", errors[0])


class CommandLineTest(unittest.TestCase):
    def run_check(self, *args: str) -> subprocess.CompletedProcess[str]:
        return subprocess.run(
            [sys.executable, str(Path(wiring.__file__)), *args],
            capture_output=True,
            text=True,
            check=False,
        )

    def test_checkout(self) -> None:
        done = self.run_check()
        self.assertEqual(done.returncode, 0, done.stderr)
        self.assertIn("check_gate_wiring: OK", done.stdout)
        # The line says what was read, and how many files.
        self.assertIn(
            f"in the {len(_WORKFLOWS)} workflow files holds `Gate Result` as "
            "whole words",
            done.stdout,
        )
        self.assertNotIn("live ruleset", done.stdout)

    def test_print_aggregator(self) -> None:
        done = self.run_check("--print-aggregator")
        self.assertEqual(done.returncode, 0, done.stderr)
        self.assertEqual(done.stdout, wiring.print_aggregator())

    def test_live(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            live = Path(tmp) / "live.json"
            live.write_text(json.dumps(_RULESET), "utf-8")
            done = self.run_check("--live", str(live))
            self.assertEqual(done.returncode, 0, done.stderr)
            self.assertIn("matches the live ruleset", done.stdout)
            live.write_text(
                json.dumps({**_RULESET, "enforcement": "disabled"}), "utf-8"
            )
            done = self.run_check("--live", str(live))
            self.assertEqual(done.returncode, 1, done.stdout)
            self.assertIn("[live] `enforcement` differs", done.stderr)

    def test_a_weak_record_fails(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            repo = Path(tmp)
            (repo / ".github" / "workflows").mkdir(parents=True)
            (repo / "fork" / "ci").mkdir(parents=True)
            (repo / GATE).write_text(yaml.safe_dump(_WORKFLOWS[GATE]), "utf-8")
            record = repo / wiring.RULESET_RECORD
            record.write_text(json.dumps(_RULESET), "utf-8")
            done = self.run_check("--repo", str(repo))
            self.assertEqual(done.returncode, 0, done.stderr)
            record.write_text(
                json.dumps({**_RULESET, "enforcement": "disabled"}), "utf-8"
            )
            done = self.run_check("--repo", str(repo))
            self.assertEqual(done.returncode, 1, done.stdout)
            self.assertIn("[ruleset] enforcement must be `active`", done.stderr)

    def test_print_classifier(self) -> None:
        done = self.run_check("--print-classifier")
        self.assertEqual(done.returncode, 0, done.stderr)
        self.assertEqual(done.stdout, wiring.print_classifier())

    def test_a_broken_checkout_fails(self) -> None:
        broken = copy.deepcopy(_WORKFLOWS[GATE])
        broken["jobs"][wiring.AGGREGATOR]["needs"].remove("tidy")
        with tempfile.TemporaryDirectory() as tmp:
            repo = Path(tmp)
            (repo / ".github" / "workflows").mkdir(parents=True)
            (repo / GATE).write_text(yaml.safe_dump(broken), "utf-8")
            done = self.run_check("--repo", str(repo))
            self.assertEqual(done.returncode, 1, done.stdout)
            self.assertIn("[needs]", done.stderr)
            self.assertIn(
                "[ruleset] fork/ci/trunk_ruleset.json is missing", done.stderr
            )
            # The same directory with the workflow as it is: only the record
            # is missing.
            (repo / GATE).write_text(yaml.safe_dump(_WORKFLOWS[GATE]), "utf-8")
            done = self.run_check("--repo", str(repo))
            self.assertEqual(done.returncode, 1, done.stdout)
            self.assertNotIn("[needs]", done.stderr)


_WORKFLOWS = wiring.load_workflows(REPO)
_RULESET = json.loads((REPO / wiring.RULESET_RECORD).read_text("utf-8"))

if __name__ == "__main__":
    unittest.main()
