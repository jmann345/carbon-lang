// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// KNOWN-FAIL: OUTPUT-MISMATCH C++ takes the fields of a C++ base class to be where the vtable pointer is, if a Carbon class adds the first virtual function
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   1
//
// `Middle` adds the first virtual function to a C++ class, so its object starts
// with the pointer to the vtable, and the fields of the base come after it. C++
// has to know that. The program asks for the offset only: code that reads the
// field gets garbage, and stops a compiler with LLVM's assertions.

import Core library "io";
import Cpp inline '''c++
struct Plain {
  int id;
  explicit Plain(int id) : id(id) {}
};
''';

base class Middle {
  extend base: Cpp.Plain;
  virtual fn Get(self) -> i32 { return self.base.id; }
}

inline Cpp '''c++
inline bool HasRoomForVtablePointer() {
  return __builtin_offsetof(Carbon::Middle, id) >= sizeof(void*);
}
''';

fn Run() -> i32 {
  var middle: Middle = {.base = Cpp.Plain.Plain(1)};
  Core.Print(middle.Get());
  Core.Print(if Cpp.HasRoomForVtablePointer() then 1 else 0);
  return 0;
}
