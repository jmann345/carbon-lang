// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: C++ interop — importing C++ templates, instantiating on Carbon types
// KNOWN-FAIL: LINK-FAIL the C++ variables that a generic function of another library uses are not emitted
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   49
//
// The code of `Bump(true)` is emitted for this file. The C++ variables that it uses
// are inline, so each file that uses them has to emit them, and this file's C++
// doesn't have them. Without `import Cpp`, the compiler crashes in lowering.

import Core library "io";
import Cpp;
import library "counter";

fn Run() -> i32 {
  Core.Print(Bump(true));
  return 0;
}
