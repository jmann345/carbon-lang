// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH the base of a temporary object is copied into a new object and not moved
// EXPECT-STDOUT:
//   0
//   0
//   0
//
// C++ moves the `Buffer` out of a temporary `File`. That is so for the result of
// a function and for that of a conversion function.

import Core library "io";
import Cpp inline '''c++
struct Named { int id = 5; };
struct Buffer {
  int copies = 0;
  Buffer() {}
  Buffer(const Buffer& other) : copies(other.copies + 1) {}
  Buffer(Buffer&& other) : copies(other.copies) {}
};
struct File : Named, Buffer {};
struct Opener {
  operator File() const { return File(); }
};
inline File Open() { return File(); }
inline int Copies(Buffer buffer) { return buffer.copies; }
''';

fn Run() -> i32 {
  var a: Cpp.Buffer = Cpp.Open();
  Core.Print(a.copies);
  var b: Cpp.Buffer = Cpp.Opener.Opener();
  Core.Print(b.copies);
  Core.Print(Cpp.Copies(Cpp.Open()));
  return 0;
}
