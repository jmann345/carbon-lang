// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: tuple/array library parts
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes in lowering for an array whose elements have to be destroyed, in a file that does not use `i32`
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   udd
//
// The prelude destroys an array with a counter of type `i32`. In a file that
// uses `i32` anywhere, this works.

import Cpp inline '''c++
#include <stdio.h>
inline void Report(char what) { putchar(what); }
''';

class Item {
  impl as Core.DestroyImpl {
    fn Op(ref self) { Cpp.Report('d'); }
  }
}

fn Make() -> array(Item, 2) { return ({}, {}); }

fn Run() {
  var unused items: array(Item, 2) = Make();
  Cpp.Report('u');
}
