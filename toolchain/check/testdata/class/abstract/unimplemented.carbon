// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/convert.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/class/abstract/unimplemented.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/class/abstract/unimplemented.carbon

// --- shapes.carbon
library "[[@TEST_NAME]]";

abstract class Shape {
  abstract fn Area(self);
  abstract fn Name(self);
  virtual fn Draw(self);
}

abstract class Generic(T: type) {
  abstract fn Get(self, x: T);
}

// --- implemented.carbon
library "[[@TEST_NAME]]";

import library "shapes";

// Each level can implement a part. The abstract classes can leave the rest.
abstract class Named {
  extend base: Shape;
  override fn Name(self);
  abstract fn Sides(self);
}

base class Square {
  extend base: Named;
  override fn Area(self);
  override fn Sides(self);
}

class Tile {
  extend base: Square;
}

class From {}
class To {}
impl From as Core.ImplicitAs(To) {
  fn Convert(self) -> To;
}

// Overridden through a thunk that converts the parameter.
class Converted {
  extend base: Generic(From);
  override fn Get(self, x: To);
}

class ForEach(T: type) {
  extend base: Generic(T*);
  override fn Get(unused self, unused x: T*) {}
}

class Forward;

fn UsePartial(p: partial Shape*, q: Forward*);

class Forward {
  extend base: Generic({});
  override fn Get(self, x: {});
}

// --- fail_unimplemented.carbon
library "[[@TEST_NAME]]";

abstract class Shape {
  abstract fn Area(self);
  abstract fn Name(self);
  virtual fn Draw(self);
}

// CHECK:STDERR:        ╭─┤ fail_unimplemented.carbon:[[@LINE+13]]:1
// CHECK:STDERR:        │   abstract fn Area(self);
// CHECK:STDERR:        ·   ───────────┬───────────
// CHECK:STDERR:        ·              ╰──┤ `abstract` function `Area` declared here
// CHECK:STDERR:        ·                 │ [UnimplementedAbstractFunctionHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ class Final {
// CHECK:STDERR:        · ┳━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: class `Final` is not `abstract`, but does not override an `abstract`
// CHECK:STDERR:        ·    ┃        function of its base class
// CHECK:STDERR:        ·    ┃        [UnimplementedAbstractFunction]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
class Final {
  extend base: Shape;
  override fn Name(self);
}

// CHECK:STDERR:        ╭─┤ fail_unimplemented.carbon:[[@LINE+17]]:1
// CHECK:STDERR:        │   abstract fn Area(self);
// CHECK:STDERR:        ·   ───────────┬───────────
// CHECK:STDERR:        ·              ╰──┤ `abstract` function `Area` declared here
// CHECK:STDERR:        ·                 │ [UnimplementedAbstractFunctionHere]
// CHECK:STDERR:        │   abstract fn Name(self);
// CHECK:STDERR:        ·   ───────────┬───────────
// CHECK:STDERR:        ·              ╰──┤ `abstract` function `Name` declared here
// CHECK:STDERR:        ·                 │ [UnimplementedAbstractFunctionHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ base class Extensible {
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: class `Extensible` is not `abstract`, but does not override
// CHECK:STDERR:        ·    ┃        `abstract` functions of its base class
// CHECK:STDERR:        ·    ┃        [UnimplementedAbstractFunction]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
base class Extensible {
  extend base: Shape;
}

// This was diagnosed for `Extensible`.
class Derived {
  extend base: Extensible;
}

abstract class Middle {
  extend base: Shape;
  override fn Area(self);
  abstract fn Sides(self);
}

// CHECK:STDERR:        ╭─┤ fail_unimplemented.carbon:[[@LINE+18]]:1
// CHECK:STDERR:        │   abstract fn Name(self);
// CHECK:STDERR:        ·   ───────────┬───────────
// CHECK:STDERR:        ·              ╰──┤ `abstract` function `Name` declared here
// CHECK:STDERR:        ·                 │ [UnimplementedAbstractFunctionHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │   abstract fn Sides(self);
// CHECK:STDERR:        ·   ────────────┬───────────
// CHECK:STDERR:        ·               ╰──┤ `abstract` function `Sides` declared here
// CHECK:STDERR:        ·                  │ [UnimplementedAbstractFunctionHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ class FromMiddle {
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: class `FromMiddle` is not `abstract`, but does not override
// CHECK:STDERR:        ·    ┃        `abstract` functions of its base class
// CHECK:STDERR:        ·    ┃        [UnimplementedAbstractFunction]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
class FromMiddle {
  extend base: Middle;
}

fn F() {
  // CHECK:STDERR:        ╭─┤ fail_unimplemented.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │   abstract fn Sides(self);
  // CHECK:STDERR:        ·   ────────────┬───────────
  // CHECK:STDERR:        ·               ╰──┤ `abstract` function `Sides` declared here
  // CHECK:STDERR:        ·                  │ [UnimplementedAbstractFunctionHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   class Local {
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: class `Local` is not `abstract`, but does not override an
  // CHECK:STDERR:        ·      ┃        `abstract` function of its base class
  // CHECK:STDERR:        ·      ┃        [UnimplementedAbstractFunction]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  class Local {
    extend base: Middle;
    override fn Name(self);
  }
}

// --- fail_unimplemented_import.carbon
library "[[@TEST_NAME]]";

import library "shapes";

// CHECK:STDERR:        ╭─┤ fail_unimplemented_import.carbon:[[@LINE+18]]:1
// CHECK:STDERR: ->     │ class Imported {
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: class `Imported` is not `abstract`, but does not override `abstract`
// CHECK:STDERR:        ·    ┃        functions of its base class
// CHECK:STDERR:        ·    ┃        [UnimplementedAbstractFunction]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ shapes.carbon
// CHECK:STDERR:        │   abstract fn Area(self);
// CHECK:STDERR:        ·   ───────────┬───────────
// CHECK:STDERR:        ·              ╰──┤ `abstract` function `Area` declared here
// CHECK:STDERR:        ·                 │ [UnimplementedAbstractFunctionHere]
// CHECK:STDERR:        │   abstract fn Name(self);
// CHECK:STDERR:        ·   ───────────┬───────────
// CHECK:STDERR:        ·              ╰──┤ `abstract` function `Name` declared here
// CHECK:STDERR:        ·                 │ [UnimplementedAbstractFunctionHere]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
class Imported {
  extend base: Shape;
}

// --- fail_unimplemented_generic.carbon
library "[[@TEST_NAME]]";

import library "shapes";

// CHECK:STDERR:        ╭─┤ fail_unimplemented_generic.carbon:[[@LINE+14]]:1
// CHECK:STDERR: ->     │ class ForEach(T: type) {
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: class `ForEach` is not `abstract`, but does not override an
// CHECK:STDERR:        ·    ┃        `abstract` function of its base class
// CHECK:STDERR:        ·    ┃        [UnimplementedAbstractFunction]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ shapes.carbon
// CHECK:STDERR:        │   abstract fn Get(self, x: T);
// CHECK:STDERR:        ·   ──────────────┬─────────────
// CHECK:STDERR:        ·                 ╰──┤ `abstract` function `Get` declared here
// CHECK:STDERR:        ·                    │ [UnimplementedAbstractFunctionHere]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
class ForEach(T: type) {
  extend base: Generic(T);
}

// CHECK:STDERR:        ╭─┤ fail_unimplemented_generic.carbon:[[@LINE+14]]:1
// CHECK:STDERR: ->     │ class ForOne {
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: class `ForOne` is not `abstract`, but does not override an
// CHECK:STDERR:        ·    ┃        `abstract` function of its base class
// CHECK:STDERR:        ·    ┃        [UnimplementedAbstractFunction]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ shapes.carbon
// CHECK:STDERR:        │   abstract fn Get(self, x: T);
// CHECK:STDERR:        ·   ──────────────┬─────────────
// CHECK:STDERR:        ·                 ╰──┤ `abstract` function `Get` declared here
// CHECK:STDERR:        ·                    │ [UnimplementedAbstractFunctionHere]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
class ForOne {
  extend base: Generic({});
}

class Outer(T: type) {
  // CHECK:STDERR:        ╭─┤ fail_unimplemented_generic.carbon:[[@LINE+14]]:3
  // CHECK:STDERR: ->     │   class Inner {
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: class `Inner` is not `abstract`, but does not override an
  // CHECK:STDERR:        ·      ┃        `abstract` function of its base class
  // CHECK:STDERR:        ·      ┃        [UnimplementedAbstractFunction]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ shapes.carbon
  // CHECK:STDERR:        │   abstract fn Get(self, x: T);
  // CHECK:STDERR:        ·   ──────────────┬─────────────
  // CHECK:STDERR:        ·                 ╰──┤ `abstract` function `Get` declared here
  // CHECK:STDERR:        ·                    │ [UnimplementedAbstractFunctionHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  class Inner {
    extend base: Generic(T*);
  }
}

// --- fail_redeclared.carbon
library "[[@TEST_NAME]]";

abstract class Base {
  abstract fn Same(self);
  abstract fn MoreParameters(self);
}

abstract class Middle {
  extend base: Base;
  abstract fn Same(self);
  abstract fn MoreParameters(self, x: {});
}

// One `override fn` would implement both declarations of `Same`, so there is one
// note for them.
// CHECK:STDERR:        ╭─┤ fail_redeclared.carbon:[[@LINE+22]]:1
// CHECK:STDERR:        │   abstract fn MoreParameters(self);
// CHECK:STDERR:        ·   ────────────────┬────────────────
// CHECK:STDERR:        ·                   ╰──┤ `abstract` function `MoreParameters` declared here
// CHECK:STDERR:        ·                      │ [UnimplementedAbstractFunctionHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │   abstract fn Same(self);
// CHECK:STDERR:        ·   ───────────┬───────────
// CHECK:STDERR:        ·              ╰──┤ `abstract` function `Same` declared here
// CHECK:STDERR:        ·                 │ [UnimplementedAbstractFunctionHere]
// CHECK:STDERR:        │   abstract fn MoreParameters(self, x: {});
// CHECK:STDERR:        ·   ────────────────────┬───────────────────
// CHECK:STDERR:        ·                       ╰──┤ `abstract` function `MoreParameters` declared here
// CHECK:STDERR:        ·                          │ [UnimplementedAbstractFunctionHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ class RedeclaredSame {
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: class `RedeclaredSame` is not `abstract`, but does not override
// CHECK:STDERR:        ·    ┃        `abstract` functions of its base class
// CHECK:STDERR:        ·    ┃        [UnimplementedAbstractFunction]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
class RedeclaredSame {
  extend base: Middle;
}

// CHECK:STDERR:        ╭─┤ fail_redeclared.carbon:[[@LINE+13]]:1
// CHECK:STDERR:        │   abstract fn MoreParameters(self, x: {});
// CHECK:STDERR:        ·   ────────────────────┬───────────────────
// CHECK:STDERR:        ·                       ╰──┤ `abstract` function `MoreParameters` declared here
// CHECK:STDERR:        ·                          │ [UnimplementedAbstractFunctionHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ class Complete {
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: class `Complete` is not `abstract`, but does not override an
// CHECK:STDERR:        ·    ┃        `abstract` function of its base class
// CHECK:STDERR:        ·    ┃        [UnimplementedAbstractFunction]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
class Complete {
  extend base: Middle;
  override fn Same(self);
  override fn MoreParameters(self);
}

// --- fail_invalid_override.carbon
library "[[@TEST_NAME]]";

abstract class Base {
  abstract fn F(self);
}

// There is no second error for `F`: the `override fn` has one.
class ParameterMismatch {
  extend base: Base;
  // CHECK:STDERR:        ╭─┤ fail_invalid_override.carbon:[[@LINE+12]]:3
  // CHECK:STDERR:        │   abstract fn F(self);
  // CHECK:STDERR:        ·   ───────┬────────────
  // CHECK:STDERR:        ·          ╰──┤ base class function has fewer parameters (0 vs 1 excluding `self`)
  // CHECK:STDERR:        ·             │ [OverrideCandidateArityMismatch]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   override fn F(self, n: {});
  // CHECK:STDERR:        ·   ━━━━━━━━━━━━━┳━━━━━━━━━━━━━
  // CHECK:STDERR:        ·                ┗━━┫ error: override without compatible virtual in base class
  // CHECK:STDERR:        ·                   ┃        [OverrideWithoutVirtualInBase]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  override fn F(self, n: {});
}

class DeducedReturn {
  extend base: Base;
  // CHECK:STDERR:        ╭─┤ fail_invalid_override.carbon:[[@LINE+8]]:30
  // CHECK:STDERR: ->     │   override fn F(unused self) -> auto { return {}; }
  // CHECK:STDERR:        ·                              ┳━━━━━━
  // CHECK:STDERR:        ·                              ┗━━┫ error: virtual function with deduced return
  // CHECK:STDERR:        ·                                 ┃        type
  // CHECK:STDERR:        ·                                 ┃        [DeducedReturnTypeNotAllowed]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  override fn F(unused self) -> auto { return {}; }
}

class GenericOverride {
  extend base: Base;
  // CHECK:STDERR:        ╭─┤ fail_invalid_override.carbon:[[@LINE+6]]:3
  // CHECK:STDERR: ->     │   override fn F[T: type](self, x: T);
  // CHECK:STDERR:        ·   ━━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·                    ┗━━┫ error: generic virtual function [GenericVirtual]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  override fn F[T: type](self, x: T);
}

// --- fail_not_an_override.carbon
library "[[@TEST_NAME]]";

abstract class Base {
  abstract fn F(self);
}

// CHECK:STDERR:        ╭─┤ fail_not_an_override.carbon:[[@LINE+13]]:1
// CHECK:STDERR:        │   abstract fn F(self);
// CHECK:STDERR:        ·   ──────────┬─────────
// CHECK:STDERR:        ·             ╰──┤ `abstract` function `F` declared here
// CHECK:STDERR:        ·                │ [UnimplementedAbstractFunctionHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ class NoModifier {
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: class `NoModifier` is not `abstract`, but does not override an
// CHECK:STDERR:        ·    ┃        `abstract` function of its base class
// CHECK:STDERR:        ·    ┃        [UnimplementedAbstractFunction]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
class NoModifier {
  extend base: Base;
  fn F(self);
}

// CHECK:STDERR:        ╭─┤ fail_not_an_override.carbon:[[@LINE+13]]:1
// CHECK:STDERR:        │   abstract fn F(self);
// CHECK:STDERR:        ·   ──────────┬─────────
// CHECK:STDERR:        ·             ╰──┤ `abstract` function `F` declared here
// CHECK:STDERR:        ·                │ [UnimplementedAbstractFunctionHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ class DeducedReturn {
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: class `DeducedReturn` is not `abstract`, but does not override an
// CHECK:STDERR:        ·    ┃        `abstract` function of its base class
// CHECK:STDERR:        ·    ┃        [UnimplementedAbstractFunction]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
class DeducedReturn {
  extend base: Base;
  fn F(unused self) -> auto { return {}; }
}

// CHECK:STDERR:        ╭─┤ fail_not_an_override.carbon:[[@LINE+13]]:1
// CHECK:STDERR:        │   abstract fn F(self);
// CHECK:STDERR:        ·   ──────────┬─────────
// CHECK:STDERR:        ·             ╰──┤ `abstract` function `F` declared here
// CHECK:STDERR:        ·                │ [UnimplementedAbstractFunctionHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ class NotAFunction {
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: class `NotAFunction` is not `abstract`, but does not override an
// CHECK:STDERR:        ·    ┃        `abstract` function of its base class
// CHECK:STDERR:        ·    ┃        [UnimplementedAbstractFunction]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
class NotAFunction {
  extend base: Base;
  var F: {};
}
