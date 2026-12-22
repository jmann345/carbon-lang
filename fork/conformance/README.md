# Execution-conformance harness (the 0.1 arbiter)

<!--
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
-->

This directory is the **arbiter** defined in step 1 of
[`fork/process.md`](../process.md): an executable definition of "done" for the
0.1 milestone. Programs here must **compile, link, and run** with the expected
exit code and output — not just pass golden-dump checks. The scoreboard this
harness emits is the project's progress number.

> **The rule:** a milestone bullet (and any feature work behind it) is only
> "done" when its conformance programs PASS here, on a real toolchain, at
> runtime. No feature is done by assertion — only by scoreboard
> (`fork/process.md`, standing rule 2).

## Running

```sh
# Full run against an installed toolchain tree's `carbon` busybox binary
# (for example an extracted nightly carbon_toolchain tarball):
python3 fork/conformance/runner.py \
    --toolchain /path/to/carbon_toolchain-*/bin/carbon

# Subset by path substring:
python3 fork/conformance/runner.py --toolchain ... --filter types/

# Custom output directory (default: fork/conformance/out):
python3 fork/conformance/runner.py --toolchain ... --out /tmp/conformance-out

# Validate program headers + bullet names without a toolchain:
python3 fork/conformance/runner.py --self-test
```

Pure python3 stdlib; no bazel, no network. Exit code is 1 if a program fails,
unless it fails in the way that its `KNOWN-FAIL` directive says.

Outputs under `--out`:

-   `scoreboard.json` — machine-readable results: per-program statuses and the
    per-bullet rollup (including `NOT-WRITTEN` for every gap-analysis bullet
    that has no program yet).
-   `logs/<name>.log` — command line, stdout, stderr for each failure.
-   `obj/`, `bin/` — kept compile/link artifacts for debugging.

### Toolchain invocation

For each (single-file) program the runner executes (multi-unit program
directories generalize this — see "Multi-unit (split-file) programs" below):

```sh
<carbon> compile [COMPILE-ARGS...] --output=<out>/obj/<name>.o --output-last-input-only <prog>.carbon
<carbon> link --output=<out>/bin/<name> <out>/obj/<name>.o
<out>/bin/<name>     # 30s timeout; exit code + stdout captured
```

This mirrors `toolchain/install/install_test.py` (`run_carbon_test`), the one
upstream test that exercises an installed tree end-to-end. Details that
matter:

-   `--include-carbon-core` is the compile default
    (`toolchain/driver/compile_driver.cpp`), which is what resolves
    `import Core library "io"` against the install tree. Because that adds the
    prelude + Core files as extra compilation units, we pass
    `--output-last-input-only` (as `bazel/carbon_rules/defs.bzl` does) so only
    the program's own object is written, warning-free.
-   `carbon link` builds the Carbon **prelude** runtimes on demand and links
    them automatically (`toolchain/driver/link_driver.cpp`) — but _not_ the
    rest of the Core objects (explicit TODO there). Programs therefore print
    with `Core.Print`/`Core.PrintChar`, which lower inline to
    `printf`/`putchar` (`toolchain/lower/handle_call.cpp`), and avoid
    `Core.PrintStr`, whose body lives in `core/io.impl.carbon` and is only
    linked by the bazel `carbon_binary` rule or the `carbon build` subcommand.
-   The **first** link on a fresh machine builds runtimes (compiler-rt, libc++,
    prelude objects) on demand and can take many minutes; later links hit the
    runtimes cache. Hence the generous default `--link-timeout=1800`.

## Program format

Programs live at `programs/**/*.carbon`. Each is normally a single
self-contained `Main//default` file (no `package`/`library` declaration) with
a `Run` entry point, 10–40 lines, arbitrating **one** concept. (A program
that needs multiple compilation units is a **directory** instead — see
"Multi-unit (split-file) programs" below.) Directives sit in the leading
comment block:

```carbon
// CONFORMANCE-BULLET: <exact bullet text from the table in fork/gap-analysis.md>
// COMPILE-ARGS: <args>        (optional; extra `carbon compile` flags)
// EXPECT-EXIT: <int>          (optional; default 0)
// EXPECT-STDOUT:              (optional; if absent, stdout is unchecked)
//   <literal line 1>
//   <literal line 2>
// SKIP: <reason>              (optional; the runner cannot judge the program)
// KNOWN-FAIL: <status> <reason> (optional; the program shows a defect)
// BUILD-SCRIPT: <script> [args] (optional; an external build arbitrates instead)
```

-   `CONFORMANCE-BULLET` is **required** and must match a first-column cell of
    the "Per-bullet status" table in
    [`fork/gap-analysis.md`](../gap-analysis.md) character-for-character
    (`--self-test` enforces this).
-   `EXPECT-STDOUT` continuation lines are `//` + three spaces + the literal
    expected line; the captured stdout must equal the lines joined with
    newlines (each line newline-terminated). Note `Core.Print(x)` prints
    `<int>\n`.
-   `COMPILE-ARGS` is whitespace-split and inserted into the `carbon compile`
    command line right after `compile` (before the runner's own `--output` /
    `--output-last-input-only` flags). Programs use it to pin a per-program
    compile configuration — for example `--cpp-exceptions=none` for the
    error-handling boundary programs. A program whose flags the driver does not
    know yet is a `KNOWN-FAIL: COMPILE-FAIL` until the flag lands.
-   `KNOWN-FAIL` is for a program that states the right result and does not
    reach it yet: a confirmed defect, or a feature that is not implemented
    (write-tests-first). `<status>` is how it fails (`COMPILE-FAIL`,
    `LINK-FAIL`, `RUN-FAIL`, `OUTPUT-MISMATCH` or `DIFF-MISMATCH`), and
    `<reason>` says what is wrong in the toolchain. The program runs every time.
    As long as it fails like that, its result is `KNOWN-FAIL`, which fails its
    bullet and not the gate. When it passes, the result is `UNEXPECTED-PASS`,
    which fails the gate until the directive is removed, so the change that
    fixes a defect also closes its program. Adding the directive to a program
    that had to pass, or changing its `<status>`, needs an
    `ALLOW-ORACLE-CHANGE:` trailer. `COMPILE-FAIL` and `RUN-FAIL` do not tell a
    crash or a timeout from an ordinary failure; the detail of the result does.
    The program must fail in the same way every time, with and without
    `--optimize=speed`: the gate runs without it, `deep-verify` with it. A
    defect that does not is no known failure: give it a program that shows a
    stable part of it. Both runs use an optimized toolchain without LLVM's
    assertions, so a defect that only an assertion shows belongs in a golden
    test.
-   `SKIP` is only for a program that the runner cannot judge: it cannot run it
    at all, or a review of documents decides its bullet and not its result. One
    that runs and fails is a `KNOWN-FAIL`.
-   `BUILD-SCRIPT` hands the program to an external build system's own script
    instead of the runner's compile/link/run — see "External-build programs
    (BUILD-SCRIPT)" below. The program's body must be byte-identical to a file
    that script builds.

### Multi-unit (split-file) programs

A program that arbitrates cross-file behavior (user-written libraries,
`export`/`export import` chains, cross-file bindings) is a **directory**
under `programs/<category>/` instead of a single file:

```text
programs/code_org/my_program/
    base.carbon        # library unit
    export.carbon      # library unit
    main.carbon        # the MAIN unit — required marker; directives live here
    main.diff.cpp      # optional single-file differential C++ oracle
```

The convention, enforced by discovery (and therefore by `--self-test`):

-   A directory directly containing a `main.carbon` file is **one program**;
    every `*.carbon` directly inside it is one compilation unit of that
    program. The marker is case-sensitive — a `Main.carbon` is not a marker,
    and its directory's files fall to single-file semantics. The program's
    scoreboard path is the directory (for example `code_org/my_program`), and
    the generated table marks it `multi-unit (N units)`.
-   **All directives live in `main.carbon`** (`CONFORMANCE-BULLET`,
    `COMPILE-ARGS`, `EXPECT-*`, `SKIP`, `KNOWN-FAIL` — so they stay in-file
    markers, exactly as for single-file programs). A directive in the leading
    comment block of any other unit is an error, not silently ignored.
-   **Compile order**: library units sorted by filename, `main.carbon` last.
    No numbering convention is needed — command-line order is immaterial to
    import resolution, because `Check::CheckParseTrees` orders units by
    import dependency internally (`toolchain/check/check.cpp`); the fixed
    order only keeps object names, diagnostics, and link lines
    deterministic.
-   **Compilation** mirrors upstream's own multi-unit build rule
    (`bazel/carbon_rules/defs.bzl`). The driver writes only one object per
    invocation — `--output` names the **last** input's object
    (`toolchain/driver/compile_subcommand.cpp`) — so the runner runs one
    `carbon compile` invocation per unit, passing **all** units each time
    with the target unit last, then links all per-unit objects:

    ```sh
    # for each <unit>:
    <carbon> compile [COMPILE-ARGS...] --output=<out>/obj/<name>.<unit>.o \
        --output-last-input-only <other units...> <unit>.carbon
    <carbon> link --output=<out>/bin/<name> <per-unit objects...>
    ```

-   **Fail classes are unchanged**: any unit's compile failure is the
    ordinary `COMPILE-FAIL` (the detail names the failing unit); link, run,
    output, and differential checking work exactly as for single-file
    programs. No new scoreboard statuses exist.
-   **Differential oracle**: `main.diff.cpp` inside the program directory
    (the C++ oracle stays a single file; any other `*.diff.cpp` in the
    directory is an error).
-   Guard rails: the directory must be flat (no subdirectories), must hold
    at least one library unit besides `main.carbon`, and its name must not
    collide with a sibling single-file program's name. `--self-test`
    additionally runs a fixture-based self-check of this discovery logic
    itself (`multi-unit discovery self-check`), so the machinery stays
    covered even while the tree has no multi-unit program.

### External-build programs (BUILD-SCRIPT)

A bullet about build-system integration cannot be arbitrated by compiling one
`.carbon` file: the thing under test is CMake or Make driving the toolchain. A
program carrying `// BUILD-SCRIPT: <script> [args...]` is arbitrated by that
script instead (the two `project/` build-system programs name
`examples/cmake/test.sh`). The script path is relative to the repository root
and its arguments are whitespace-split, like `COMPILE-ARGS`.

The contract, enforced by `execute_program`:

-   The runner issues **no** compile, link or run of its own. It runs the
    script from the repository root with three environment variables:
    `CARBON_TOOLCHAIN` (the toolchain directory — the parent of `bin/carbon`,
    derived from `--toolchain` by probing the same two install-tree layouts
    `find_clangxx` probes, falling back to the binary's own directory when
    neither holds `lib/carbon`), `CARBON` (the `--toolchain` path as given to
    the runner, resolved) and `CARBON_BUILD_DIR` (`<out>/build/<name>`, a
    private directory the script may fill). The script runs under the link
    timeout, because its first `carbon link` builds the runtimes on demand.
    The runner only creates `CARBON_BUILD_DIR`; it persists across runs
    against the same `--out`, so the script owns the reuse rule: every build
    it makes must come from the toolchain of this run, never from a cache left
    by an earlier one (`examples/cmake/test.sh` configures its CMake variants
    with `--fresh` and pins `CARBON=` for its Makefile variant).
-   `EXPECT-EXIT` applies to the script's exit code and `EXPECT-STDOUT` to its
    stdout, unchanged. The script must therefore print only what the programs
    it builds print, with every configure and build message on stderr.
-   **Status mapping uses existing classes only**: exit 2 is `COMPILE-FAIL`
    (configure or compile failed), exit 3 is `LINK-FAIL`, any other exit that
    is not `EXPECT-EXIT` — or a timeout — is `RUN-FAIL` (detail: "build script
    exited with N"), and a stdout mismatch is `OUTPUT-MISMATCH`. The generated
    table marks such a program `external-build`, the scoreboard entry carries
    `"external_build": true`, and the log holds the script's command, stdout
    and stderr.
-   Guard rails (discovery errors, so `--self-test` catches them without a
    toolchain): `BUILD-SCRIPT` cannot combine with `COMPILE-ARGS`, with a
    multi-unit directory program, or with a `.diff.cpp` sibling; the script
    must exist and be executable.
-   **The identity rule** (`--self-test`'s `build-script self-check`): the
    program's body — everything after its leading comment block, so the
    directive header does not count — must be byte-identical to the body of
    exactly one `.carbon` file under the script's directory tree, each file
    stripped of its own leading comment block (the license header). The
    promoted program IS a file the script builds; a retyped or drifted copy
    fails the self-test. `--self-test` also runs three stub fixtures through
    the execution path (a script printing `hi` with the three variables
    asserted, a script exiting 2, a script printing `bye` against an expected
    `hi`).

Never a fake un-SKIP: when the hosted runner cannot run the script (for
example a missing `cmake`), the program fails as `COMPILE-FAIL` with the
script's message in the log, and the honest fallback is a `SKIP` naming the
script, the toolchain version and the observed output — never a body that
prints the expected lines through `carbon compile` alone.

### Differential Carbon-vs-C++ programs

A program `<name>.carbon` may have a sibling file `<name>.diff.cpp`: an
equivalent plain C++17 program. When present, the runner — after the Carbon
binary runs and passes its EXPECT-* checks (which stay authoritative) —
additionally compiles the C++ file with the toolchain's **own** clang++
(`<root>/lib/carbon/llvm/bin/clang++`, the busybox symlink next to
`bin/carbon`; it builds runtimes on demand like `carbon link`, so the C++
compile gets the link timeout), runs it, and requires:

-   C++ exit code == Carbon exit code, and
-   C++ stdout byte-identical to Carbon stdout.

Any divergence (including a C++-side compile failure or timeout) is the
`DIFF-MISMATCH` status. This makes real clang-compiled C++ the oracle for
output values instead of hand-authored `EXPECT-STDOUT` alone — for an
interop-first language, "the Carbon program and the equivalent C++ program
produce byte-identical output" is the honest arbiter, and it catches
wrong-value expectations a program author could bake into `EXPECT-STDOUT`
(fork/ORCHESTRATION.md next-action 6). Differential programs therefore
deliberately omit `EXPECT-STDOUT` and let the C++ side compute the
expectation. Mirror `Core.Print`'s exact lowering in the C++ side:
`printf("%d\n", x)` with the argument as `int`
(toolchain/lower/handle_call.cpp). `--self-test` validates that every
`*.diff.cpp` sits next to its matching `*.carbon` program. The C++ compile
line is exactly `clang++ -std=c++17 -pthread -o <bin> <file>`: `-pthread`
is passed unconditionally because threaded oracles (the F-008 threading
pairs) spawn `std::thread`, and it is neutral for non-threaded oracles
(fork/f008/plan.md §2.5; full-suite neutrality is probe R-8 there).

Statuses per program: `PASS`, `COMPILE-FAIL`, `LINK-FAIL`, `RUN-FAIL`
(crash, timeout, or wrong exit code), `OUTPUT-MISMATCH`, `DIFF-MISMATCH`
(Carbon and differential C++ diverge, or the C++ side fails to build/run),
`KNOWN-FAIL`, `UNEXPECTED-PASS`, `SKIP`.

## Bullet mapping and rollup

Every program names the milestone bullet it arbitrates. The rollup rule:

-   A bullet **PASSes** only if _all_ of its programs pass (skips don't count
    against it, but a bullet with only SKIPs is `SKIP`, not `PASS`).
-   Any program failure makes its bullet **FAIL**, a `KNOWN-FAIL` included.
-   Bullets in the gap-analysis table with no programs are **NOT-WRITTEN** —
    visible debt: growing this suite is a permanent first-class workstream.

Current programs (auto-generated; regenerate with
`python3 fork/conformance/runner.py --update-readme-table` — `--self-test`
fails if this table is stale):

<!-- BEGIN PROGRAM TABLE (generated by runner.py --update-readme-table) -->

| Program | Bullet | Kind |
| --- | --- | --- |
| `code_org/impl_files_impl_defined_fn.carbon` | Code organization: Implementation files | known failure |
| `code_org/impl_files_pair_in_compile.carbon` | Code organization: Implementation files | run |
| `code_org/import_runtime_let` | Code organization: Importing | multi-unit (2 units) |
| `code_org/importing_core_library.carbon` | Code organization: Importing | run |
| `code_org/importing_cpp_header.carbon` | Code organization: Importing | run |
| `code_org/importing_cpp_inline.carbon` | Code organization: Importing | run |
| `code_org/library_multifile_export` | Code organization: Libraries | multi-unit (5 units) |
| `code_org/library_named_import.carbon` | Code organization: Libraries | run |
| `code_org/namespaces.carbon` | Code organization: Namespaces | run |
| `code_org/packages_cross_import.carbon` | Code organization: Packages | run |
| `code_org/packages_restricted_names.carbon` | Code organization: Packages | run |
| `code_org/packages_scope_expr.carbon` | Code organization: Packages | run |
| `control_flow/choice_generic_roundtrip_diff.carbon` | Control flow: matching — sum-type consumption incl. std::variant/std::optional interop | differential |
| `control_flow/choice_payload_roundtrip_diff.carbon` | Control flow: matching — sum-type consumption incl. std::variant/std::optional interop | differential |
| `control_flow/conditions.carbon` | Control flow: conditions | run |
| `control_flow/cpp_sum_type_library` | Control flow: matching — sum-type consumption incl. std::variant/std::optional interop | multi-unit (2 units), differential |
| `control_flow/if_expression_call_arms.carbon` | Control flow: conditions | known failure |
| `control_flow/if_expression_str_and_tuple.carbon` | Control flow: conditions | known failure |
| `control_flow/if_let_let_else.carbon` | Control flow: matching — if-let / let-else combined match+declaration | run |
| `control_flow/loops.carbon` | Control flow: loops incl. range-based and C/C++ loop equivalents | run |
| `control_flow/match_bool.carbon` | Control flow: matching — good switch equivalents | run |
| `control_flow/match_core_optional_diff.carbon` | Control flow: matching — sum-type consumption incl. std::variant/std::optional interop | known failure, differential |
| `control_flow/match_global_choice_payload.carbon` | Control flow: matching — good switch equivalents | run |
| `control_flow/match_global_runtime_let.carbon` | Control flow: matching — sum-type consumption incl. std::variant/std::optional interop | run |
| `control_flow/match_guard_binding.carbon` | Control flow: matching — good switch equivalents | run |
| `control_flow/match_guard_diff.carbon` | Control flow: matching — good switch equivalents | differential |
| `control_flow/match_guarded_default.carbon` | Control flow: matching — good switch equivalents | run |
| `control_flow/match_irrefutable_no_default.carbon` | Control flow: matching — good switch equivalents | run |
| `control_flow/match_no_fallthrough.carbon` | Control flow: matching — good switch equivalents | run |
| `control_flow/match_payload_literal.carbon` | Control flow: matching — sum-type consumption incl. std::variant/std::optional interop | run |
| `control_flow/match_position.carbon` | Control flow: matching — good switch equivalents | run |
| `control_flow/match_single_alternative.carbon` | Control flow: matching — sum-type consumption incl. std::variant/std::optional interop | run |
| `control_flow/match_std_optional_diff.carbon` | Control flow: matching — sum-type consumption incl. std::variant/std::optional interop | differential |
| `control_flow/match_std_variant_diff.carbon` | Control flow: matching — sum-type consumption incl. std::variant/std::optional interop | differential |
| `control_flow/match_struct_destructure.carbon` | Control flow: matching — good switch equivalents | run |
| `control_flow/match_sum_type_payload.carbon` | Control flow: matching — sum-type consumption incl. std::variant/std::optional interop | run |
| `control_flow/match_switch.carbon` | Control flow: matching — good switch equivalents | run |
| `control_flow/match_switch_diff.carbon` | Control flow: matching — good switch equivalents | differential |
| `control_flow/match_tuple_case_diff.carbon` | Control flow: matching — good switch equivalents | differential |
| `control_flow/match_var_ref_binding.carbon` | Control flow: matching — good switch equivalents | run |
| `control_flow/range_iter_diff.carbon` | Control flow: loops incl. range-based and C/C++ loop equivalents | differential |
| `control_flow/while_let.carbon` | Control flow: matching — if-let / let-else combined match+declaration | run |
| `control_flow/while_true_returns.carbon` | Control flow: loops incl. range-based and C/C++ loop equivalents | known failure |
| `error_handling/control_flow_constructs.carbon` | Error handling: dedicated control flow constructs | run |
| `error_handling/cpp_exception_catch_diff.carbon` | Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions) | differential |
| `error_handling/cpp_exception_interop.carbon` | Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions) | run |
| `error_handling/cpp_exception_rethrow_export.carbon` | Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions) | run |
| `error_handling/cpp_exceptions_auto_catch.carbon` | Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions) | run |
| `error_handling/cpp_exceptions_fence_terminate.carbon` | Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions) | run |
| `error_handling/cpp_exceptions_fence_value_diff.carbon` | Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions) | differential |
| `error_handling/cpp_exceptions_none_mode.carbon` | Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions) | run |
| `error_handling/cpp_expected_export.carbon` | Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions) | run |
| `error_handling/cpp_expected_header_api.carbon` | Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions) | run |
| `error_handling/optional_try.carbon` | Error handling: dedicated control flow constructs | run |
| `error_handling/question_generic_diff.carbon` | Error handling: dedicated control flow constructs | differential |
| `error_handling/question_generic_thread_diff.carbon` | Error handling: dedicated control flow constructs | differential |
| `error_handling/question_propagation_diff.carbon` | Error handling: dedicated control flow constructs | differential |
| `error_handling/result_enum_error.carbon` | Error handling: dedicated control flow constructs | known failure |
| `error_handling/result_leading_period.carbon` | Error handling: dedicated control flow constructs | known failure |
| `error_handling/result_prelude_diff.carbon` | Error handling: dedicated control flow constructs | differential |
| `error_handling/run_result_failure.carbon` | Error handling: dedicated control flow constructs | run |
| `error_handling/run_result_success.carbon` | Error handling: dedicated control flow constructs | run |
| `functions/forward_decl.carbon` | Functions: separate declaration and definition | run |
| `functions/overloading_cross_library` | Functions: function overloading (Carbon-native) | multi-unit (3 units) |
| `functions/overloading_default_values.carbon` | Functions: function overloading (Carbon-native) | run |
| `functions/overloading_default_values_diff.carbon` | Functions: function overloading (Carbon-native) | differential |
| `functions/overloading_generic.carbon` | Functions: function overloading (Carbon-native) | run |
| `functions/overloading_generic_class.carbon` | Functions: function overloading (Carbon-native) | run |
| `functions/overloading_methods.carbon` | Functions: function overloading (Carbon-native) | run |
| `functions/overloading_native.carbon` | Functions: function overloading (Carbon-native) | run |
| `generics/call_interface.carbon` | Generics: Checked generics | known failure |
| `generics/checked_generics.carbon` | Generics: Checked generics | run |
| `generics/for_over_generic_array.carbon` | Generics: Checked generics | known failure |
| `generics/generic_class.carbon` | Generics: generic functions and types | run |
| `generics/generic_class_literal_field_call.carbon` | Generics: generic functions and types | known failure |
| `generics/generic_class_method_literal.carbon` | Generics: generic functions and types | known failure |
| `generics/generic_returned_var.carbon` | Generics: generic functions and types | known failure |
| `generics/interface_default_let.carbon` | Generics: Checked generics | known failure |
| `generics/interface_requires_interface.carbon` | Generics: Checked generics | known failure |
| `generics/structural_conformance.carbon` | Generics: Template-style structural conformance to nominal constraints | run |
| `generics/structural_conformance_checked_caller.carbon` | Generics: Template-style structural conformance to nominal constraints | run |
| `generics/template_literal_variable.carbon` | Generics: Integrated templates | known failure |
| `generics/templates_constant_elements.carbon` | Generics: Integrated templates | run |
| `generics/templates_constraint_lookup.carbon` | Generics: Integrated templates | run |
| `generics/templates_deduce_class_args.carbon` | Generics: Integrated templates | run |
| `generics/templates_dependent_call.carbon` | Generics: Integrated templates | run |
| `generics/templates_dependent_index.carbon` | Generics: Integrated templates | run |
| `generics/templates_dependent_member.carbon` | Generics: Integrated templates | run |
| `generics/templates_dependent_pointer.carbon` | Generics: Integrated templates | run |
| `generics/templates_dependent_var.carbon` | Generics: Integrated templates | run |
| `generics/templates_for_dependent_range.carbon` | Generics: Integrated templates | run |
| `generics/templates_match_dependent_choice.carbon` | Generics: Integrated templates | known failure |
| `generics/templates_return_aggregates_diff.carbon` | Generics: Integrated templates | differential |
| `generics/templates_type_param.carbon` | Generics: Integrated templates | run |
| `generics/templates_value_param.carbon` | Generics: Integrated templates | run |
| `generics/variadics_and_or.carbon` | Generics: Definition-checked variadics | known failure |
| `generics/variadics_arg_order.carbon` | Generics: Definition-checked variadics | run |
| `generics/variadics_each.carbon` | Generics: Definition-checked variadics | run |
| `generics/variadics_empty_pack.carbon` | Generics: Definition-checked variadics | run |
| `generics/variadics_expand_tuple.carbon` | Generics: Definition-checked variadics | known failure |
| `generics/variadics_expansion_args.carbon` | Generics: Definition-checked variadics | run |
| `generics/variadics_fixed_params.carbon` | Generics: Definition-checked variadics | run |
| `generics/variadics_for_statement.carbon` | Generics: Definition-checked variadics | known failure |
| `generics/variadics_forward.carbon` | Generics: Definition-checked variadics | run |
| `generics/variadics_generic_element.carbon` | Generics: Definition-checked variadics | run |
| `generics/variadics_hetero_digits_diff.carbon` | Generics: Definition-checked variadics | differential |
| `generics/variadics_hetero_empty.carbon` | Generics: Definition-checked variadics | run |
| `generics/variadics_hetero_forward.carbon` | Generics: Definition-checked variadics | run |
| `generics/variadics_min.carbon` | Generics: Definition-checked variadics | run |
| `generics/variadics_no_copy.carbon` | Generics: Definition-checked variadics | run |
| `generics/variadics_padded_element.carbon` | Generics: Definition-checked variadics | run |
| `generics/variadics_strcat.carbon` | Generics: Definition-checked variadics | run |
| `generics/variadics_sum_diff.carbon` | Generics: Definition-checked variadics | differential |
| `generics/variadics_tuple_param.carbon` | Generics: Definition-checked variadics | run |
| `generics/where_impls_ordered.carbon` | Generics: Checked generics | known failure |
| `interop/cpp_adapter_across_libraries` | Type system: C++ interop — importing C++ types / exporting Carbon types | known failure, multi-unit (2 units) |
| `interop/cpp_adl_swap_diff.carbon` | Functions: C++ interop — open overload sets as extension points (swap etc.) | differential |
| `interop/cpp_adl_swap_extension_point.carbon` | Functions: C++ interop — open overload sets as extension points (swap etc.) | run |
| `interop/cpp_assign_template_diff.carbon` | Type system: C++ interop — synthesizing Carbon overloads for imported C++ types | differential |
| `interop/cpp_assign_with_generic_diff.carbon` | Type system: C++ interop — synthesizing Carbon overloads for imported C++ types | differential |
| `interop/cpp_atomic_carbon_class_diff.carbon` | C++ interop: threading, atomics, memory model, synchronization | differential |
| `interop/cpp_atomic_global_counter_diff.carbon` | C++ interop: threading, atomics, memory model, synchronization | differential |
| `interop/cpp_builtin_function_call.carbon` | Functions: C++ interop — importing/calling C++ functions and methods | known failure |
| `interop/cpp_call_in_generic_without_cpp` | Generics: C++ interop — importing C++ templates, instantiating on Carbon types | known failure, multi-unit (2 units) |
| `interop/cpp_call_in_imported_generic` | Generics: C++ interop — importing C++ templates, instantiating on Carbon types | known failure, multi-unit (2 units) |
| `interop/cpp_compat_long_adapters.carbon` | Stdlib C++ interop: transparent fundamental-type mapping | run |
| `interop/cpp_concept_export_predicate.carbon` | Generics: C++ interop — C++20 concepts <-> named predicates mapping | known failure |
| `interop/cpp_concept_export_satisfied.carbon` | Generics: C++ interop — C++20 concepts <-> named predicates mapping | run |
| `interop/cpp_concept_import_predicate.carbon` | Generics: C++ interop — C++20 concepts <-> named predicates mapping | run |
| `interop/cpp_const_element_operators.carbon` | Functions: C++ interop — importing/calling C++ functions and methods | known failure |
| `interop/cpp_const_string_to_str.carbon` | Stdlib C++ interop: transparent non-owning string mapping | known failure |
| `interop/cpp_constexpr_object.carbon` | Type system: C++ interop — importing C++ types / exporting Carbon types | known failure |
| `interop/cpp_constructor_with_carbon_global.carbon` | Type system: C++ interop — importing C++ types / exporting Carbon types | known failure |
| `interop/cpp_conversion_function_to_derived.carbon` | Type system: C++ interop — importing C++ types / exporting Carbon types | known failure |
| `interop/cpp_export_function.carbon` | Functions: C++ interop — exporting Carbon functions/methods to C++ | run |
| `interop/cpp_export_method.carbon` | Functions: C++ interop — exporting Carbon functions/methods to C++ | run |
| `interop/cpp_export_overload_set.carbon` | Functions: function overloading (Carbon-native) | run |
| `interop/cpp_export_overload_set_divergence.carbon` | Functions: function overloading (Carbon-native) | run |
| `interop/cpp_export_override_method.carbon` | Functions: C++ interop — exporting Carbon functions/methods to C++ | known failure |
| `interop/cpp_extern_array_redeclared.carbon` | Type system: C++ interop — importing C++ types / exporting Carbon types | known failure |
| `interop/cpp_fundamental_types.carbon` | Stdlib C++ interop: transparent fundamental-type mapping | run |
| `interop/cpp_generic_export_deduced_builtin.carbon` | Generics: C++ interop — exporting Carbon templates/checked generics as C++ templates | run |
| `interop/cpp_generic_export_interface_dispatch.carbon` | Generics: C++ interop — exporting Carbon templates/checked generics as C++ templates | run |
| `interop/cpp_generic_export_method.carbon` | Generics: C++ interop — exporting Carbon templates/checked generics as C++ templates | known failure |
| `interop/cpp_generic_export_nontype_class.carbon` | Generics: C++ interop — exporting Carbon templates/checked generics as C++ templates | run |
| `interop/cpp_generic_export_nontype_param.carbon` | Generics: C++ interop — exporting Carbon templates/checked generics as C++ templates | run |
| `interop/cpp_global_fields_diff.carbon` | Type system: C++ interop — importing C++ types / exporting Carbon types | differential |
| `interop/cpp_global_object_fields.carbon` | Type system: C++ interop — importing C++ types / exporting Carbon types | run |
| `interop/cpp_inherited_constructor.carbon` | Type system: C++ interop — importing C++ types / exporting Carbon types | known failure |
| `interop/cpp_iostream.carbon` | Functions: C++ interop — importing/calling C++ functions and methods | run |
| `interop/cpp_iterate_generic_adl_range.carbon` | Stdlib C++ interop: transparent iteration-abstraction mapping | run |
| `interop/cpp_iterate_generic_member_range.carbon` | Stdlib C++ interop: transparent iteration-abstraction mapping | run |
| `interop/cpp_iterate_sentinel_range_for.carbon` | Stdlib C++ interop: transparent iteration-abstraction mapping | run |
| `interop/cpp_local_function_callback.carbon` | Functions: C++ interop — exporting Carbon functions/methods to C++ | known failure |
| `interop/cpp_nullable_derived_to_base.carbon` | Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping | known failure |
| `interop/cpp_operator_assign_copy_move.carbon` | Type system: C++ interop — synthesizing Carbon overloads for imported C++ types | run |
| `interop/cpp_operator_export.carbon` | Type system: C++ interop — exporting Carbon operator overloads into C++ | run |
| `interop/cpp_operator_export_compare.carbon` | Type system: C++ interop — exporting Carbon operator overloads into C++ | run |
| `interop/cpp_operator_export_compound.carbon` | Type system: C++ interop — exporting Carbon operator overloads into C++ | run |
| `interop/cpp_operator_export_subscript.carbon` | Type system: C++ interop — exporting Carbon operator overloads into C++ | run |
| `interop/cpp_operator_export_unary.carbon` | Type system: C++ interop — exporting Carbon operator overloads into C++ | run |
| `interop/cpp_operator_import_arithmetic.carbon` | Type system: C++ interop — synthesizing Carbon overloads for imported C++ types | run |
| `interop/cpp_operator_import_assignment.carbon` | Type system: C++ interop — synthesizing Carbon overloads for imported C++ types | run |
| `interop/cpp_operator_import_compare.carbon` | Type system: C++ interop — synthesizing Carbon overloads for imported C++ types | run |
| `interop/cpp_operator_import_dereference.carbon` | Type system: C++ interop — synthesizing Carbon overloads for imported C++ types | known failure |
| `interop/cpp_overload_set_by_type.carbon` | Functions: C++ interop — importing C++ overload sets | run |
| `interop/cpp_overload_set_default_args.carbon` | Functions: C++ interop — importing C++ overload sets | run |
| `interop/cpp_overload_set_literals.carbon` | Functions: C++ interop — importing C++ overload sets | run |
| `interop/cpp_override_across_libraries` | Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping | known failure, multi-unit (2 units) |
| `interop/cpp_range_adl_begin_end_iterate.carbon` | Functions: C++ interop — open overload sets as extension points (swap etc.) | run |
| `interop/cpp_range_member_begin_end_iterate.carbon` | Functions: C++ interop — open overload sets as extension points (swap etc.) | run |
| `interop/cpp_range_unordered_containers.carbon` | Stdlib C++ interop: transparent iteration-abstraction mapping | known failure |
| `interop/cpp_range_vector_cpp20.carbon` | Stdlib C++ interop: transparent iteration-abstraction mapping | known failure |
| `interop/cpp_rvalue_reference_result.carbon` | Functions: C++ interop — importing/calling C++ functions and methods | known failure |
| `interop/cpp_span_roundtrip_diff.carbon` | Stdlib C++ interop: transparent non-owning contiguous container mapping (incl. owning->view) | differential |
| `interop/cpp_span_view.carbon` | Stdlib C++ interop: transparent non-owning contiguous container mapping (incl. owning->view) | run |
| `interop/cpp_span_write_through_diff.carbon` | Stdlib C++ interop: transparent non-owning contiguous container mapping (incl. owning->view) | differential |
| `interop/cpp_std_builtin_functions_diff.carbon` | Functions: C++ interop — importing/calling C++ functions and methods | differential |
| `interop/cpp_std_move_call.carbon` | Generics: C++ interop — importing C++ templates, instantiating on Carbon types | run |
| `interop/cpp_string_literal_argument.carbon` | Functions: C++ interop — importing/calling C++ functions and methods | known failure |
| `interop/cpp_structural_conformance.carbon` | Generics: Template-style structural conformance to nominal constraints | run |
| `interop/cpp_sum_type_roundtrip_diff.carbon` | Control flow: matching — sum-type consumption incl. std::variant/std::optional interop | differential |
| `interop/cpp_template_builtins.carbon` | Generics: C++ interop — importing C++ templates, instantiating on Carbon types | run |
| `interop/cpp_template_carbon_class.carbon` | Generics: C++ interop — importing C++ templates, instantiating on Carbon types | run |
| `interop/cpp_template_carbon_generic_spec.carbon` | Generics: C++ interop — importing C++ templates, instantiating on Carbon types | run |
| `interop/cpp_template_fn_symbolic.carbon` | Generics: C++ interop — importing C++ templates, instantiating on Carbon types | run |
| `interop/cpp_template_nested_symbolic.carbon` | Generics: C++ interop — importing C++ templates, instantiating on Carbon types | run |
| `interop/cpp_template_on_carbon_generic.carbon` | Type system: C++ interop — importing C++ types / exporting Carbon types | run |
| `interop/cpp_template_spec_roundtrip.carbon` | Generics: C++ interop — importing C++ templates, instantiating on Carbon types | run |
| `interop/cpp_template_symbolic_arg.carbon` | Generics: C++ interop — importing C++ templates, instantiating on Carbon types | run |
| `interop/cpp_template_symbolic_diff.carbon` | Generics: C++ interop — importing C++ templates, instantiating on Carbon types | differential |
| `interop/cpp_template_two_specifics.carbon` | Generics: C++ interop — importing C++ templates, instantiating on Carbon types | run |
| `interop/cpp_thread_carbon_fn_diff.carbon` | C++ interop: threading, atomics, memory model, synchronization | differential |
| `interop/cpp_thread_condvar_diff.carbon` | C++ interop: threading, atomics, memory model, synchronization | differential |
| `interop/cpp_thread_mutex_raii.carbon` | C++ interop: threading, atomics, memory model, synchronization | run |
| `interop/cpp_threading_atomics.carbon` | C++ interop: threading, atomics, memory model, synchronization | run |
| `interop/cpp_type_export_carbon_class.carbon` | Type system: C++ interop — importing C++ types / exporting Carbon types | run |
| `interop/cpp_type_export_destroyed_once.carbon` | Type system: C++ interop — importing C++ types / exporting Carbon types | known failure |
| `interop/cpp_type_import_class_enum.carbon` | Type system: C++ interop — importing C++ types / exporting Carbon types | run |
| `interop/cpp_var_template_runtime.carbon` | Generics: C++ interop — importing C++ templates, instantiating on Carbon types | run |
| `interop/cpp_virtual_destructor_of_base.carbon` | Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping | run |
| `interop/cpp_virtual_destructor_slots.carbon` | Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping | run |
| `interop/cpp_virtual_new_carbon_virtual.carbon` | Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping | run |
| `interop/inherit_carbon_extends_cpp.carbon` | Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping | run |
| `interop/inherit_carbon_root_virtual_from_cpp.carbon` | Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping | known failure |
| `interop/inherit_cpp_abstract_base.carbon` | Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping | known failure |
| `interop/inherit_cpp_extends_carbon.carbon` | Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping | run |
| `interop/inherit_cpp_override_reference_result.carbon` | Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping | known failure |
| `interop/inherit_multiple_bases.carbon` | Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping | run |
| `interop/inherit_virtual_base.carbon` | Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping | run |
| `interop/inherit_virtual_base_paths.carbon` | Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping | run |
| `interop/string_view_cpp_to_str.carbon` | Stdlib C++ interop: transparent non-owning string mapping | run |
| `interop/string_view_str_to_cpp.carbon` | Stdlib C++ interop: transparent non-owning string mapping | run |
| `project/cmake_build_integration.carbon` | Project: CMake build-system integration plus Make documentation | external-build |
| `project/design_docs_aliases.carbon` | Code organization: Namespaces | run |
| `project/design_docs_assignment.carbon` | Type system: User-defined types (classes) | run |
| `project/design_docs_carbon_from_cpp.carbon` | Functions: C++ interop — exporting Carbon functions/methods to C++ | run |
| `project/design_docs_compile_time.carbon` | Generics: generic functions and types | run |
| `project/design_docs_cpp_constructors.carbon` | Functions: C++ interop — importing/calling C++ functions and methods | run |
| `project/design_docs_cpp_enums.carbon` | Type system: C++ interop — importing C++ types / exporting Carbon types | run |
| `project/design_docs_cpp_globals.carbon` | Type system: C++ interop — importing C++ types / exporting Carbon types | run |
| `project/design_docs_cpp_inline.carbon` | Code organization: Importing | run |
| `project/design_docs_cpp_integers.carbon` | Stdlib C++ interop: transparent fundamental-type mapping | run |
| `project/design_docs_cpp_members.carbon` | Type system: C++ interop — importing C++ types / exporting Carbon types | run |
| `project/design_docs_cpp_operators.carbon` | Type system: C++ interop — synthesizing Carbon overloads for imported C++ types | run |
| `project/design_docs_cpp_pointers.carbon` | Stdlib: pointer types | run |
| `project/design_docs_cpp_ranges.carbon` | Stdlib C++ interop: transparent iteration-abstraction mapping | run |
| `project/design_docs_cpp_struct_literals.carbon` | Type system: C++ interop — importing C++ types / exporting Carbon types | run |
| `project/design_docs_cpp_templates.carbon` | Generics: C++ interop — importing C++ templates, instantiating on Carbon types | run |
| `project/design_docs_cpp_threads.carbon` | C++ interop: threading, atomics, memory model, synchronization | run |
| `project/design_docs_match.carbon` | Control flow: matching — good switch equivalents | run |
| `project/design_docs_placeholders.carbon` | Goal: design docs documented, cohesive, understandable without placeholders | SKIP |
| `project/design_docs_statements.carbon` | Control flow: loops incl. range-based and C/C++ loop equivalents | run |
| `project/design_docs_templates.carbon` | Generics: Integrated templates | run |
| `project/dropin_clang_cpp_toolchain.carbon` | Project: toolchain drop-in usage as Clang C++ toolchain with common Make/CMake build systems | run |
| `project/dropin_clang_make_cmake.carbon` | Project: toolchain drop-in usage as Clang C++ toolchain with common Make/CMake build systems | external-build |
| `project/evaluator_docs_getting_started.carbon` | Project: basic evaluator documentation (getting started to FAQs) | run |
| `project/evaluator_tutorial_choice_match.carbon` | Project: basic evaluator documentation (getting started to FAQs) | run |
| `project/evaluator_tutorial_classes.carbon` | Project: basic evaluator documentation (getting started to FAQs) | run |
| `project/evaluator_tutorial_cpp_library.carbon` | Project: basic evaluator documentation (getting started to FAQs) | external-build |
| `project/evaluator_tutorial_errors.carbon` | Project: basic evaluator documentation (getting started to FAQs) | run |
| `project/evaluator_tutorial_functions.carbon` | Project: basic evaluator documentation (getting started to FAQs) | run |
| `project/evaluator_tutorial_generics.carbon` | Project: basic evaluator documentation (getting started to FAQs) | run |
| `project/evaluator_tutorial_hello.carbon` | Project: basic evaluator documentation (getting started to FAQs) | run |
| `project/evaluator_tutorial_interop_call_carbon.carbon` | Project: basic evaluator documentation (getting started to FAQs) | run |
| `project/evaluator_tutorial_interop_use_cpp.carbon` | Project: basic evaluator documentation (getting started to FAQs) | run |
| `project/evaluator_tutorial_package` | Project: basic evaluator documentation (getting started to FAQs) | multi-unit (3 units) |
| `project/most_features_auto_local.carbon` | Project: toolchain implements most 0.1 language features incl. C++ interop without undermining evaluation | known failure |
| `project/most_features_interop_matrix.carbon` | Project: toolchain implements most 0.1 language features incl. C++ interop without undermining evaluation | run |
| `project/most_features_language_matrix.carbon` | Project: toolchain implements most 0.1 language features incl. C++ interop without undermining evaluation | run |
| `project/most_features_missing_match.carbon` | Project: toolchain implements most 0.1 language features incl. C++ interop without undermining evaluation | run |
| `project/run_exit_code.carbon` | Project: installs on Windows, macOS, and Linux and builds working programs | run |
| `project/safe_carbon_design.carbon` | Project: detailed and concrete design for safe Carbon (type/init/spatial/temporal/mutation + safe-Rust-interop analysis) | SKIP |
| `project/safety_strategy_doc.carbon` | Project: detailed safety strategy | SKIP |
| `stdlib/arith_widths_diff.carbon` | Stdlib: fundamental types (bool, iN, fN) | differential |
| `stdlib/assign_builtin_generic_diff.carbon` | Stdlib: interfaces powering language syntax (operators, conversions) | differential |
| `stdlib/assign_with_diff.carbon` | Stdlib: interfaces powering language syntax (operators, conversions) | differential |
| `stdlib/char_digit_from_literal.carbon` | Stdlib: fundamental types (bool, iN, fN) | known failure |
| `stdlib/char_plus_integer_literal.carbon` | Stdlib: fundamental types (bool, iN, fN) | known failure |
| `stdlib/conversion_interfaces.carbon` | Stdlib: interfaces powering language syntax (operators, conversions) | run |
| `stdlib/float_mixed_operand_order.carbon` | Stdlib: fundamental types (bool, iN, fN) | run |
| `stdlib/float_mixed_operands_diff.carbon` | Stdlib: fundamental types (bool, iN, fN) | differential |
| `stdlib/fundamental_types.carbon` | Stdlib: fundamental types (bool, iN, fN) | run |
| `stdlib/iterate_interface.carbon` | Stdlib: interfaces powering language syntax (operators, conversions) | run |
| `stdlib/operator_interfaces.carbon` | Stdlib: interfaces powering language syntax (operators, conversions) | run |
| `stdlib/optional_basic.carbon` | Stdlib: Optional | run |
| `stdlib/optional_bool.carbon` | Stdlib: Optional | run |
| `stdlib/optional_compare_diff.carbon` | Stdlib: Optional | differential |
| `stdlib/optional_compare_generic.carbon` | Stdlib: Optional | run |
| `stdlib/optional_compare_in_place.carbon` | Stdlib: Optional | run |
| `stdlib/optional_compare_payload.carbon` | Stdlib: Optional | run |
| `stdlib/optional_cpp_class_destroy.carbon` | Stdlib: Optional | run |
| `stdlib/optional_destroy_diff.carbon` | Stdlib: Optional | differential |
| `stdlib/optional_destroys_value.carbon` | Stdlib: Optional | run |
| `stdlib/optional_from_literal.carbon` | Stdlib: Optional | known failure |
| `stdlib/optional_get_empty_fail_stop.carbon` | Stdlib: Optional | run |
| `stdlib/optional_missing_ops.carbon` | Stdlib: Optional | run |
| `stdlib/optional_nested_pointer.carbon` | Stdlib: Optional | run |
| `stdlib/optional_pointer_compare.carbon` | Stdlib: Optional | run |
| `stdlib/optional_pointer_get_empty_fail_stop.carbon` | Stdlib: Optional | run |
| `stdlib/optional_pointer_niche.carbon` | Stdlib: Optional | run |
| `stdlib/pointer_eq_diff.carbon` | Stdlib: pointer types | differential |
| `stdlib/pointers.carbon` | Stdlib: pointer types | run |
| `stdlib/shift_count_other_type.carbon` | Stdlib: fundamental types (bool, iN, fN) | known failure |
| `stdlib/slices_basic.carbon` | Stdlib: Slices | run |
| `stdlib/slices_bounds_fail_stop.carbon` | Stdlib: Slices | run |
| `stdlib/slices_heap_buf.carbon` | Stdlib: Slices | run |
| `stdlib/slices_write_through.carbon` | Stdlib: Slices | run |
| `stdlib/string_basic.carbon` | Stdlib: String and string-literal types | run |
| `stdlib/string_buf_lifetime.carbon` | Stdlib: String and string-literal types | run |
| `stdlib/string_concat_loop.carbon` | Stdlib: String and string-literal types | run |
| `stdlib/string_missing_ops.carbon` | Stdlib: String and string-literal types | run |
| `stdlib/string_ordering_diff.carbon` | Stdlib: String and string-literal types | differential |
| `stdlib/string_subscripts.carbon` | Stdlib: String and string-literal types | run |
| `stdlib/struct_copy.carbon` | Stdlib: tuple/array library parts | known failure |
| `stdlib/struct_equality.carbon` | Stdlib: tuple/array library parts | known failure |
| `stdlib/tuple_copy_variadic.carbon` | Stdlib: tuple/array library parts | run |
| `stdlib/tuple_eq_diff.carbon` | Stdlib: tuple/array library parts | differential |
| `stdlib/tuple_eq_literal.carbon` | Stdlib: tuple/array library parts | known failure |
| `stdlib/tuple_impl_generic.carbon` | Stdlib: tuple/array library parts | run |
| `stdlib/tuple_ordered_diff.carbon` | Stdlib: tuple/array library parts | differential |
| `stdlib/tuples_arrays_structs.carbon` | Stdlib: tuple/array library parts | run |
| `types/abstract_base_concrete_class.carbon` | Type system: Virtual dispatch | known failure |
| `types/assign_from_own_elements.carbon` | Type system: User-defined types (classes) | known failure |
| `types/choice_array_index.carbon` | Type system: Sum types (discriminated unions) | known failure |
| `types/choice_basic.carbon` | Type system: Sum types (discriminated unions) | run |
| `types/choice_discriminant_diff.carbon` | Type system: Sum types (discriminated unions) | differential |
| `types/choice_generic_diff.carbon` | Type system: Sum types (discriminated unions) | differential |
| `types/choice_generic_roundtrip.carbon` | Type system: Sum types (discriminated unions) | run |
| `types/choice_payload_construct.carbon` | Type system: Sum types (discriminated unions) | run |
| `types/choice_payload_tuple_and_str.carbon` | Type system: Sum types (discriminated unions) | known failure |
| `types/choice_pointer_to_self.carbon` | Type system: Sum types (discriminated unions) | known failure |
| `types/class_assign_destroys_old_value.carbon` | Type system: User-defined types (classes) | known failure |
| `types/class_method_var_self.carbon` | Type system: User-defined types (classes) | known failure |
| `types/classes.carbon` | Type system: User-defined types (classes) | run |
| `types/const_variable_from_literal.carbon` | Type system: User-defined types (classes) | known failure |
| `types/derived_literal_argument.carbon` | Type system: Single inheritance | known failure |
| `types/inheritance.carbon` | Type system: Single inheritance | run |
| `types/operator_compound_assign_default.carbon` | Type system: Operator overloading | known failure |
| `types/operator_overloading.carbon` | Type system: Operator overloading | run |
| `types/operator_overloading_diff.carbon` | Type system: Operator overloading | differential |
| `types/tuple_from_global_elements.carbon` | Stdlib: tuple/array library parts | known failure |
| `types/union_basic.carbon` | Type system: Unions (un-discriminated) + C++ union mapping | run |
| `types/union_cpp_export.carbon` | Type system: Unions (un-discriminated) + C++ union mapping | run |
| `types/union_cpp_import.carbon` | Type system: Unions (un-discriminated) + C++ union mapping | run |
| `types/union_pun_diff.carbon` | Type system: Unions (un-discriminated) + C++ union mapping | differential |
| `types/virtual_dispatch.carbon` | Type system: Virtual dispatch | run |
| `types/virtual_dispatch_diff.carbon` | Type system: Virtual dispatch | differential |

<!-- END PROGRAM TABLE -->

Known intentional limitation: `types/choice_basic.carbon` arbitrates only the
working slice of its (PARTIAL) bullet — parameterless choice declaration and
binding. `match` over a choice is 100% stubbed in `check/handle_match.cpp`
and choice types have no `==`; the program's header documents this. Extend it
when match semantics (workstream W4) and choice payloads (W5) land.

## Adding programs

1.  Copy the bullet text exactly from the gap-analysis table.
2.  Derive syntax from working code in the repository (`examples/advent2024/`,
    `examples/*.carbon`, `toolchain/*/testdata/`,
    `toolchain/install/install_test.py`) — never from design docs alone.
3.  Keep one concept per program; make output observable by way of
    `Core.Print`/`Core.PrintChar`/exit codes (or `Cpp.std.cout` for interop
    programs).
4.  For already-working behavior with a natural C++ counterpart, prefer a
    differential pair: add `<name>.diff.cpp` next to the program and omit
    `EXPECT-STDOUT` so the C++ side is the oracle (see "Differential
    Carbon-vs-C++ programs" above).
5.  Only reach for a multi-unit program directory when the concept under
    arbitration **is** cross-file (see "Multi-unit (split-file) programs"
    above); everything else stays single-file.
6.  Run `python3 fork/conformance/runner.py --self-test`, then a full run.
