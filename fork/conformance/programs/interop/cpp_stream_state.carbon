// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes on a call of a method from a virtual base of a C++ stream
// EXPECT-EXIT: 42
//
// Carbon checks that a read from a C++ stream succeeded. `fail` is a member of
// a public base class of the stream (docs/design/interoperability/README.md,
// "Accessing C++ classes, structs, and members").

import Cpp library "<sstream>";

fn Run() -> i32 {
  var stream: Cpp.std.stringstream;
  stream << 42;
  var n: i32 = 0;
  stream >> n;
  if (stream.fail()) { return 1; }
  return n;
}
