// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "holder";

import Core library "io";

class Resource {
  var n: i32;
  impl as Core.Copy {
    fn Op(self) -> Self {
      Core.Print(self.n + 1000);
      return {.n = self.n + 10};
    }
  }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.n); } }
}

choice Holder { Some(r: Resource), Number(n: i32), None }

fn Make(n: i32) -> Holder {
  if (n == 0) { return Holder.None; }
  return Holder.Some({.n = n});
}

fn CopyInLibrary(p: Holder*) { var unused h: Holder = *p; }
