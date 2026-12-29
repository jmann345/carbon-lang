// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Single inheritance
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   20
//   3
//   40
//   5
//   60
//
// The base class of an object can be an adapter of a type that is initialized by
// a copy.

import Core library "io";

var global: i32 = 3;

base class Number {
  adapt i32;
  impl as Core.Copy {
    fn Op(self) -> Self { return (self as i32).(Core.Copy.Op)() as Self; }
  }
}
base class Flag {
  adapt bool;
  impl as Core.Copy {
    fn Op(self) -> Self { return (self as bool).(Core.Copy.Op)() as Self; }
  }
}
base class Pointer {
  adapt i32*;
  impl as Core.Copy {
    fn Op(self) -> Self { return (self as i32*).(Core.Copy.Op)() as Self; }
  }
}
base class Tuple {
  adapt (i32,);
  impl as Core.Copy {
    fn Op(self) -> Self { return (self as (i32,)).(Core.Copy.Op)() as Self; }
  }
}
base class Empty {
  adapt ();
  impl as Core.Copy {
    fn Op(self) -> Self { return (self as ()).(Core.Copy.Op)() as Self; }
  }
}

class OnNumber { extend base: Number; var n: i32; }
class OnFlag { extend base: Flag; var n: i32; }
class OnPointer { extend base: Pointer; var n: i32; }
class OnTuple { extend base: Tuple; var n: i32; }
class OnEmpty { extend base: Empty; var n: i32; }

fn MakeNumber() -> Number { return (1 as i32) as Number; }
fn MakeFlag() -> Flag { return true as Flag; }
fn MakePointer() -> Pointer { return &global as Pointer; }
fn MakeTuple() -> Tuple { return (4 as i32,) as Tuple; }
fn MakeEmpty() -> Empty { return () as Empty; }

fn Run() {
  var number: OnNumber = {.base = MakeNumber(), .n = 20};
  Core.Print(number.base as i32);
  var flag: OnFlag = {.base = MakeFlag(), .n = 20};
  if (flag.base as bool) { Core.Print(flag.n); }
  var pointer: OnPointer = {.base = MakePointer(), .n = 0};
  Core.Print(*(pointer.base as i32*));
  var tuple: OnTuple = {.base = MakeTuple(), .n = 10};
  Core.Print((tuple.base as (i32,)).0 * tuple.n);
  var empty: OnEmpty = {.base = MakeEmpty(), .n = 5};
  Core.Print(empty.n);
  Core.Print(number.n * pointer.n + 60);
}
