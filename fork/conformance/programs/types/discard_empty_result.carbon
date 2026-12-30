// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   9
//   2
//   3
//   9
//
// Neither call needs result storage to pass any bytes. The first result
// ends with the call statement. The second belongs to the variable.

import Core library "io";

class Empty {
  adapt {};
  impl as Core.DestroyImpl {
    fn Op(ref unused self) { Core.Print(9); }
  }
}

fn Make(n: i32) -> Empty {
  Core.Print(n);
  return {} as Empty;
}

fn Run() {
  Make(1);
  var held: Empty = Make(2);
  held;
  Core.Print(3);
}
