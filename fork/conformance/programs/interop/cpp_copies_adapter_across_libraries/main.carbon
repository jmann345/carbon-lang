// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// COMPILE-ARGS: --clang-arg=-std=c++20
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   5
//   6
//   1
//   5
//   6
//   7
//   8
//   9
//
// The C++ code of two libraries copies the adapters and the choice of one of
// them. Both see the same class, also if a function of the other library has
// copied and destroyed objects in Carbon.

import Core library "io";
import Cpp;
import library "shapes";

inline Cpp '''c++
#include <type_traits>
#include <vector>

template <typename T>
constexpr bool IsPlainAdapter =
    std::is_trivially_copyable_v<T> && !std::is_empty_v<T>;
inline bool ArePlainAdapters() {
  return IsPlainAdapter<Carbon::Adapter> &&
         IsPlainAdapter<Carbon::Generic<int>>;
}

inline int CopyMadeAdapter() {
  Carbon::Adapter adapter = Carbon::MakeAdapter(5);
  std::vector<Carbon::Adapter> copies(3, adapter);
  return Carbon::GetAdapter(&copies[2]);
}
inline int CopyMadeGeneric() {
  auto generic = Carbon::MakeGeneric(6);
  std::vector<Carbon::Generic<int>> copies(3, generic);
  return Carbon::GetGeneric(&copies[2]);
}
inline int CopyMadeShape() {
  Carbon::Shape shape = Carbon::CopyShapeInCpp(7);
  std::vector<Carbon::Shape> copies(3, shape);
  return Carbon::GetShape(&copies[2]);
}
inline Carbon::Shape PassShape(Carbon::Shape shape) { return shape; }
''';

fn Run() -> i32 {
  Core.Print(UseShape());
  Core.Print(CopyAdapterInCpp(5));
  var shape: Shape = CopyShapeInCpp(6);
  Core.Print(GetShape(&shape));
  Core.Print(if Cpp.ArePlainAdapters() then 1 else 0);
  Core.Print(Cpp.CopyMadeAdapter());
  Core.Print(Cpp.CopyMadeGeneric());
  Core.Print(Cpp.CopyMadeShape());
  shape = Cpp.PassShape(MakeShape(8));
  Core.Print(GetShape(&shape));
  shape = Cpp.PassShape(CopyShapeInCpp(9));
  Core.Print(GetShape(&shape));
  return 0;
}
