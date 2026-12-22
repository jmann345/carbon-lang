// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/union/fail_modifiers_and_redecl.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/union/fail_modifiers_and_redecl.carbon

// Member and modifier restrictions reuse the class diagnostics
// (docs/design/unions.md, "Union members"): a union is implicitly final.

// --- fail_abstract.carbon
library "[[@TEST_NAME]]";

// CHECK:STDERR:        ╭─┤ fail_abstract.carbon:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ abstract union A {
// CHECK:STDERR:        · ━━━━┳━━━
// CHECK:STDERR:        ·     ┗━━┫ error: `abstract` not allowed on `union` declaration
// CHECK:STDERR:        ·        ┃        [ModifierNotAllowedOnDeclaration]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
abstract union A {
  var a: i32;
}

// --- fail_base.carbon
library "[[@TEST_NAME]]";

// CHECK:STDERR:        ╭─┤ fail_base.carbon:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ base union B {
// CHECK:STDERR:        · ━━┳━
// CHECK:STDERR:        ·   ┗━━┫ error: `base` not allowed on `union` declaration
// CHECK:STDERR:        ·      ┃        [ModifierNotAllowedOnDeclaration]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
base union B {
  var a: i32;
}

// --- fail_virtual_method.carbon
library "[[@TEST_NAME]]";

union V {
  var a: i32;
  // CHECK:STDERR:        ╭─┤ fail_virtual_method.carbon:[[@LINE+17]]:3
  // CHECK:STDERR:        │ union V {
  // CHECK:STDERR:        · ────┬────
  // CHECK:STDERR:        ·     ╰──┤ containing definition here [ModifierNotInContext]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   virtual fn F(self) {}
  // CHECK:STDERR:        ·   ━━┳━━━━
  // CHECK:STDERR:        ·     ┗━━┫ error: `virtual` not allowed; requires `abstract` or `base` class scope
  // CHECK:STDERR:        ·        ┃        [ModifierVirtualNotAllowed]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_virtual_method.carbon:[[@LINE+6]]:16
  // CHECK:STDERR: ->     │   virtual fn F(self) {}
  // CHECK:STDERR:        ·                ━━┳━
  // CHECK:STDERR:        ·                  ┗━━┫ warning: binding `self` unused [UnusedBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  virtual fn F(self) {}
}

// --- fail_class_then_union.carbon
library "[[@TEST_NAME]]";

class C;

// CHECK:STDERR:        ╭─┤ fail_class_then_union.carbon:[[@LINE+11]]:7
// CHECK:STDERR:        │ class C;
// CHECK:STDERR:        ·       ┬
// CHECK:STDERR:        ·       ╰──┤ name is previously declared here [NameDeclPrevious]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ union C {
// CHECK:STDERR:        ·       ┳
// CHECK:STDERR:        ·       ┗━━┫ error: duplicate name `C` being declared in the same scope
// CHECK:STDERR:        ·          ┃        [NameDeclDuplicate]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
union C {
  var a: i32;
}

// --- fail_redefinition.carbon
library "[[@TEST_NAME]]";

union D {
  var a: i32;
}

// CHECK:STDERR:        ╭─┤ fail_redefinition.carbon:[[@LINE+10]]:1
// CHECK:STDERR:        │ union D {
// CHECK:STDERR:        ·       ┬
// CHECK:STDERR:        ·       ╰──┤ previously defined here [RedeclPrevDef]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ union D {
// CHECK:STDERR:        · ━━━━┳━━━━
// CHECK:STDERR:        ·     ┗━━┫ error: redefinition of `union D` [RedeclRedef]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
union D {
  var a: i32;
}
