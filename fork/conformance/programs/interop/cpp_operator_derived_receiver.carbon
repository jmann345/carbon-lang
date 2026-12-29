// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — synthesizing Carbon overloads for imported C++ types
// KNOWN-FAIL: OUTPUT-MISMATCH the inherited operator mutates the caller's base subobject
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   13
//   40
//   13
//   40
//
// A Carbon value stays read-only when its operator comes from a C++ base.

import Core library "io";
import Cpp inline '''c++
struct Key { int k; };
struct Counter {
  int hits;
  int operator+(Key k) { ++hits; return k.k; }
  int operator+(Key k) const { return 10 + k.k; }
};
''';

class Derived { extend base: Cpp.Counter; }

fn Direct(x: Derived, y: Cpp.Key) -> i32 { return x + y; }

fn Checked[U: type, T: Core.AddWith(U) where .Result = i32](x: T, y: U)
    -> i32 {
  return x + y;
}

fn Run() {
  var key: Cpp.Key = Cpp.Key.Key();
  key.k = 3;
  var d: Derived = {.base = Cpp.Counter.Counter()};
  d.hits = 40;
  Core.Print(Direct(d, key));
  Core.Print(d.hits);
  Core.Print(Checked(d, key));
  Core.Print(d.hits);
}
