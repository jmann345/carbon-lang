// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH a C++23 record with an implicit trivial destructor selects the fallback impl
// COMPILE-ARGS: --clang-arg=-std=c++23
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   2
//   1
//   2
//   2
//
// The first impl applies only when both the native subobject operation
// and Carbon's own destruction do nothing.

import Core library "io";
import Cpp inline '''c++
struct Plain {};
struct Native { constexpr ~Native() {} };
struct Custom {};
static_assert(__is_trivially_destructible(Plain));
static_assert(!__is_trivially_destructible(Native));
''';

impl Cpp.Custom as Core.DestroyImpl {
  fn Op(ref unused self) { Core.Print(3); }
}

interface Kind { fn Get() -> i32; }

match_first {
  impl forall [T: Core.TrivialDestroy] T as Kind {
    fn Get() -> i32 { return 1; }
  }
  impl forall [T: type] T as Kind { fn Get() -> i32 { return 2; } }
}

fn Query(generic T: type) -> i32 { return T.(Kind.Get)(); }

fn Run() {
  Core.Print(Cpp.Plain.(Kind.Get)());
  Core.Print(Cpp.Native.(Kind.Get)());
  Core.Print(Cpp.Custom.(Kind.Get)());
  Core.Print(Query(Cpp.Plain));
  Core.Print(Query(Cpp.Native));
  Core.Print(Query(Cpp.Custom));
}
