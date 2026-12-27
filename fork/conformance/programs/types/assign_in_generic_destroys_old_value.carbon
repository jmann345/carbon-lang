// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: OUTPUT-MISMATCH an assignment in a checked generic does not destroy the value it overwrites
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   8
//   108
//   -7
//   -8
//   1000
//   -108
//
// An assignment destroys the old value of the left side in a checked generic
// too (docs/design/assignment.md). An object prints its number when it is made
// and minus that when it is destroyed; a copy adds 100.

import Core library "io";

class Obj {
  var n: i32;
  fn Make(n: i32) -> Obj {
    Core.Print(n);
    return {.n = n};
  }
  impl as Core.Copy {
    fn Op(self) -> Obj {
      Core.Print(self.n + 100);
      return {.n = self.n + 100};
    }
  }
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-self.n); }
  }
}

fn AssignG[T: Core.Copy & Core.Destroy](ref a: T, b: T) { a = b; }

fn Run() -> i32 {
  var a: Obj = Obj.Make(7);
  AssignG(ref a, Obj.Make(8));
  Core.Print(1000);
  return 0;
}
