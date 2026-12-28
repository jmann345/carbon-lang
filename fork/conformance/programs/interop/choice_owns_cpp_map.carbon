// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// KNOWN-FAIL: COMPILE-FAIL a choice can't hold a C++ object that can't be moved by copying its bytes
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3003
//   6004
//   3003
//   6004
//
// A `std::map` points into itself, so its bytes can't be copied to move it. A
// choice owns such a payload too (docs/design/ownership.md, rule 7): directly,
// inside of a Carbon class, when the choice is in a `Core.Optional`, and after an
// assignment.

import Core library "io";
import Cpp inline '''
#include <map>
using Map = std::map<int, int>;
inline auto MakeMap(int n) -> Map {
  Map m;
  for (int i = 0; i < n; ++i) {
    m[i] = i;
  }
  return m;
}
// 1000 times the sum of the values, plus the number of them. It ends on a map
// that was moved by copying its bytes too.
inline auto Sum(const Map& m) -> int {
  int sum = 0;
  int count = 0;
  for (auto it = m.begin(); it != m.end() && count < 100; ++it, ++count) {
    sum += it->second;
  }
  return sum * 1000 + count;
}
''';

choice Data { Some(m: Cpp.Map), None }

class Box {
  var m: Cpp.Map;
  impl as Core.Copy { fn Op(self) -> Self { return {.m = self.m}; } }
}
choice Boxed { Some(b: Box), None }

fn Show(d: Data) {
  match (d) {
    case .Some(m: Cpp.Map) => { Core.Print(Cpp.Sum(m)); }
    case .None => { Core.Print(-1); }
  }
}

fn ShowBoxed(d: Boxed) {
  match (d) {
    case .Some(b: Box) => { Core.Print(Cpp.Sum(b.m)); }
    case .None => { Core.Print(-1); }
  }
}

fn Run() {
  var a: Data = Data.Some(Cpp.MakeMap(3));
  var b: Data = a;
  Show(b);
  var c: Boxed = Boxed.Some({.m = Cpp.MakeMap(4)});
  var d: Boxed = c;
  ShowBoxed(d);
  var o: Core.Optional(Data) = Core.Optional(Data).Some(a);
  Show(o.Get());
  b = Data.Some(Cpp.MakeMap(4));
  Show(b);
}
