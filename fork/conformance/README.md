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
// CARBON-BUILD: <all units>    (optional; one `carbon build` builds the program)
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
    command line after the flags of the run (`--extra-compile-arg`), so that it
    wins over them, and before the runner's own `--output` /
    `--output-last-input-only` flags. Programs use it to pin a per-program
    compile configuration — for example `--cpp-exceptions=none` for the
    error-handling boundary programs. A flag for the LLVM verifier is an error.
    A program whose flags the driver does not know yet is a
    `KNOWN-FAIL: COMPILE-FAIL` until the flag lands.
-   `CARBON-BUILD` names the program's units in the order in which one
    `carbon build` command gets them. Use it for what only a build of the whole
    program shows, or for what must not depend on that order. `COMPILE-ARGS`
    then has to name options that `carbon build` has too. A build that fails is
    a `COMPILE-FAIL`, also when it fails to link.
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
    The program must fail in the same way every time and at every optimization
    level: the gate runs it with the default, `none` and `speed`. For a defect
    that differs between the levels, name one with `COMPILE-ARGS`, which a run
    keeps, for example `--optimize=none`. All runs use an optimized toolchain
    without LLVM's assertions, so a defect that only an assertion shows belongs
    in a golden test. A local compiler has the assertions; if `carbon compile`,
    `link` or `build` fails by one, the detail of the result says so.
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
    scoreboard path is the directory (for example `code_org/my_program`).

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

-   **One C++ name is one C++ entity.** With `--share-cpp-ast` all units of a
    program share one C++ AST. A second definition of a name is an error there
    if one unit imports the other, or if it is a function that isn't inline.
    Otherwise nothing reports it, and one of the two can be used for both. So a
    helper gets a name of its own in each unit. A class or function that several
    units declare on purpose, as if from one header, gets an include guard in
    each of them.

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
    exited with N"), and a stdout mismatch is `OUTPUT-MISMATCH`. The
    scoreboard entry carries `"external_build": true`, and the log holds the
    script's command, stdout and stderr.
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

`python3 fork/conformance/runner.py --self-test` prints the list of programs
with their bullets.

The self-test also checks [causes.toml](/fork/causes.toml), which lists the
causes that several known failures share: each program in it exists and is
listed once, and each cause that another one `needs` is there.

Known intentional limitation: `types/choice_basic.carbon` arbitrates only the
working slice of its (PARTIAL) bullet — parameterless choice declaration and
binding. `match` over a choice is 100% stubbed in `check/handle_match.cpp`
and choice types have no `==`; the program's header documents this. Extend it
when match semantics (workstream W4) and choice payloads (W5) land.

## Adding programs

1.  Copy the bullet text exactly from the gap-analysis table.
2.  Take the syntax and the expected result from the design pages
    (`docs/design/`). When the toolchain rejects a program that the design
    allows, or gives another result, that is a `KNOWN-FAIL` and not a reason to
    rewrite the program. Working code (`examples/`, `toolchain/*/testdata/`)
    helps where the design is silent, has a `TODO`, is marked as provisional, or
    is older than an accepted proposal that replaces it.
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
