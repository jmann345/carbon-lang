// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// KNOWN-FAIL: OUTPUT-MISMATCH assignment in a checked generic skips destruction of the old choice payload
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   1
//   2
//   1
//   0
//
// Clearing a choice destroys its payload in a checked generic too. Missing
// owns nothing, so only the source remains alive after each assignment.

import Core library "io";
import Cpp inline '''c++
inline int live = 0;
struct [[clang::trivial_abi]] Item {
  int n;
  explicit Item(int x) : n(x) { ++live; }
  Item(const Item& x) : n(x.n) { ++live; }
  ~Item() { --live; }
};
''';

choice Lookup { Found(value: Cpp.Item), Missing }

fn Replace[T: Core.Copy & Core.Destroy](ref a: T, b: T) { a = b; }

fn Use() {
  var source: Cpp.Item = Cpp.Item.Item(7);
  var direct: Lookup = Lookup.Found(source);
  Core.Print(Cpp.live);
  direct = Lookup.Missing;
  Core.Print(Cpp.live);
  var via_generic: Lookup = Lookup.Found(source);
  Core.Print(Cpp.live);
  Replace(ref via_generic, Lookup.Missing);
  Core.Print(Cpp.live);
}

fn Run() -> i32 {
  Use();
  Core.Print(Cpp.live);
  return 0;
}
