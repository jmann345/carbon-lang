// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// KNOWN-FAIL: COMPILE-FAIL a choice can't be assigned if its payload can't be moved by copying its bytes
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3003
//   6004
//   -1
//
// Assignment destroys the old value and puts the new one into its place
// (docs/design/ownership.md, rule 5), also when the payload is a C++ object with
// a move constructor.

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

fn Show(d: Data) {
  match (d) {
    case .Some(m: Cpp.Map) => { Core.Print(Cpp.Sum(m)); }
    case .None => { Core.Print(-1); }
  }
}

fn Run() {
  var a: Data = Data.Some(Cpp.MakeMap(3));
  var b: Data = Data.None;
  b = a;
  Show(b);
  b = Data.Some(Cpp.MakeMap(4));
  Show(b);
  b = Data.None;
  Show(b);
}
