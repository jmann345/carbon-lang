// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interface/assoc_const_default_use.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interface/assoc_const_default_use.carbon

// An impl that gives an associated constant no value uses the interface's
// `default let` (docs/design/generics/details.md, "Interface defaults").

// --- self_default.carbon
library "[[@TEST_NAME]]";

interface Doubler {
  default let Result: type = Self;
  fn Double(self) -> Result;
}

impl i32 as Doubler {
  fn Double(self) -> i32 { return self; }
}

fn F() -> i32.(Doubler.Result) { return (1 as i32).(Doubler.Double)(); }

// --- default_names_other_constants.carbon
library "[[@TEST_NAME]]";

interface Iter {
  let Element: type;
  default let Pointer: type = Element*;
  default let PointerPointer: type = Pointer*;
}

class A {}
impl A as Iter where .Element = i32 {}

fn F(p: A.(Iter.PointerPointer)) -> i32** { return p; }

// --- overridden.carbon
library "[[@TEST_NAME]]";

interface I {
  default let N: i32 = 42;
}

class A {}
impl A as I {}
class B {}
impl B as I where .N = 7 {}

fn F() -> (i32, i32) { return (A.(I.N), B.(I.N)); }

// --- interface_parameter.carbon
library "[[@TEST_NAME]]";

interface Add2(Right: type) {
  default let Result: type = Right;
  fn Op(self, r: Right) -> Result;
}

class A {}
impl A as Add2(i32) {
  fn Op(unused self, r: i32) -> i32 { return r; }
}

// --- generic_impl.carbon
library "[[@TEST_NAME]]";

interface Doubler {
  default let Result: type = Self;
  fn Double(self) -> Result;
}

class Wrap(T: type) {}

impl forall [T: type] Wrap(T) as Doubler {
  fn Double(unused self) -> Wrap(T) { return {}; }
}

fn Twice[T: Doubler](x: T) -> T.Result { return x.Double(); }

fn F(w: Wrap(i32)) -> Wrap(i32) { return Twice(w); }

// --- fail_mismatch_with_default.carbon
library "[[@TEST_NAME]]";

interface Doubler {
  default let Result: type = Self;
  fn Double(self) -> Result;
}

class A {}
class B {}
impl A as Doubler {
  // CHECK:STDERR:        ╭─┤ fail_mismatch_with_default.carbon:[[@LINE+12]]:3
  // CHECK:STDERR:        │   fn Double(self) -> Result;
  // CHECK:STDERR:        ·   ─────────────┬────────────
  // CHECK:STDERR:        ·                ╰──┤ while building thunk to match the signature of this function
  // CHECK:STDERR:        ·                   │ [ThunkSignature]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   fn Double(unused self) -> B { return {}; }
  // CHECK:STDERR:        ·   ━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·              ┗━━┫ error: cannot implicitly convert expression of type `B` to `A`
  // CHECK:STDERR:        ·                 ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn Double(unused self) -> B { return {}; }
}

// --- fail_default_without_value.carbon
library "[[@TEST_NAME]]";

interface I {
  // CHECK:STDERR:        ╭─┤ fail_default_without_value.carbon:[[@LINE+7]]:3
  // CHECK:STDERR: ->     │   default let T: type;
  // CHECK:STDERR:        ·   ━━━━━━━━━━┳━━━━━━━━━
  // CHECK:STDERR:        ·             ┗━━┫ error: `default` associated constant must have a value
  // CHECK:STDERR:        ·                ┃        [AssociatedConstantDefaultWithoutValue]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  default let T: type;
}

// --- fail_default_not_constant.carbon
library "[[@TEST_NAME]]";

fn G() -> type { return i32; }

interface I {
  // CHECK:STDERR:        ╭─┤ fail_default_not_constant.carbon:[[@LINE+8]]:25
  // CHECK:STDERR: ->     │   default let T: type = G();
  // CHECK:STDERR:        ·                         ┳━━
  // CHECK:STDERR:        ·                         ┗━━┫ error: default value of an associated constant is
  // CHECK:STDERR:        ·                            ┃        not constant
  // CHECK:STDERR:        ·                            ┃        [AssociatedConstantDefaultNotConstant]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  default let T: type = G();
}

// --- fail_todo_final.carbon
library "[[@TEST_NAME]]";

interface I {
  // CHECK:STDERR:        ╭─┤ fail_todo_final.carbon:[[@LINE+6]]:3
  // CHECK:STDERR: ->     │   final let T: type = i32;
  // CHECK:STDERR:        ·   ━━┳━━
  // CHECK:STDERR:        ·     ┗━━┫ error: semantics TODO: `interface modifier` [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  final let T: type = i32;
}

// --- fail_use_before_impl_definition.carbon
library "[[@TEST_NAME]]";

interface I {
  default let T: type = Self;
}

class A {}
impl A as I;

// The default is filled in when the impl is defined.
// CHECK:STDERR:        ╭─┤ fail_use_before_impl_definition.carbon:[[@LINE+7]]:11
// CHECK:STDERR: ->     │ fn F() -> A.(I.T);
// CHECK:STDERR:        ·           ━━┳━━━━
// CHECK:STDERR:        ·             ┗━━┫ error: accessing member from impl before it has a defined value
// CHECK:STDERR:        ·                ┃        [ImplAccessMemberBeforeSet]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F() -> A.(I.T);

impl A as I {}
