// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// KNOWN-FAIL: OUTPUT-MISMATCH C++ takes the fields of a base class to be where the vtable pointer is, if a Carbon class adds the first virtual function
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   1
//   1
//   1
//
// `OverCpp` and `OverCarbon` add the first virtual function to a class, so their
// objects start with the pointer to the vtable, and the fields of the base come
// after it. C++ has to know that. The program asks for the offset only: code that
// reads the field gets garbage, and stops a compiler with LLVM's assertions.

import Core library "io";
import Cpp inline '''c++
struct CppPlain {
  int id;
  explicit CppPlain(int id) : id(id) {}
};
''';

base class CarbonPlain { var id: i32; }

base class OverCpp {
  extend base: Cpp.CppPlain;
  virtual fn Get(self) -> i32 { return self.base.id; }
}

base class OverCarbon {
  extend base: CarbonPlain;
  virtual fn Get(self) -> i32 { return self.base.id; }
}

inline Cpp '''c++
inline int OverCppHasRoom() {
  return __builtin_offsetof(Carbon::OverCpp, id) >= sizeof(void*);
}
inline int OverCarbonHasRoom() {
  return __builtin_offsetof(Carbon::OverCarbon, id) >= sizeof(void*);
}
''';

fn Run() -> i32 {
  var over_cpp: OverCpp = {.base = Cpp.CppPlain.CppPlain(1)};
  Core.Print(over_cpp.Get());
  Core.Print(Cpp.OverCppHasRoom());

  var over_carbon: OverCarbon = {.base = {.id = 1}};
  Core.Print(over_carbon.Get());
  Core.Print(Cpp.OverCarbonHasRoom());
  return 0;
}
