// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   3
//   100
//   1100
//   100
//   100
//
// A function with the name of the class that takes `ref Self` is a copy
// constructor for C++. So C++ copies an object only with it, and not from a
// `const` object or a temporary, unless it takes a `ref` to `const`.

import Core library "io";
import Cpp;

class Handle {
  var owners: i32*;
  fn Handle(ref other: Self) -> Self {
    *other.owners += 1;
    return {.owners = other.owners};
  }
}
class FromConst {
  var owners: i32*;
  fn FromConst(ref other: const Self) -> Self {
    *other.owners += 1;
    return {.owners = other.owners};
  }
}
class WithDefault {
  var a: i32;
  fn WithDefault(ref other: Self, step: i32 = 100) -> Self {
    return {.a = other.a + step};
  }
}
class Generic(T: Core.Copy) {
  var a: T;
  fn Generic(ref other: Self) -> Self { return {.a = other.a}; }
}

inline Cpp '''c++
// 1000 if C++ can copy a `const` object, 100 for one that isn't, 10 for a
// temporary, and 1 if a copy of the bytes is enough.
template <class T> constexpr int Copies() {
  return __is_constructible(T, const T&) * 1000 +
         __is_constructible(T, T&) * 100 + __is_constructible(T, T&&) * 10 +
         __is_trivially_copyable(T);
}
inline void CopyHandle(Carbon::Handle& handle) { Carbon::Handle copy(handle); }
inline void CopyConst(const Carbon::FromConst& object) {
  Carbon::FromConst copy(object);
}
inline int AskHandle() { return Copies<Carbon::Handle>(); }
inline int AskFromConst() { return Copies<Carbon::FromConst>() / 100 * 100; }
inline int AskWithDefault() { return Copies<Carbon::WithDefault>(); }
inline int AskGeneric() { return Copies<Carbon::Generic<int>>(); }
''';

fn Run() {
  var owners: i32 = 1;
  var handle: Handle = {.owners = &owners};
  Cpp.CopyHandle(ref handle);
  Core.Print(owners);
  let object: FromConst = {.owners = &owners};
  Cpp.CopyConst(object);
  Core.Print(owners);
  Core.Print(Cpp.AskHandle());
  Core.Print(Cpp.AskFromConst());
  Core.Print(Cpp.AskWithDefault());
  Core.Print(Cpp.AskGeneric());
}
