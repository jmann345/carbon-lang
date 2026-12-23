// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Declares two abstract classes. The first one has a destructor and an
// `abstract fn`, the second one only a field.

library "shapes";

import Core library "io";

class Item {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(self.id); } }
}

abstract class Shape {
  var item: Item;
  abstract fn Area(self) -> i32;
  fn Twice(self) -> i32 { return 2 * self.Area(); }
  impl as Core.DestroyImpl { fn Op(ref unused self) { Core.Print(12); } }
}

abstract class Named {
  extend base: Shape;
  var name: Item;
}

fn Twice(shape: Shape*) -> i32 { return shape->Twice(); }
