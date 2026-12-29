// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// KNOWN-FAIL: COMPILE-FAIL a choice payload must currently support a bytewise move, which std::string does not
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   ok
//   found-0123456789-abcdefghijklmnopqrstuvwxyz-0123456789
//   na
//   missing-abcdefghijklmnopqrstuvwxyz-0123456789-abcdefghij
//
// The result outlives both the source of Found and the match scrutinee.
// Missing returns a copy of the caller's fallback. No assignment is needed.

import Cpp inline '''c++
#include <cstdio>
#include <string>
inline void Show(const std::string& s) { std::puts(s.c_str()); }
''';

alias String = Cpp.std.string;

choice Lookup { Found(value: String), Missing }

fn Find(present: bool, input: str) -> Lookup {
  if (not present) { return Lookup.Missing; }
  var source: String = String.basic_string(input);
  return Lookup.Found(source);
}

fn Get(present: bool, input: str, default_value: String) -> String {
  match (Find(present, input)) {
    case .Found(value: String) => { return value; }
    case .Missing => {}
  }
  return default_value;
}

fn Read(present: bool, input: str, fallback: str) -> String {
  var backup: String = String.basic_string(fallback);
  return Get(present, input, backup);
}

fn Run() -> i32 {
  let a: String = Read(true, "ok", "wrong");
  let b: String = Read(true,
      "found-0123456789-abcdefghijklmnopqrstuvwxyz-0123456789", "wrong");
  let c: String = Read(false, "wrong", "na");
  let d: String = Read(false, "wrong",
      "missing-abcdefghijklmnopqrstuvwxyz-0123456789-abcdefghij");
  Cpp.Show(a);
  Cpp.Show(b);
  Cpp.Show(c);
  Cpp.Show(d);
  return 0;
}
