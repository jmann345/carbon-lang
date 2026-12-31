// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH C++ takes an adapter of an `Optional` for an empty class, because the toolchain doesn't find out that destroying it does nothing
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   8
//   8
//
// An adapter has the data of the type that it adapts, so C++ copies and returns
// it with its value.

import Core library "io";
import Cpp;

class Maybe { adapt Core.Optional(i32); }

fn Make(n: i32) -> Maybe { return Core.Optional(i32).Some(n) as Maybe; }
fn Get(p: Maybe*) -> i32 {
  let optional: Core.Optional(i32) = *p as Core.Optional(i32);
  return if optional.HasValue() then optional.Get() else -1;
}

inline Cpp '''c++
inline int FromCpp() {
  Carbon::Maybe made = Carbon::Make(8);
  Carbon::Maybe copy = made;
  return Carbon::Get(&copy);
}
''';

fn Run() {
  var maybe: Maybe = Make(8);
  Core.Print(Get(&maybe));
  Core.Print(Cpp.FromCpp());
}
