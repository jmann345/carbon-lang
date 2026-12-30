// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/deduce/struct.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/deduce/struct.carbon

// The fields of a struct are matched by name.

// --- other_order.carbon

library "[[@TEST_NAME]]";

class C {}
class D {}

fn F[T: type, U: type](unused s: {.a: T*, .b: {.c: U*, .d: T*}}) {}

fn Call(c: C*, d: D*) {
  F({.b = {.d = c, .c = d}, .a = c});
}

// --- fail_other_fields.carbon

library "[[@TEST_NAME]]";

class C {}
class D {}

fn F[T: type](unused s: {.a: T*, .b: T*}) {}

fn Call(c: C*, d: D*) {
  // CHECK:STDERR:        ╭─┤ fail_other_fields.carbon:[[@LINE+12]]:3
  // CHECK:STDERR:        │ fn F[T: type](unused s: {.a: T*, .b: T*}) {}
  // CHECK:STDERR:        ·    ┬
  // CHECK:STDERR:        ·    ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·       │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   F({.b = c, .a = d});
  // CHECK:STDERR:        ·   ━━━━━━━━┳━━━━━━━━━━
  // CHECK:STDERR:        ·           ┗━━┫ error: inconsistent deductions for value of generic parameter `T`
  // CHECK:STDERR:        ·              ┃        [DeductionInconsistent]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  F({.b = c, .a = d});
  // CHECK:STDERR:        ╭─┤ fail_other_fields.carbon:[[@LINE+12]]:3
  // CHECK:STDERR:        │ fn F[T: type](unused s: {.a: T*, .b: T*}) {}
  // CHECK:STDERR:        ·    ┬
  // CHECK:STDERR:        ·    ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·       │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   F({.a = c, .c = c});
  // CHECK:STDERR:        ·   ━━━━━━━━━┳━━━━━━━━━
  // CHECK:STDERR:        ·            ┗━━┫ error: cannot deduce value for generic parameter `T`
  // CHECK:STDERR:        ·               ┃        [DeductionIncomplete]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  F({.a = c, .c = c});
  // CHECK:STDERR:        ╭─┤ fail_other_fields.carbon:[[@LINE+12]]:3
  // CHECK:STDERR:        │ fn F[T: type](unused s: {.a: T*, .b: T*}) {}
  // CHECK:STDERR:        ·    ┬
  // CHECK:STDERR:        ·    ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·       │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   F({.a = c});
  // CHECK:STDERR:        ·   ━━━━━┳━━━━━
  // CHECK:STDERR:        ·        ┗━━┫ error: cannot deduce value for generic parameter `T`
  // CHECK:STDERR:        ·           ┃        [DeductionIncomplete]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  F({.a = c});
}

// --- first_match_in_overload_set.carbon

library "[[@TEST_NAME]]";

class C {}
class First {}
class Second {}
class Box(T: type) {}

// The struct converts to the parameter of the first function.
overload fn Value[T: type](unused s: {.a: T*, .b: T*}) -> First { return {}; }
overload fn Value(unused s: {.b: C*, .a: C*}) -> Second { return {}; }

// The order is a part of the type, so only the second function accepts it.
overload fn InClass[T: type](unused s: Box({.a: T*, .b: T*})) -> First {
  return {};
}
overload fn InClass(unused s: Box({.b: C*, .a: C*})) -> Second { return {}; }

overload fn Pointer[T: type](unused s: {.a: T*, .b: T*}*) -> First {
  return {};
}
overload fn Pointer(unused s: {.b: C*, .a: C*}*) -> Second { return {}; }

fn Call(s: {.b: C*, .a: C*}, box: Box({.b: C*, .a: C*}),
        pointer: {.b: C*, .a: C*}*) {
  let unused value: First = Value(s);
  let unused in_class: Second = InClass(box);
  let unused through_pointer: Second = Pointer(pointer);
}

// --- fail_order_is_part_of_type.carbon

library "[[@TEST_NAME]]";

class C {}
class Box(T: type) {}

fn F[T: type](unused s: Box({.a: T*, .b: T*})) {}
fn G[T: type](unused s: {.a: T*, .b: T*}*) {}

interface I {}
impl forall [T: type] {.a: T*, .b: T*} as I {}
fn H(unused T: I) {}

fn Call(box: Box({.b: C*, .a: C*}), pointer: {.b: C*, .a: C*}*) {
  // CHECK:STDERR:        ╭─┤ fail_order_is_part_of_type.carbon:[[@LINE+13]]:5
  // CHECK:STDERR:        │ fn F[T: type](unused s: Box({.a: T*, .b: T*})) {}
  // CHECK:STDERR:        ·                      ────────────┬───────────
  // CHECK:STDERR:        ·                                  ╰──┤ initializing function parameter
  // CHECK:STDERR:        ·                                     │ [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   F(box);
  // CHECK:STDERR:        ·     ┳━━
  // CHECK:STDERR:        ·     ┗━━┫ error: cannot implicitly convert expression of type
  // CHECK:STDERR:        ·        ┃        `Box({.b: C*, .a: C*})` to `Box({.a: C*, .b: C*})`
  // CHECK:STDERR:        ·        ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  F(box);
  // CHECK:STDERR:        ╭─┤ fail_order_is_part_of_type.carbon:[[@LINE+13]]:5
  // CHECK:STDERR:        │ fn G[T: type](unused s: {.a: T*, .b: T*}*) {}
  // CHECK:STDERR:        ·                      ──────────┬─────────
  // CHECK:STDERR:        ·                                ╰──┤ initializing function parameter
  // CHECK:STDERR:        ·                                   │ [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   G(pointer);
  // CHECK:STDERR:        ·     ┳━━━━━━
  // CHECK:STDERR:        ·     ┗━━┫ error: cannot implicitly convert expression of type `{.b: C*, .a: C*}*`
  // CHECK:STDERR:        ·        ┃        to `{.a: C*, .b: C*}*`
  // CHECK:STDERR:        ·        ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  G(pointer);
  H({.a: C*, .b: C*});
  // CHECK:STDERR:        ╭─┤ fail_order_is_part_of_type.carbon:[[@LINE+12]]:5
  // CHECK:STDERR:        │ fn H(unused T: I) {}
  // CHECK:STDERR:        ·             ──┬─
  // CHECK:STDERR:        ·               ╰──┤ initializing function parameter [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   H({.b: C*, .a: C*});
  // CHECK:STDERR:        ·     ┳━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·     ┗━━┫ error: cannot convert type `{.b: C*, .a: C*}` into type implementing
  // CHECK:STDERR:        ·        ┃        `I`
  // CHECK:STDERR:        ·        ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  H({.b: C*, .a: C*});
}
