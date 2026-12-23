// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/class/export/override_access.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/class/export/override_access.carbon

// --- shape.h

struct Shape {
  virtual int Public() const { return 1; }
  virtual int Overloaded(int n) const { return n; }
  virtual int Overloaded(int n, int m) const { return n + m; }

 protected:
  virtual int Protected() const { return 1; }

 private:
  virtual int Private() const { return 1; }
};

// --- use.carbon
library "[[@TEST_NAME]]";

import Cpp library "shape.h";

base class Polygon {
  extend base: Cpp.Shape;
  override fn Public(unused self) -> i32 { return 2; }
  override fn Overloaded(unused self, n: i32) -> i32 { return n; }
  override fn Protected(unused self) -> i32 { return 2; }
  override fn Private(unused self) -> i32 { return 2; }
}

class Square {
  extend base: Polygon;
  override fn Public(unused self) -> i32 { return 4; }
}

inline Cpp '''
int CallPublic(const Carbon::Polygon& polygon, const Carbon::Square& square) {
  return polygon.Public() + square.Public() + square.Carbon::Polygon::Public();
}
int CallOverloaded(const Carbon::Polygon& polygon) {
  return polygon.Overloaded(1);
}
auto member = &Carbon::Polygon::Public;
struct Triangle : Carbon::Polygon {
  int Public() const override { return Carbon::Polygon::Public(); }
  int Protected() const override { return Carbon::Polygon::Protected(); }
  int Private() const override { return 3; }
};
''';

fn CallFromCarbon(triangle: Cpp.Triangle) -> i32 {
  return triangle.Public();
}

// --- fail_protected.carbon
library "[[@TEST_NAME]]";

import Cpp library "shape.h";

base class Polygon {
  extend base: Cpp.Shape;
  override fn Public(unused self) -> i32 { return 2; }
  override fn Overloaded(unused self, n: i32) -> i32 { return n; }
  override fn Protected(unused self) -> i32 { return 2; }
  override fn Private(unused self) -> i32 { return 2; }
}

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_protected.carbon:[[@LINE+14]]:59
// CHECK:STDERR:        │   override fn Protected(unused self) -> i32 { return 2; }
// CHECK:STDERR:        ·                                             ┬
// CHECK:STDERR:        ·                                             ╰──┤ implicitly declared protected
// CHECK:STDERR:        ·                                                │ here
// CHECK:STDERR:        ·                                                │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ int Call(const Carbon::Polygon& polygon) { return polygon.Protected(); }
// CHECK:STDERR:        ·                                                           ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: 'Protected' is a protected member of 'Carbon::Main::Polygon'
// CHECK:STDERR:        · ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int Call(const Carbon::Polygon& polygon) { return polygon.Protected(); }
''';

// --- fail_private.carbon
library "[[@TEST_NAME]]";

import Cpp library "shape.h";

base class Polygon {
  extend base: Cpp.Shape;
  override fn Public(unused self) -> i32 { return 2; }
  override fn Overloaded(unused self, n: i32) -> i32 { return n; }
  override fn Protected(unused self) -> i32 { return 2; }
  override fn Private(unused self) -> i32 { return 2; }
}

inline Cpp '''
struct Triangle : Carbon::Polygon {
  // CHECK:STDERR:        ╭─┤ fail_private.carbon:[[@LINE+14]]:46
  // CHECK:STDERR:        │   override fn Private(unused self) -> i32 { return 2; }
  // CHECK:STDERR:        ·                                           ┬
  // CHECK:STDERR:        ·                                           ╰──┤ implicitly declared private here
  // CHECK:STDERR:        ·                                              │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   int Call() const { return Carbon::Polygon::Private(); }
  // CHECK:STDERR:        ·                                              ┳
  // CHECK:STDERR:        ·                                              ┗━━┫ error: 'Private' is a private
  // CHECK:STDERR:        ·                                                 ┃        member of
  // CHECK:STDERR:        ·                                                 ┃        'Carbon::Main::Polygon'
  // CHECK:STDERR:        ·                                                 ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  int Call() const { return Carbon::Polygon::Private(); }
};
''';

// --- fail_hides_overload.carbon
library "[[@TEST_NAME]]";

import Cpp library "shape.h";

base class Polygon {
  extend base: Cpp.Shape;
  override fn Public(unused self) -> i32 { return 2; }
  override fn Overloaded(unused self, n: i32) -> i32 { return n; }
  override fn Protected(unused self) -> i32 { return 2; }
  override fn Private(unused self) -> i32 { return 2; }
}

// As in a C++ class, the function in the derived class hides the overload that
// it does not override.
inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_hides_overload.carbon:[[@LINE+16]]:59
// CHECK:STDERR: ->     │ int Call(const Carbon::Polygon& polygon) { return polygon.Overloaded(1, 2); }
// CHECK:STDERR:        ·                                                           ━━━━━┳━━━━
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: too many arguments to function call, expected 1, have 2; did you mean
// CHECK:STDERR:        · ┃        'Shape::Overloaded'?
// CHECK:STDERR:        · ┃        [CppInteropParseError]
// CHECK:STDERR:        · ╭──────────────────────────────────────────────────────────────╯
// CHECK:STDERR:        · │ replace with `Shape::Overloaded` [CppInteropFixItReplacement]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ ./shape.h
// CHECK:STDERR:        │   virtual int Overloaded(int n, int m) const { return n + m; }
// CHECK:STDERR:        ·               ┬
// CHECK:STDERR:        ·               ╰──┤ 'Shape::Overloaded' declared here [CppInteropParseNote]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int Call(const Carbon::Polygon& polygon) { return polygon.Overloaded(1, 2); }
''';

// --- carbon_root.carbon
library "[[@TEST_NAME]]";

import Cpp;

base class Root {
  virtual fn Public(unused self) -> i32 { return 1; }
  protected virtual fn Protected(unused self) -> i32 { return 1; }
}
class Leaf {
  extend base: Root;
  override fn Public(unused self) -> i32 { return 2; }
  override fn Protected(unused self) -> i32 { return 2; }
}

inline Cpp '''
int Call(const Carbon::Leaf& leaf) { return leaf.Public(); }
''';
