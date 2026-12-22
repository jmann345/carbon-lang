// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/primitives.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/variadics/fail_call.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/variadics/fail_call.carbon

// --- fail_too_few_args.carbon
library "[[@TEST_NAME]]";

fn Middle(first: i64, ... each mid: i64, last: i64);

fn F() {
  // CHECK:STDERR:        ╭─┤ fail_too_few_args.carbon:[[@LINE+11]]:3
  // CHECK:STDERR:        │ fn Middle(first: i64, ... each mid: i64, last: i64);
  // CHECK:STDERR:        ·    ───┬──
  // CHECK:STDERR:        ·       ╰──┤ calling function declared here [InCallToVariadicFunction]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Middle(1);
  // CHECK:STDERR:        ·   ━━━━┳━━━━
  // CHECK:STDERR:        ·       ┗━━┫ error: 1 argument passed to function expecting at least 2 arguments
  // CHECK:STDERR:        ·          ┃        [CallArgCountTooFewForPack]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Middle(1);
}

// --- fail_expansion_for_singular_param.carbon
library "[[@TEST_NAME]]";

fn Head(first: i64, ... each rest: i64);

fn F(... each n: i64) {
  // CHECK:STDERR:        ╭─┤ fail_expansion_for_singular_param.carbon:[[@LINE+8]]:8
  // CHECK:STDERR: ->     │   Head(... each n);
  // CHECK:STDERR:        ·        ┳━━━━━━━━━
  // CHECK:STDERR:        ·        ┗━━┫ error: pack expansion argument cannot match a parameter that is not
  // CHECK:STDERR:        ·           ┃        a pack expansion
  // CHECK:STDERR:        ·           ┃        [PackExpansionArgForSingularParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Head(... each n);
}

// --- fail_expansion_without_pack_param.carbon
library "[[@TEST_NAME]]";

fn Consume(x: i64);

fn F(... each n: i64) {
  // CHECK:STDERR:        ╭─┤ fail_expansion_without_pack_param.carbon:[[@LINE+8]]:11
  // CHECK:STDERR: ->     │   Consume(... each n);
  // CHECK:STDERR:        ·           ┳━━━━━━━━━
  // CHECK:STDERR:        ·           ┗━━┫ error: pack expansion argument is not matched by a pack expansion
  // CHECK:STDERR:        ·              ┃        parameter
  // CHECK:STDERR:        ·              ┃        [PackExpansionArgWithoutPackParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Consume(... each n);
}

// --- fail_element_conversion.carbon
library "[[@TEST_NAME]]";

class C {}

fn ForEach(... unused each n: i64) {}

fn F() {
  // CHECK:STDERR:        ╭─┤ fail_element_conversion.carbon:[[@LINE+13]]:14
  // CHECK:STDERR:        │ fn ForEach(... unused each n: i64) {}
  // CHECK:STDERR:        ·            ───────────┬──────────
  // CHECK:STDERR:        ·                       ╰──┤ initializing function parameter
  // CHECK:STDERR:        ·                          │ [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   ForEach(1, {} as C);
  // CHECK:STDERR:        ·              ┳━━━━━━
  // CHECK:STDERR:        ·              ┗━━┫ error: cannot implicitly convert expression of type `C` to
  // CHECK:STDERR:        ·                 ┃        `i64`
  // CHECK:STDERR:        ·                 ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  ForEach(1, {} as C);
}

// --- fail_self_after_pack.carbon
library "[[@TEST_NAME]]";

class C {
  // CHECK:STDERR:        ╭─┤ fail_self_after_pack.carbon:[[@LINE+7]]:25
  // CHECK:STDERR: ->     │   fn F(... each n: i64, self: Self);
  // CHECK:STDERR:        ·                         ━┳━━━━━━━━
  // CHECK:STDERR:        ·                          ┗━━┫ error: `self` must be the first explicit parameter
  // CHECK:STDERR:        ·                             ┃        [SelfNotFirstParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn F(... each n: i64, self: Self);
}

fn G(c: C) {
  c.F(1, 2);
}

// --- fail_self_in_implicit_list_with_pack.carbon
library "[[@TEST_NAME]]";

class C {
  // CHECK:STDERR:        ╭─┤ fail_self_in_implicit_list_with_pack.carbon:[[@LINE+7]]:8
  // CHECK:STDERR: ->     │   fn F[self: Self](... each n: i64, last: i64);
  // CHECK:STDERR:        ·        ━━━━━┳━━━━
  // CHECK:STDERR:        ·             ┗━━┫ error: `self` must be declared in the explicit parameter list
  // CHECK:STDERR:        ·                ┃        [SelfInImplicitParamList]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn F[self: Self](... each n: i64, last: i64);
  // CHECK:STDERR:        ╭─┤ fail_self_in_implicit_list_with_pack.carbon:[[@LINE+7]]:8
  // CHECK:STDERR: ->     │   fn G[self: Self](... each n: i64);
  // CHECK:STDERR:        ·        ━━━━━┳━━━━
  // CHECK:STDERR:        ·             ┗━━┫ error: `self` must be declared in the explicit parameter list
  // CHECK:STDERR:        ·                ┃        [SelfInImplicitParamList]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn G[self: Self](... each n: i64);
}

fn H(c: C) {
  // CHECK:STDERR:        ╭─┤ fail_self_in_implicit_list_with_pack.carbon:[[@LINE+11]]:3
  // CHECK:STDERR:        │   fn F[self: Self](... each n: i64, last: i64);
  // CHECK:STDERR:        ·      ┬
  // CHECK:STDERR:        ·      ╰──┤ generic function declared here [MissingGenericFunctionDefinitionHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   c.F(1, 2);
  // CHECK:STDERR:        ·   ━┳━
  // CHECK:STDERR:        ·    ┗━━┫ error: use of undefined generic function
  // CHECK:STDERR:        ·       ┃        [MissingGenericFunctionDefinition]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  c.F(1, 2);
  // CHECK:STDERR:        ╭─┤ fail_self_in_implicit_list_with_pack.carbon:[[@LINE+11]]:3
  // CHECK:STDERR:        │   fn G[self: Self](... each n: i64);
  // CHECK:STDERR:        ·      ┬
  // CHECK:STDERR:        ·      ╰──┤ generic function declared here [MissingGenericFunctionDefinitionHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   c.G(1, 2);
  // CHECK:STDERR:        ·   ━┳━
  // CHECK:STDERR:        ·    ┗━━┫ error: use of undefined generic function
  // CHECK:STDERR:        ·       ┃        [MissingGenericFunctionDefinition]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  c.G(1, 2);
}
