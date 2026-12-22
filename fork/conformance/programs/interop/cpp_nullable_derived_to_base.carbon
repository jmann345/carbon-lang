// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// KNOWN-FAIL: COMPILE-FAIL a nullable C++ `Derived*` does not convert to `Base*`
// EXPECT-EXIT: 4
//
// A `Square*` from C++ is passed to a C++ function that takes a `Shape*`. Both
// are Optionals in Carbon, and an Optional converts when its value does
// (docs/design/optional.md, "The type"), as a pointer to a derived class does
// (docs/design/expressions/implicit_conversions.md, "Pointer conversions").

import Cpp inline '''c++
struct Shape { int sides; };
struct Square : Shape { Square() { sides = 4; } };
inline Square* FindSquare() { static Square square; return &square; }
inline int SidesOf(Shape* shape) { return shape ? shape->sides : 0; }
''';

fn Run() -> i32 { return Cpp.SidesOf(Cpp.FindSquare()); }
