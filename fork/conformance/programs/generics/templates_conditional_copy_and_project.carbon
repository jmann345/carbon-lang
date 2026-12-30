// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   103
//   -3
//   13
//   -13
//   107
//   17
//   -17
//   -3
//   3
//   7
//   -7
//
// Returning a Ticket copies the selected value before the source dies.
// Returning its integer field needs no Ticket copy. Each fresh source
// dies before the caller prints the result. The named source dies last.

import Core library "io";

class Ticket {
  var id: i32;
  fn Make() -> Self { return {.id = 3}; }
  impl as Core.Copy {
    fn Op(self) -> Self {
      Core.Print(100 + self.id);
      return {.id = self.id + 10};
    }
  }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}

fn Pick[template T: type](fresh: bool, named: T) -> T {
  return if fresh then T.Make() else named;
}

fn Project[template T: type](fresh: bool, named: T) -> val i32 {
  return if fresh then T.Make().id else named.id;
}

fn Run() {
  var named: Ticket = {.id = 7};
  Core.Print(Pick(true, named).id);
  Core.Print(Pick(false, named).id);
  Core.Print(Project(true, named));
  Core.Print(Project(false, named));
}
