// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   7
//   1
//
// The class of the view has a constructor that converts from anything, the class of
// the variable included. The view is the variable all the same, and not a copy.

import Core library "io";
import Cpp;

inline Cpp '''c++
struct Any {
  Any() = default;
  template <typename T> Any(const T&) : value(99) {}
  int value = 7;
};
''';

class Wrapper {
  adapt Cpp.Any;
}

var wrapper: Wrapper = Cpp.Any.Any() as Wrapper;
let ref view: const Cpp.Any = wrapper as Cpp.Any;

inline Cpp '''c++
const void* Variable() { return &Carbon::wrapper; }
int ReadView() { return Carbon::view.value; }
int IsSame() { return Variable() == &Carbon::view; }
''';

fn Run() -> i32 {
  Core.Print(view.value);
  Core.Print(Cpp.ReadView());
  Core.Print(Cpp.IsSame());
  return 0;
}
