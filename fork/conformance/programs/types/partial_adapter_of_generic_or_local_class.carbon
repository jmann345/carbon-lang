// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// KNOWN-FAIL: RUN-FAIL an object of an adapter of a class that is generic or in a function gets no vtable pointer when it is completed
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   70
//   3
//
// The object is complete after the conversion from `partial` (docs/design/classes.md,
// "Partial class type").

import Core library "io";

base class Table(T: type) {
  var n: i32;
  virtual fn Get(self) -> i32 { return self.n * 10; }
  fn Make(n: i32) -> partial Self { return {.n = n}; }
}

base class TableAdapter(T: type) {
  adapt Table(T);
  fn Make(n: i32) -> partial Self {
    return Table(T).Make(n) as (partial Self);
  }
}

fn GetLocal() -> i32 {
  base class Local {
    var n: i32;
    virtual fn Get(self) -> i32 { return self.n; }
    fn Make(n: i32) -> partial Self { return {.n = n}; }
  }
  base class LocalAdapter {
    adapt Local;
    fn Make(n: i32) -> partial Self { return Local.Make(n) as (partial Self); }
  }
  var local: LocalAdapter = LocalAdapter.Make(3);
  return (local as Local).Get();
}

fn Run() {
  var table: TableAdapter(i32) = TableAdapter(i32).Make(7);
  Core.Print((table as Table(i32)).Get());
  Core.Print(GetLocal());
}
