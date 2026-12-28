// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   -4
//   5
//   -5
//
// The type parameter distinguishes adapters. Each value is passed as an
// integer. The old object must be destroyed before storing the new value.

import Core library "io";

class Count(T: type) {
  adapt i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-(self as i32)); }
  }
}

impl forall [T: type] Count(T) as Core.Copy {
  fn Op(self) -> Count(T) = "primitive_copy";
}

fn Next[T: type](ref c: Count(T)) {
  c = ((c as i32) + 1) as Count(T);
}

fn Run() -> i32 {
  var c: Count(bool) = (4 as i32) as Count(bool);
  Next(ref c);
  Core.Print(c as i32);
  return 0;
}
