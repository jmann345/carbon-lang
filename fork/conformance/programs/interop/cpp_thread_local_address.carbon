// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: C++ interop: threading, atomics, memory model, synchronization
// COMPILE-ARGS: --optimize=none
// KNOWN-FAIL: RUN-FAIL the address of a C++ `thread_local` variable in a `let` at file scope is taken for a constant
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//
// The address of a `thread_local` variable is known only at run time. Optimized
// code hides the defect.

import Core library "io";
import Cpp inline '''c++
inline thread_local int counter = 5;
''';

let counter: i32* = &Cpp.counter;

fn Run() -> i32 {
  Core.Print(*counter);
  return 0;
}
