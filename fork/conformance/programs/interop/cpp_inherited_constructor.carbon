// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: COMPILE-FAIL a C++ constructor inherited with `using Base::Base` makes a `Base`
// EXPECT-EXIT: 42
//
// A C++ class is built with a constructor that it inherits from its base: a
// constructor is called by the name of its class, and C++ overload resolution
// chooses it (docs/design/interoperability/README.md, "Constructors").

import Cpp inline '''c++
struct Shape { int id; explicit Shape(int i) : id(i) {} };
struct Circle : Shape { using Shape::Shape; int radius = 2; };
''';

fn Run() -> i32 {
  var c: Cpp.Circle = Cpp.Circle.Circle(40);
  return c.id + c.radius;
}
