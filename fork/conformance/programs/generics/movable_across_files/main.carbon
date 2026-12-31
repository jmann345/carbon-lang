// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   1
//   1
//   1
//   1
//   1
//   1
//   1
//   1
//   0
//   1
//   1
//   8

// The proof is the same for types, generics and interfaces of another library,
// and a generic that has no bound to prove it asks at each specific.

import Core library "io";
import library "types";

interface Answer { fn Get() -> i32; }
class Ask(T: type) {}
match_first {
  impl forall [T: Core.Movable] Ask(T) as Answer {
    fn Get() -> i32 { return 1; }
  }
  impl forall [T: type] Ask(T) as Answer {
    fn Get() -> i32 { return 0; }
  }
}

fn Print(generic T: type) { Core.Print((Ask(T) as Answer).Get()); }
fn PrintBox[T: Core.Destroy](unused p: T*) { Print(Box(T)); }
fn Require[T: RequiresMovable](p: Box(T)*) { Core.Print(Bounded(p)); }

fn Run() {
  Print(Dynamic);
  Print(Final);
  Print(OfDynamic);
  Print(Box(Dynamic));
  Print(OfBox(Dynamic));
  Print(Slot(Dynamic));
  Print(Slot(OfDynamic));
  Print(Maybe(i32));
  Print(Box(OfDynamic));
  Print(Core.MaybeUnformed(Dynamic));
  var d: Dynamic = {.n = 1};
  PrintBox(&d);
  var f: Box(Final) = {.v = {.base = {.n = 1}}};
  Require(&f);
  var a: i32 = 7;
  Replace(ref a, 8 as i32);
  Core.Print(a);
}
