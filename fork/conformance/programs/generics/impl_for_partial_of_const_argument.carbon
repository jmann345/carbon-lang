// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// KNOWN-FAIL: COMPILE-FAIL an `impl` for each `partial T` isn't found in a specific for a `const` type
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   7
//
// A checked generic that passes its own check can't fail for an argument. For
// `T = const C`, the type `partial T` is `const (partial C)` (fork decision
// F-047).

import Core library "io";

base class C { var n: i32; }

interface I { fn F() -> i32; }
impl forall [T: type] partial T as I { fn F() -> i32 { return 7; } }

fn Call[T: type](unused p: T*) -> i32 { return (partial T).(I.F)(); }

fn Run() {
  var object: C = {.n = 1};
  Core.Print(Call(&object));
  var constant: const C = {.n = 1};
  Core.Print(Call(&constant));
}
