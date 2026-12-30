// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   -1
//   2
//   -2
//   3
//   4
//   5
//   -4
//   -3
//
// Passing a fresh adapter as a value ends its lifetime after the call.
// Passing the same kind of value from a variable leaves the variable alive
// until scope exit, after the marker 5.

import Core library "io";

class Pair {
  adapt (i32, i32);
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-(self as (i32, i32)).0); }
  }
}
fn MakeTuple(id: i32) -> (i32, i32) { return (id, 0); }
fn MakePair(id: i32) -> Pair { return MakeTuple(id) as Pair; }
fn ShowPair(p: Pair) { Core.Print((p as (i32, i32)).0); }

class Record {
  adapt {.id: i32, .pad: i32};
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-(self as {.id: i32, .pad: i32}).id); }
  }
}
fn MakeStruct(id: i32) -> {.id: i32, .pad: i32} {
  return {.id = id, .pad = 0};
}
fn MakeRecord(id: i32) -> Record { return MakeStruct(id) as Record; }
fn ShowRecord(r: Record) { Core.Print((r as {.id: i32, .pad: i32}).id); }

fn Run() {
  ShowPair(MakePair(1));
  ShowRecord(MakeRecord(2));
  var p: Pair = MakePair(3);
  var r: Record = MakeRecord(4);
  ShowPair(p);
  ShowRecord(r);
  Core.Print(5);
}
