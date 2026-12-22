// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   0
//   1
//   100
//   0
//
// An object of type `const C` is destroyed as a `C` is, and the fields of a
// class are destroyed after the class's own destructor, which is `Owner`'s 100
// (docs/design/values.md, "`Core.Destroy`" and "`Core.StaticDestroy`").
// `Tracked` counts its live objects through a pointer.

import Core library "io";

class Tracked {
  var live: i32*;
  impl as Core.DestroyImpl { fn Op(ref self) { --*self.live; } }
}

class Owner {
  var field: Tracked;
  impl as Core.DestroyImpl { fn Op(ref unused self) { Core.Print(100); } }
}

fn Make(live: i32*) -> Tracked {
  ++*live;
  return {.live = live};
}

fn HoldConst(live: i32*) {
  var unused held: const Tracked = Make(live);
  Core.Print(*live);
}

fn HoldOwner(live: i32*) {
  var unused held: Owner = {.field = Make(live)};
  Core.Print(*live);
}

fn Run() {
  var live: i32 = 0;
  HoldConst(&live);
  Core.Print(live);
  HoldOwner(&live);
  Core.Print(live);
}
