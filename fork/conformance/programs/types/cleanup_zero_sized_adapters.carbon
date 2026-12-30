// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   9
//   1
//   2
//   9
//   3
//   8
//   3
//   4
//   8
//   1
//   2
//   5
//   9
//
// Both adapters have empty storage. Each fresh result still owns its
// destructor. A variable keeps its object until the scope ends after 5.

import Core library "io";

class EmptyRecord {
  adapt {};
  impl as Core.DestroyImpl {
    fn Op(ref unused self) { Core.Print(9); }
  }
}
fn Record() -> EmptyRecord {
  Core.Print(1);
  return {} as EmptyRecord;
}
fn TakeRecord(unused x: EmptyRecord) { Core.Print(2); }

class EmptyTuple {
  adapt ();
  impl as Core.DestroyImpl {
    fn Op(ref unused self) { Core.Print(8); }
  }
}
fn Unit() -> () { return (); }
fn Tuple() -> EmptyTuple {
  Core.Print(3);
  return Unit() as EmptyTuple;
}
fn TakeTuple(unused x: EmptyTuple) { Core.Print(4); }

fn Run() {
  Record();
  TakeRecord(Record());
  Tuple();
  TakeTuple(Tuple());
  var named: EmptyRecord = Record();
  TakeRecord(named);
  Core.Print(5);
}
