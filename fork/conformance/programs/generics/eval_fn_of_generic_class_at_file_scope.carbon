// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// KNOWN-FAIL: COMPILE-FAIL the compiler stops at a `CHECK` if an `eval fn` of a generic class initializes a `let` at file scope from the address of a global
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//

import Core library "io";

class Pointer(T: type) {
  var n: i32;
  var p: T*;
  eval fn Make(n: i32, p: T*) -> Self { return {.n = n, .p = p}; }
}

var global: i32 = 7;
let pointer: Pointer(i32) = Pointer(i32).Make(3, &global);

fn Run() { Core.Print(pointer.n); }
