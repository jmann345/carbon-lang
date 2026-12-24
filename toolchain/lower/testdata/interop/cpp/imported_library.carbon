// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE

// A file that uses a generic function of a library declares none of the C++
// functions and vtables that only the library uses. Clang has them in another
// C++ AST, and a file without C++ has no Clang code generator.

// --- library.carbon
library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Shape {
  virtual int Sides() const { return 4; }
  virtual ~Shape() {}
};
''';

fn SidesOf(shape: Cpp.Shape*) -> i32 { return shape->Sides(); }

fn SidesOfLocal() -> i32 {
  var shape: Cpp.Shape = Cpp.Shape.Shape();
  return SidesOf(&shape);
}

fn Same[T: Core.Copy](t: T) -> T { return t; }

// --- use_with_cpp.carbon
library "[[@TEST_NAME]]";

import Cpp;
import library "library";

fn Use(n: i32) -> i32 { return Same(n); }

// --- use_without_cpp.carbon
library "[[@TEST_NAME]]";

import library "library";

fn Use(n: i32) -> i32 { return Same(n); }
