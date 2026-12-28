// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "library";

import Core library "io";
import Cpp;

class Item {
  var n: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(self.n); }
  }
}

// Mark each array before destroying its elements as the prelude does.
impl array(Item, 2) as Core.DestroyImpl {
  fn Op(ref self) {
    Core.Print(10 * self[0].n + self[1].n);
    Core.SelfDestruct(ref self[1]);
    Core.SelfDestruct(ref self[0]);
  }
}

class Holder {
  var a: array(Item, 2);
  var middle: Item;
  var b: array(Item, 2);
  impl as Core.DestroyImpl {
    fn Op(ref unused self) { Core.Print(90); }
  }
}

fn Make() -> Holder {
  return {.a = ({.n = 1}, {.n = 2}), .middle = {.n = 5},
          .b = ({.n = 3}, {.n = 4})};
}

inline Cpp '''c++
inline void UseInLibrary() { Carbon::Holder x = Carbon::Make(); }
''';

fn Use() { Cpp.UseInLibrary(); }
