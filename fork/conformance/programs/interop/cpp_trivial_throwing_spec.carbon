// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH a thunk hides a defaulted trivial destructor declared noexcept(false) when exceptions are enabled
// COMPILE-ARGS: --clang-arg=-std=c++20
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   1
//   7
//
// Both destructors are trivial. The explicit exception specification
// changes the route through the importer even though neither does work.

import Core library "io";
import Cpp inline '''c++
struct May {
  explicit May(int x) noexcept : n(x) {}
  int n;
  ~May() noexcept(false) = default;
};
struct Ok { int n; ~Ok() = default; };
static_assert(__is_trivially_destructible(May));
static_assert(__is_trivially_destructible(Ok));
''';

interface Kind { fn Get() -> i32; }
match_first {
  impl forall [T: Core.TrivialDestroy] T as Kind {
    fn Get() -> i32 { return 1; }
  }
  impl forall [T: type] T as Kind {
    fn Get() -> i32 { return 2; }
  }
}

fn Query(generic T: type) -> i32 { return T.(Kind.Get)(); }

fn Run() {
  Core.Print(Query(Cpp.May));
  Core.Print(Query(Cpp.Ok));
  var x: Cpp.May = Cpp.May.May(7);
  Core.Print(x.n);
}
