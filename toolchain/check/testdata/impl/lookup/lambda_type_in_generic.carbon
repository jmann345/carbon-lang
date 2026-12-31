// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/impl/lookup/lambda_type_in_generic.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/impl/lookup/lambda_type_in_generic.carbon

// --- lambda_type.carbon
library "[[@TEST_NAME]]";

interface HasValue { fn Value() -> i32; }
fn GetValue(generic T: HasValue) -> i32 { return T.Value(); }

class Pair(T: type, U: type) {}

fn Make[T: type](unused x: T) -> i32 {
  let unnamed: auto = fn () {};
  // The type of `unnamed` depends on `T`, so `T` is deduced from it, and the
  // impl is found for each specific of `Make`.
  impl Pair(typeof(unnamed), i32) as HasValue {
    fn Value() -> i32 { return 4; }
  }
  return GetValue(Pair(typeof(unnamed), i32));
}

fn Run() {
  let unused a: i32 = Make(1 as i32);
  let unused b: i32 = Make(());
}

// --- lambda_type_alone.carbon
library "[[@TEST_NAME]]";

interface HasValue { fn Value() -> i32; }
fn GetValue(generic T: HasValue) -> i32 { return T.Value(); }

fn Make[T: type](unused x: T) -> i32 {
  let unnamed: auto = fn () {};
  impl typeof(unnamed) as HasValue {
    fn Value() -> i32 { return 5; }
  }
  return GetValue(typeof(unnamed));
}

fn Run() -> i32 { return Make(1 as i32); }

// --- witness_per_specific.carbon
library "[[@TEST_NAME]]";

interface HasValue { fn Value() -> i32; }
fn GetValue(generic T: HasValue) -> i32 { return T.Value(); }

interface Num { fn N() -> i32; }
impl i32 as Num { fn N() -> i32 { return 1; } }
impl () as Num { fn N() -> i32 { return 2; } }

fn Make[T: Num](unused x: T) -> i32 {
  let unnamed: auto = fn () {};
  // Each specific of `Make` gets its own witness, which uses its own `T`.
  impl typeof(unnamed) as HasValue {
    fn Value() -> i32 { return T.N(); }
  }
  return GetValue(typeof(unnamed));
}

fn Run() {
  let unused a: i32 = Make(1 as i32);
  let unused b: i32 = Make(());
}

// --- method_of_generic_class.carbon
library "[[@TEST_NAME]]";

interface HasValue { fn Value() -> i32; }
fn GetValue(generic T: HasValue) -> i32 { return T.Value(); }

class C(T: type) { fn M() {} }

// The function type of a method of a generic class has the class's specific,
// so `T` is deduced from it, and the more specialized impl is chosen for
// `C(i32)`.
impl forall [T: type] typeof(C(T).M) as HasValue {
  fn Value() -> i32 { return 1; }
}
impl typeof(C(i32).M) as HasValue {
  fn Value() -> i32 { return 2; }
}

fn Run() {
  let unused a: i32 = GetValue(typeof(C(()).M));
  let unused b: i32 = GetValue(typeof(C(i32).M));
}

// --- fail_other_lambda_type.carbon
library "[[@TEST_NAME]]";

interface HasValue { fn Value() -> i32; }
fn GetValue(generic T: HasValue) -> i32 { return T.Value(); }

fn Make[T: type](unused x: T) -> i32 {
  let first: auto = fn () {};
  let second: auto = fn () {};
  impl typeof(first) as HasValue {
    fn Value() -> i32 { return 5; }
  }
  // The impl is for the type of `first` only.
  // CHECK:STDERR:        ╭─┤ fail_other_lambda_type.carbon:[[@LINE+13]]:10
  // CHECK:STDERR:        │ fn GetValue(generic T: HasValue) -> i32 { return T.Value(); }
  // CHECK:STDERR:        ·                     ─────┬─────
  // CHECK:STDERR:        ·                          ╰──┤ initializing generic parameter `T` declared here
  // CHECK:STDERR:        ·                             │ [InitializingGenericParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return GetValue(typeof(second));
  // CHECK:STDERR:        ·          ┳━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: cannot convert type `<type of function expression>` into
  // CHECK:STDERR:        ·             ┃        type implementing `HasValue`
  // CHECK:STDERR:        ·             ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return GetValue(typeof(second));
}
