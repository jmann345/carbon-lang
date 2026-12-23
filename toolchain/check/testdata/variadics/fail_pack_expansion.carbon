// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/primitives.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/variadics/fail_pack_expansion.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/variadics/fail_pack_expansion.carbon

// --- fail_nested.carbon
library "[[@TEST_NAME]]";

fn Consume(x: i64);

fn F(... each n: i64) {
  // CHECK:STDERR:        ╭─┤ fail_nested.carbon:[[@LINE+8]]:7
  // CHECK:STDERR: ->     │   ... ... Consume(each n);
  // CHECK:STDERR:        ·   ─┬─ ━┳━
  // CHECK:STDERR:        ·    │   ┗━━┫ error: pack expansion cannot contain another pack expansion
  // CHECK:STDERR:        ·    │      ┃        [NestedPackExpansion]
  // CHECK:STDERR:        ·    ╰────────┤ enclosing pack expansion is here [EnclosingPackExpansion]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  ... ... Consume(each n);
}

// --- fail_without_each_name.carbon
library "[[@TEST_NAME]]";

fn Consume(x: i64);

fn F(... unused each n: i64) {
  // CHECK:STDERR:        ╭─┤ fail_without_each_name.carbon:[[@LINE+7]]:3
  // CHECK:STDERR: ->     │   ... Consume(1);
  // CHECK:STDERR:        ·   ━┳━
  // CHECK:STDERR:        ·    ┗━━┫ error: pack expansion does not use any each-name
  // CHECK:STDERR:        ·       ┃        [PackExpansionWithoutEachName]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  ... Consume(1);
}

// --- fail_two_pack_patterns.carbon
library "[[@TEST_NAME]]";

// CHECK:STDERR:        ╭─┤ fail_two_pack_patterns.carbon:[[@LINE+10]]:23
// CHECK:STDERR: ->     │ fn F(... each a: i64, ... each b: i64);
// CHECK:STDERR:        ·      ───────┬───────  ┳━━
// CHECK:STDERR:        ·             │         ┗━━┫ error: parameter list can contain at most one pack
// CHECK:STDERR:        ·             │            ┃        expansion pattern
// CHECK:STDERR:        ·             │            ┃        [MultiplePackExpansionPatterns]
// CHECK:STDERR:        ·             ╰──────────────┤ previous pack expansion pattern is here
// CHECK:STDERR:        ·                            │ [PreviousPackExpansionPattern]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F(... each a: i64, ... each b: i64);

// --- fail_variadic_virtual.carbon
library "[[@TEST_NAME]]";

base class B {
  // CHECK:STDERR:        ╭─┤ fail_variadic_virtual.carbon:[[@LINE+6]]:3
  // CHECK:STDERR: ->     │   virtual fn F(self, ... each n: i64);
  // CHECK:STDERR:        ·   ━━━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·                     ┗━━┫ error: generic virtual function [GenericVirtual]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  virtual fn F(self, ... each n: i64);
}

// --- fail_incomplete_element.carbon
library "[[@TEST_NAME]]";

interface I;

fn G(... unused each x: type) {}

fn F(... each p: I*) {
  // CHECK:STDERR:        ╭─┤ fail_incomplete_element.carbon:[[@LINE+12]]:5
  // CHECK:STDERR:        │ interface I;
  // CHECK:STDERR:        ·           ┬
  // CHECK:STDERR:        ·           ╰──┤ interface was forward declared here
  // CHECK:STDERR:        ·              │ [InterfaceForwardDeclaredHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   G(... *each p);
  // CHECK:STDERR:        ·     ━━━━━┳━━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: forming a pack of incomplete type `I`
  // CHECK:STDERR:        ·             ┃        [IncompleteTypeInPackExpansion]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  G(... *each p);
}

// --- fail_incomplete_element_after_error.carbon
library "[[@TEST_NAME]]";

interface I;

// CHECK:STDERR:        ╭─┤ fail_incomplete_element_after_error.carbon:[[@LINE+13]]:17
// CHECK:STDERR:        │ interface I;
// CHECK:STDERR:        ·           ┬
// CHECK:STDERR:        ·           ╰──┤ interface was forward declared here
// CHECK:STDERR:        ·              │ [InterfaceForwardDeclaredHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn G(... unused each x: I) {}
// CHECK:STDERR:        ·                 ┳━━━━━━━━
// CHECK:STDERR:        ·                 ┗━━┫ error: parameter has incomplete type `«I; <pack arity>»` in
// CHECK:STDERR:        ·                    ┃        function definition
// CHECK:STDERR:        ·                    ┃        [IncompleteTypeInFunctionParam]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn G(... unused each x: I) {}

// CHECK:STDERR:        ╭─┤ fail_incomplete_element_after_error.carbon:[[@LINE+13]]:10
// CHECK:STDERR:        │ interface I;
// CHECK:STDERR:        ·           ┬
// CHECK:STDERR:        ·           ╰──┤ interface was forward declared here
// CHECK:STDERR:        ·              │ [InterfaceForwardDeclaredHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn F(... each p: I) {
// CHECK:STDERR:        ·          ┳━━━━━━━━
// CHECK:STDERR:        ·          ┗━━┫ error: parameter has incomplete type `«I; <pack arity>»` in
// CHECK:STDERR:        ·             ┃        function definition
// CHECK:STDERR:        ·             ┃        [IncompleteTypeInFunctionParam]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F(... each p: I) {
  // CHECK:STDERR:        ╭─┤ fail_incomplete_element_after_error.carbon:[[@LINE+12]]:5
  // CHECK:STDERR:        │ interface I;
  // CHECK:STDERR:        ·           ┬
  // CHECK:STDERR:        ·           ╰──┤ interface was forward declared here
  // CHECK:STDERR:        ·              │ [InterfaceForwardDeclaredHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   G(... each p);
  // CHECK:STDERR:        ·     ━━━━━┳━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: forming a pack of incomplete type `I`
  // CHECK:STDERR:        ·             ┃        [IncompleteTypeInPackExpansion]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  G(... each p);
}
