// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH a class with a C++ class as an argument `T: Core.Destroy` is another type in each file if Carbon calls the destructor through a thunk, so the `impl` for it is not found
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   2
//
// Both files declare the C++ class. A type has the same `impl` in each file
// (docs/design/generics/terminology.md, "Coherence"). Carbon calls a destructor
// that can throw through a thunk. The thunk is a part of the type, and each file
// makes its own. The same happens for a `constexpr` destructor, which every
// trivial one is in C++20.

import Core library "io";
import Cpp inline '''c++
struct Plain { ~Plain() noexcept(false) {} };
''';
import library "box";

fn Run() -> i32 {
  Core.Print(KindInLibrary());
  Core.Print(Box(Cpp.Plain).(Kind.Get)());
  return 0;
}
