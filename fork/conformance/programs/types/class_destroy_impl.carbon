// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: COMPILE-FAIL a class cannot implement `Core.Destroy`, only the part of it that the prelude calls `Core.DestroyImpl`
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   7
//
// A class's `Core.Destroy.Op` runs when a variable of the class goes out of
// scope (docs/design/values.md, "`Core.Destroy`" and "`Core.StaticDestroy`"):
// `file` is still open at the first print and closed at the end of `Run`.

import Core library "io";

class File {
  var id: i32;
  impl as Core.Destroy {
    fn Op(ref self) { Core.Print(self.id); }
  }
}

fn Run() {
  var unused file: File = {.id = 7};
  Core.Print(1);
}
