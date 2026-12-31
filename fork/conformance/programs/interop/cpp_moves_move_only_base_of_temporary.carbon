// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: COMPILE-FAIL the base of a temporary object is copied into a new object and not moved, which is an error if it can only be moved
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   8
//   8
//   8
//
// C++ moves the `Buffer` out of a temporary `File`, also if a `Buffer` can't be
// copied. That is so for the result of a function and for that of a conversion
// function.

import Core library "io";
import Cpp inline '''c++
struct Buffer {
  int size = 8;
  Buffer() {}
  Buffer(Buffer&& other) : size(other.size) {}
};
struct File : Buffer {};
struct Opener {
  operator File() const { return File(); }
};
inline File Open() { return File(); }
inline int Size(Buffer buffer) { return buffer.size; }
''';

fn Run() -> i32 {
  var a: Cpp.Buffer = Cpp.Open();
  Core.Print(a.size);
  var b: Cpp.Buffer = Cpp.Opener.Opener();
  Core.Print(b.size);
  Core.Print(Cpp.Size(Cpp.Opener.Opener()));
  return 0;
}
