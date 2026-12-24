// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH C++ takes an adapter of a class with a C++ copy constructor for an empty class, so copying it copies nothing
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   41
//   41
//
// C++ copies an adapter of a C++ class as it copies that class, here a
// `std::string`.

import Core library "io";
import Cpp inline '''c++
#include <string>
inline std::string MakeString() {
  return "a string that is too long for the object.";
}
inline int Size(const std::string& s) { return s.size(); }
''';

class Adapter { adapt Cpp.std.string; }

fn Make() -> Adapter { return Cpp.MakeString() as Adapter; }
fn Print(p: Adapter*) { Core.Print(Cpp.Size(*p as Cpp.std.string)); }

inline Cpp '''c++
inline void CopyAndPrint() {
  Carbon::Adapter adapter = Carbon::Make();
  Carbon::Print(&adapter);
  Carbon::Adapter copy = adapter;
  Carbon::Print(&copy);
}
''';

fn Run() -> i32 {
  Cpp.CopyAndPrint();
  return 0;
}
