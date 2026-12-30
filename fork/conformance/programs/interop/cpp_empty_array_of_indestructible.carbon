// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   7
//
// An object can be destroyed if all its subobjects can be, and an array of no
// elements has none (docs/design/values.md, "`Core.SubobjectDestroy`"). So the
// destructor of the element type doesn't have to be one that can be called.

import Core library "io";
import Cpp inline '''c++
struct Base { protected: ~Base() {} };
struct Permanent { ~Permanent() = delete; };
class Hidden { ~Hidden() {} };
''';

class Item {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(self.id); } }
}

class Holder {
  var none: array(partial Cpp.Permanent, 0);
  var item: Item;
}

fn Take[T: Core.Destroy](var unused object: T) {}

fn Run() {
  var unused a: array(Cpp.Base, 0) = ();
  var unused b: array(const Cpp.Permanent, 0) = ();
  var unused c: array(partial Cpp.Hidden, 0) = ();
  var unused d: (array(partial Cpp.Base, 0), array(Cpp.Hidden, 0)) = ((), ());
  Core.Print(1);
  Take(() as array(const (partial Cpp.Base), 0));
  Core.Print(2);
  var unused holder: Holder = {.none = (), .item = {.id = 7}};
}
