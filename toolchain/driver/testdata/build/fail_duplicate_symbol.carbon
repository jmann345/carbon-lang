// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// Two implementation files of a library each have a function, a variable and
// bindings of one name.
// TODO: They should be different entities, and this should compile.
//
// ARGS: --include-diagnostic-kind build --share-cpp-ast --output=file:/output %s
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/driver/testdata/build/fail_duplicate_symbol.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/driver/testdata/build/fail_duplicate_symbol.carbon

// --- lib.carbon

library "[[@TEST_NAME]]";

fn A() -> i32;
fn B() -> i32;

// --- first.impl.carbon

impl library "lib";

var state: i32 = 1;
let constant: i32 = 1;
let computed: i32 = state;

fn Helper() -> i32 { return state + constant + computed; }

fn A() -> i32 { return Helper(); }

// --- fail_second.impl.carbon

impl library "lib";

// CHECK:STDERR:        ╭─┤ fail_second.impl.carbon:[[@LINE+13]]:1
// CHECK:STDERR: ->     │ var state: i32 = 2;
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: definition of the symbol `_Cstate.Main`, which another file defines
// CHECK:STDERR:        ·    ┃        too
// CHECK:STDERR:        ·    ┃        [CompileDuplicateSymbol]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ first.impl.carbon
// CHECK:STDERR:        │ var state: i32 = 1;
// CHECK:STDERR:        · ───────┬──────
// CHECK:STDERR:        ·        ╰──┤ other definition [CompileDuplicateSymbolOther]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
var state: i32 = 2;
// CHECK:STDERR:        ╭─┤ fail_second.impl.carbon:[[@LINE+13]]:5
// CHECK:STDERR: ->     │ let constant: i32 = 2;
// CHECK:STDERR:        ·     ┳━━━━━━━
// CHECK:STDERR:        ·     ┗━━┫ error: definition of the symbol `_Cconstant.Main`, which another file
// CHECK:STDERR:        ·        ┃        defines too
// CHECK:STDERR:        ·        ┃        [CompileDuplicateSymbol]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ first.impl.carbon
// CHECK:STDERR:        │ let constant: i32 = 1;
// CHECK:STDERR:        ·     ────┬───
// CHECK:STDERR:        ·         ╰──┤ other definition [CompileDuplicateSymbolOther]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
let constant: i32 = 2;
// CHECK:STDERR:        ╭─┤ fail_second.impl.carbon:[[@LINE+13]]:5
// CHECK:STDERR: ->     │ let computed: i32 = state;
// CHECK:STDERR:        ·     ┳━━━━━━━
// CHECK:STDERR:        ·     ┗━━┫ error: definition of the symbol `_Ccomputed.Main`, which another file
// CHECK:STDERR:        ·        ┃        defines too
// CHECK:STDERR:        ·        ┃        [CompileDuplicateSymbol]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ first.impl.carbon
// CHECK:STDERR:        │ let computed: i32 = state;
// CHECK:STDERR:        ·     ────┬───
// CHECK:STDERR:        ·         ╰──┤ other definition [CompileDuplicateSymbolOther]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
let computed: i32 = state;

// CHECK:STDERR:        ╭─┤ fail_second.impl.carbon:[[@LINE+13]]:4
// CHECK:STDERR: ->     │ fn Helper() -> i32 { return state + constant + computed; }
// CHECK:STDERR:        ·    ┳━━━━━
// CHECK:STDERR:        ·    ┗━━┫ error: definition of the symbol `_CHelper.Main`, which another file
// CHECK:STDERR:        ·       ┃        defines too
// CHECK:STDERR:        ·       ┃        [CompileDuplicateSymbol]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ first.impl.carbon
// CHECK:STDERR:        │ fn Helper() -> i32 { return state + constant + computed; }
// CHECK:STDERR:        ·    ───┬──
// CHECK:STDERR:        ·       ╰──┤ other definition [CompileDuplicateSymbolOther]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Helper() -> i32 { return state + constant + computed; }

fn B() -> i32 { return Helper(); }

// --- main.carbon

import library "lib";

fn Run() -> i32 { return A() + B(); }
