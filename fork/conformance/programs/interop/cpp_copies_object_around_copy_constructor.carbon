// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   20
//   11
//   111
//
// C++ copies an object that contains one of a class with a copy constructor
// from Carbon, and calls that constructor: for a C++ struct around it, once with
// `ref` to `const Self` and once with `ref Self`, and for a Carbon class.

import Core library "io";
import Cpp;

class Counted {
  var copies: i32*;
  fn Counted(ref other: const Self) -> Self {
    *other.copies += 10;
    return {.copies = other.copies};
  }
}
class Copied {
  var a: i32;
  fn Copied(ref other: Self) -> Self { return {.a = other.a + 10}; }
  fn Make(a: i32) -> Self { return {.a = a}; }
}
class Outer {
  var copied: Copied;
  var b: i32;
}
fn Take(outer: Outer) -> i32 { return outer.copied.a + outer.b; }

inline Cpp '''c++
struct AroundCounted { Carbon::Counted counted; };
inline void ByValue(AroundCounted) {}
inline void CopyCounted(const Carbon::Counted& counted) {
  AroundCounted around{Carbon::Counted(counted)};
  ByValue(around);
}
struct AroundCopied { Carbon::Copied copied; };
inline int CopyCopied() {
  AroundCopied around{Carbon::Copied::Make(1)};
  AroundCopied copy = around;
  return copy.copied.a;
}
inline int CopyOuter(Carbon::Outer& outer) { return Carbon::Take(outer); }
''';

fn Run() {
  var copies: i32 = 0;
  var counted: Counted = {.copies = &copies};
  Cpp.CopyCounted(counted);
  Core.Print(copies);
  Core.Print(Cpp.CopyCopied());
  var outer: Outer = {.copied = {.a = 1}, .b = 100};
  Core.Print(Cpp.CopyOuter(ref outer));
}
