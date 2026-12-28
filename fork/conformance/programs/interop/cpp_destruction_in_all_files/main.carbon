// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1111000
//   1
//   1111000
//   1111000
//   24
//   5
//   1
//
// Whether C++ has to destroy an object of a Carbon class depends on the impls of
// `Core.DestroyImpl`. Each file of a program has to give the same answer, also if
// it does not import an `impl` for another class, if it reaches the library with
// the `impl` only through another one, or if a library that it imports destroys an
// object.

import Core library "io";
import library "impls";
import library "imports_library";
import library "library";
import library "other";
import Cpp inline '''c++
#include <type_traits>
// One digit for each class, 1 if C++ has to destroy its objects.
template <typename... Classes>
constexpr int NeedDestructionInMain() {
  int digits = 0;
  ((digits = digits * 10 + !std::is_trivially_destructible_v<Classes>), ...);
  return digits;
}
''';

inline Cpp '''c++
int AskInLibrary();
int AskInOther();
int AskWithLibrary();
int AskInMain() {
  constexpr int answer = NeedDestructionInMain<
      Carbon::HasInClass, Carbon::HasAfterClass, Carbon::HasSpecific,
      Carbon::HasGeneric, Carbon::Scalars, Carbon::HasOtherSpecific,
      Carbon::HasBox>();
  return answer;
}

int Multiply(Carbon::HasBox box);
int MultiplyTwice(const Carbon::HasBox& box) { return Multiply(box) * 2; }
''';

fn Run() {
  Core.Print(Cpp.AskInLibrary());
  Core.Print(Cpp.AskWithLibrary());
  Core.Print(Cpp.AskInOther());
  Core.Print(Cpp.AskInMain());
  var has_box: HasBox = {.box = {.t = 3}, .n = 4};
  Core.Print(Cpp.MultiplyTwice(has_box));
  ReadAndDestroy();
}
