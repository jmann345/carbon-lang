// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: C++ interop — importing C++ templates, instantiating on Carbon types
// KNOWN-FAIL: LINK-FAIL a call of `std::move` is not emitted, so the program does not link
// EXPECT-EXIT: 5
//
// `std::move` is called as any C++ function template is, here to initialize one
// string from another: the standard library's templates work the same way
// (docs/design/interoperability/README.md, "Using C++ templates").

import Cpp inline '''c++
#include <string>
#include <utility>
inline std::string Hello() { return "hello"; }
''';

fn Run() -> i32 {
  var from: Cpp.std.string = Cpp.Hello();
  let to: Cpp.std.string = Cpp.std.move(ref from);
  return to.size() as i32;
}
