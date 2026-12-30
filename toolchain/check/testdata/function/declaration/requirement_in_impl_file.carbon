// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/none.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/function/declaration/requirement_in_impl_file.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/function/declaration/requirement_in_impl_file.carbon

// --- api.carbon
library "[[@TEST_NAME]]";

class C {}

// --- interface.impl.carbon
impl library "api";

// An `impl` defines these functions, so they are no forward declarations.
interface Plain {
  fn Method(self) -> {};
  fn NoSelf(x: Self);
}

interface Generic(T: type) {
  let A: type;
  fn F(self, x: T) -> A;
  fn G[U: type](self, u: U);
}

private interface Private {
  fn F(self);
}

interface Forward;
interface Forward {
  fn F(self);
}

interface WithDefinitions {
  fn F(self);
  default fn G(self) { self.F(); }
  final fn H(self) { self.F(); }
}

namespace N;
interface N.InNamespace {
  fn F(self);
}

class D {
  interface InClass {
    fn F(self);
  }
}

fn Function() {
  interface InFunction {
    fn F(self);
  }
}

impl C as Plain {
  fn Method(unused self) -> {} { return {}; }
  fn NoSelf(unused x: C) {}
}

fn Call[T: Plain](x: T) -> {} {
  T.NoSelf(x);
  return x.Method();
}

fn Use(c: C) -> {} { return Call(c); }

// --- template_constraint.impl.carbon
impl library "api";

// A type has these functions.
template constraint HasF {
  fn F(self) -> {};
  fn G() -> {};
}

class D {
  fn F(unused self) -> {} { return {}; }
  fn G() -> {} { return {}; }
}

fn Call[template T: HasF](x: T) -> {} { return x.F(); }

fn Use(d: D) -> {} { return Call(d); }

// --- abstract_function.impl.carbon
impl library "api";

// A derived class overrides these functions.
abstract class Base {
  abstract fn F(self) -> {};
  protected abstract fn G(self);
}

abstract class GenericBase(T: type) {
  abstract fn F(self, x: T);
}

class Derived {
  extend base: Base;
  override fn F(unused self) -> {} { return {}; }
  protected override fn G(unused self) {}
}

// --- fail_forward_declaration.impl.carbon
impl library "api";

// These have to be defined in this file.
base class Base {
  // CHECK:STDERR:        ╭─┤ fail_forward_declaration.impl.carbon:[[@LINE+7]]:3
  // CHECK:STDERR: ->     │   fn Method(self);
  // CHECK:STDERR:        ·   ━━━━━━━━┳━━━━━━━
  // CHECK:STDERR:        ·           ┗━━┫ error: no definition found for declaration in impl file
  // CHECK:STDERR:        ·              ┃        [MissingDefinitionInImpl]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn Method(self);
  // CHECK:STDERR:        ╭─┤ fail_forward_declaration.impl.carbon:[[@LINE+7]]:3
  // CHECK:STDERR: ->     │   virtual fn Virtual(self);
  // CHECK:STDERR:        ·   ━━━━━━━━━━━━┳━━━━━━━━━━━━
  // CHECK:STDERR:        ·               ┗━━┫ error: no definition found for declaration in impl file
  // CHECK:STDERR:        ·                  ┃        [MissingDefinitionInImpl]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  virtual fn Virtual(self);
  virtual fn Overridden(unused self) {}
}

class Derived {
  extend base: Base;
  // CHECK:STDERR:        ╭─┤ fail_forward_declaration.impl.carbon:[[@LINE+7]]:3
  // CHECK:STDERR: ->     │   override fn Overridden(self);
  // CHECK:STDERR:        ·   ━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·                 ┗━━┫ error: no definition found for declaration in impl file
  // CHECK:STDERR:        ·                    ┃        [MissingDefinitionInImpl]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  override fn Overridden(self);
}

interface I {
  fn F(self);
}

impl C as I {
  // CHECK:STDERR:        ╭─┤ fail_forward_declaration.impl.carbon:[[@LINE+7]]:3
  // CHECK:STDERR: ->     │   fn F(self);
  // CHECK:STDERR:        ·   ━━━━━┳━━━━━
  // CHECK:STDERR:        ·        ┗━━┫ error: no definition found for declaration in impl file
  // CHECK:STDERR:        ·           ┃        [MissingDefinitionInImpl]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn F(self);
}

// CHECK:STDERR:        ╭─┤ fail_forward_declaration.impl.carbon:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ interface Undefined;
// CHECK:STDERR:        · ━━━━━━━━━━┳━━━━━━━━━
// CHECK:STDERR:        ·           ┗━━┫ error: no definition found for declaration in impl file
// CHECK:STDERR:        ·              ┃        [MissingDefinitionInImpl]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
interface Undefined;

fn Function() {
  // CHECK:STDERR:        ╭─┤ fail_forward_declaration.impl.carbon:[[@LINE+7]]:3
  // CHECK:STDERR: ->     │   fn Local();
  // CHECK:STDERR:        ·   ━━━━━┳━━━━━
  // CHECK:STDERR:        ·        ┗━━┫ error: no definition found for declaration in impl file
  // CHECK:STDERR:        ·           ┃        [MissingDefinitionInImpl]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn Local();
}

// --- fail_function_in_constraint.impl.carbon
impl library "api";

constraint NotTemplate {
  // CHECK:STDERR:        ╭─┤ fail_function_in_constraint.impl.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   fn F(self);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: function declaration in a non-`template` `constraint`; use
  // CHECK:STDERR:        ·      ┃        `template constraint` to declare a structural requirement
  // CHECK:STDERR:        ·      ┃        [FunctionInNonTemplateConstraint]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn F(self);
}
