// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — synthesizing Carbon overloads for imported C++ types
// KNOWN-FAIL: COMPILE-FAIL the unary `*` and `->` of a C++ class are not imported
// EXPECT-EXIT: 42
//
// `*` and `->` reach the object of a C++ smart pointer: a C++ operator overload
// implements the Carbon operator (docs/design/README.md, "Operator
// overloading"), and dereferencing is one that a type can customize
// (docs/design/values.md, "Dereferencing customization").

import Cpp inline '''c++
#include <memory>
struct Size { int width; int height; };
inline std::unique_ptr<int> MakeInt() { return std::make_unique<int>(2); }
inline std::shared_ptr<Size> MakeSize() {
  return std::make_shared<Size>(Size{5, 8});
}
''';

fn Run() -> i32 {
  let n: Cpp.std.unique_ptr(i32) = Cpp.MakeInt();
  let size: Cpp.std.shared_ptr(Cpp.Size) = Cpp.MakeSize();
  return size->width * size->height + *n;
}
