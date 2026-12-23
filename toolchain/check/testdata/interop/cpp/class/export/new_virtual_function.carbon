// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/class/export/new_virtual_function.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/class/export/new_virtual_function.carbon

// A Carbon class with a C++ base can declare a virtual function that is not in
// the base. Its slot in the C++ vtable has a function with the C++ calling
// convention, but a call from Carbon uses the convention of Carbon.

// --- types.h

struct Shape {
  virtual ~Shape();
  virtual auto Clone(struct Small small) -> struct Small;
};
struct Small { int n; };
struct NonTrivial { ~NonTrivial(); int n; };

// --- same_convention.carbon

library "[[@TEST_NAME]]";

import Cpp library "types.h";

class Result { var n: i32; }

base class Square {
  extend base: Cpp.Shape;
  virtual fn Scalars(self, n: i32, b: bool, p: Result*) -> i32;
  virtual fn NonTrivial(self, r: Cpp.NonTrivial);
  // This is called through the thunk for `Shape::Clone`.
  override fn Clone(ref self, r: Cpp.Small) -> Cpp.Small;
}

// --- fail_todo_class_by_value.carbon

library "[[@TEST_NAME]]";

import Cpp library "types.h";

class Result { var n: i32; }

base class ReturnsClass {
  extend base: Cpp.Shape;
  // CHECK:STDERR:        ╭─┤ fail_todo_class_by_value.carbon:[[@LINE+9]]:3
  // CHECK:STDERR: ->     │   virtual fn Get(self) -> Result;
  // CHECK:STDERR:        ·   ━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        `virtual function in a C++ vtable that takes or returns a class by value`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  virtual fn Get(self) -> Result;
}

base class TakesClass {
  extend base: Cpp.Shape;
  // CHECK:STDERR:        ╭─┤ fail_todo_class_by_value.carbon:[[@LINE+9]]:3
  // CHECK:STDERR: ->     │   virtual fn Set(self, r: Cpp.Small);
  // CHECK:STDERR:        ·   ━━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        `virtual function in a C++ vtable that takes or returns a class by value`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  virtual fn Set(self, r: Cpp.Small);
}
