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

abstract class LocalGeneric(T: type) {
  abstract fn Get(self, x: T);
}

class From {}
class To {}
impl From as Core.ImplicitAs(To) {
  fn Convert(self) -> To;
}

// Overridden through a thunk that converts the parameter.
class Converted {
  extend base: LocalGeneric(From);
  override fn Get(self, x: To);
}

class ForEach(T: type) {
  extend base: LocalGeneric(T*);
  override fn Get(unused self, unused x: T*) {}
}

class Forward;

fn UsePartial(p: partial Shape*, q: Forward*);

class Forward {
  extend base: LocalGeneric({});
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

// --- fail_parameter_mismatch.carbon
library "[[@TEST_NAME]]";

abstract class Base {
  abstract fn F(self);
}

// CHECK:STDERR:        ╭─┤ fail_parameter_mismatch.carbon:[[@LINE+13]]:1
// CHECK:STDERR:        │   abstract fn F(self);
// CHECK:STDERR:        ·   ──────────┬─────────
// CHECK:STDERR:        ·             ╰──┤ `abstract` function `F` declared here
// CHECK:STDERR:        ·                │ [UnimplementedAbstractFunctionHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ class Derived {
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: class `Derived` is not `abstract`, but does not override an
// CHECK:STDERR:        ·    ┃        `abstract` function of its base class
// CHECK:STDERR:        ·    ┃        [UnimplementedAbstractFunction]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
class Derived {
  extend base: Base;
  // CHECK:STDERR:        ╭─┤ fail_parameter_mismatch.carbon:[[@LINE+12]]:3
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
