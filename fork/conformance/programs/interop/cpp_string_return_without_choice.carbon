// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   ok
//   found-0123456789-abcdefghijklmnopqrstuvwxyz-0123456789
//   na
//   missing-abcdefghijklmnopqrstuvwxyz-0123456789-abcdefghij
//
// The same input, local string, returned value and fallback as in
// choice_owns_cpp_string, with the selection performed by an if.

import Cpp inline '''c++
#include <cstdio>
#include <string>
inline void Show(const std::string& s) { std::puts(s.c_str()); }
''';

alias String = Cpp.std.string;

fn Find(input: str) -> String {
  var source: String = String.basic_string(input);
  return source;
}

fn Get(present: bool, input: str, default_value: String) -> String {
  if (present) {
    let value: String = Find(input);
    return value;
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
