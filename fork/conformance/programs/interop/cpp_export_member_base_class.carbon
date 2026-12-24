// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   1
//   4
//   1
//
// The base class of a class is a member of it, and has a member class as its base
// class too. C++ uses the innermost base class first.

import Core library "io";
import Cpp;

inline Cpp '''
struct Tag { int t; explicit Tag(int t) : t(t) {} Tag(const Tag& o) : t(o.t) {} };
''';

class Outer {
  base class Root { var r: i32; }
  base class Middle { extend base: Root; var tag: Cpp.Tag; }
  extend base: Middle;
}

fn MakeRoot() -> Outer.Root { return {.r = 1}; }
fn MakeMiddle() -> Outer.Middle { return {.base = {.r = 4}, .tag = Cpp.Tag.Tag(5)}; }
fn GetR(p: Outer.Middle*) -> i32 { return p->r; }

inline Cpp '''
int UseRoot() { return Carbon::MakeRoot().r; }
int IsBase() { return __is_base_of(Carbon::Outer::Root, Carbon::Outer::Middle); }
int CopyMiddle() {
  auto middle = Carbon::MakeMiddle();
  auto copy = middle;
  return Carbon::GetR(&copy);
}

// `Outer` has an implicit copy assignment.
template <typename T>
int HasCopyAssignment(decltype(static_cast<T& (T::*)(const T&)>(&T::operator=))) { return 1; }
template <typename T> int HasCopyAssignment(...) { return 0; }
int OuterHasCopyAssignment() { return HasCopyAssignment<Carbon::Outer>(nullptr); }
''';

fn Run() -> i32 {
  Core.Print(Cpp.UseRoot());
  Core.Print(Cpp.IsBase());
  Core.Print(Cpp.CopyMiddle());
  Core.Print(Cpp.OuterHasCopyAssignment());
  return 0;
}
