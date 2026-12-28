// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   100
//   13
//   -13
//   100
//   -13
//   13
//   3
//   -3
//
// A matching signature needs no thunk. The argument copy lives to the end
// of the direct call's full expression or the return in the checked caller.

import Core library "io";

class Argument {
  var x: i32;
  impl as Core.Copy {
    fn Op(self) -> Self {
      Core.Print(100);
      return {.x = self.x};
    }
  }
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-self.x); }
  }
}

interface Get { fn Read(ref self, var arg: Argument) -> i32; }
class Holder { var n: i32; }
impl Holder as Get {
  fn Read(ref self, var arg: Argument) -> i32 {
    arg.x += 10;
    self.n = arg.x;
    return self.n;
  }
}

fn Checked[T: Get](ref x: T, ref arg: Argument) -> i32 {
  return x.(Get.Read)(arg);
}

fn Run() {
  var b: Holder = {.n = 7};
  var arg: Argument = {.x = 3};
  Core.Print(b.(Get.Read)(arg));
  Core.Print(Checked(ref b, ref arg));
  Core.Print(arg.x);
}
