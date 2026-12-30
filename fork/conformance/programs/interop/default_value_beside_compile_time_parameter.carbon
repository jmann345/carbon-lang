// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   507
//   604
//   208
//   7
//   9
//   51
//   241
//   208
//   203
//   41
//   223
//   203
//   204
//   205
//
// C++ leaves out arguments of Carbon functions that have a compile-time
// parameter before or after a parameter with a default value
// (docs/design/functions_overloading.md, D-OV-4).

import Core library "io";
import Cpp;

fn After(b: i32 = 7, generic N: i32 = 5) -> i32 { return b + N * 100; }
fn Before(generic N: i32, b: i32 = 8) -> i32 { return b + N * 100; }
fn AfterDefault(generic N: i32 = 7, b: i32 = 8) -> i32 { return b + N * 100; }
fn EmptyBefore(a: i32, () = (), generic N: i32 = 7) -> i32 {
  return a + N * 10;
}
fn EmptyBetween(generic N: i32 = 7, () = (), b: i32 = 8) -> i32 {
  return b + N * 10;
}
fn Dependent(generic N: i32, b: i32 = N) -> i32 { return b + N * 100; }
class Box { var n: i32; }
fn MakeBox() -> Box { return {.n = 5}; }
fn NotCopied(generic N: i32, b: Box = {.n = 4}) -> i32 {
  return b.n + N * 100;
}
fn AfterType(b: i32 = 7, unused generic T: type = i32) -> i32 { return b; }
fn AfterTemplate(b: i32 = 9, unused template T: type = i32) -> i32 {
  return b;
}
fn Several(generic N: i32, b: i32, c: i32 = 4) -> i32 {
  return N * 100 + c * 10 + b;
}
fn Same[T: type](unused a: T, unused b: T, c: i32 = 5) -> i32 { return c * 10 + 1; }

inline Cpp '''c++
inline int LeaveOut() { return Carbon::After<5>(); }
inline int PassAll() { return Carbon::After<6>(4); }
inline int CallBefore() { return Carbon::Before<2>(); }
inline int CallAfterType() { return Carbon::AfterType<int>(); }
inline int CallAfterTemplate() { return Carbon::AfterTemplate<int>(); }
inline int CallSame() { return Carbon::Same(1, 2); }
inline int CallSeveral() { return Carbon::Several<2>(1); }
inline int LeaveOutLast() { return Carbon::AfterDefault<2>(); }
inline int PassLast() { return Carbon::AfterDefault<2>(3); }
inline int CallDependent() { return Carbon::Dependent<2>(3); }
using Result = decltype(Carbon::Before<2>(3));
inline Result CallAfterDecltype() { return Carbon::Before<2>(4); }
inline int CallNotCopied() { return Carbon::NotCopied<2>(Carbon::MakeBox()); }
inline int CallEmptyBefore() { return Carbon::EmptyBefore<4>(1); }
inline int CallEmptyBetween() { return Carbon::EmptyBetween<22>(3); }
''';

fn Run() {
  Core.Print(Cpp.LeaveOut());
  Core.Print(Cpp.PassAll());
  Core.Print(Cpp.CallBefore());
  Core.Print(Cpp.CallAfterType());
  Core.Print(Cpp.CallAfterTemplate());
  Core.Print(Cpp.CallSame());
  Core.Print(Cpp.CallSeveral());
  Core.Print(Cpp.LeaveOutLast());
  Core.Print(Cpp.PassLast());
  Core.Print(Cpp.CallEmptyBefore());
  Core.Print(Cpp.CallEmptyBetween());
  Core.Print(Cpp.CallDependent());
  Core.Print(Cpp.CallAfterDecltype());
  Core.Print(Cpp.CallNotCopied());
}
