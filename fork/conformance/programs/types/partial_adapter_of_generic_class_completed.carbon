// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// KNOWN-FAIL: RUN-FAIL an object of an adapter of a specific of a generic class gets no vtable pointer when it is completed
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   70
//
// The object is complete after the conversion from `partial TableAdapter(i32)`
// (docs/design/classes.md, "Partial class type").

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

fn Run() {
  var table: TableAdapter(i32) = TableAdapter(i32).Make(7);
  Core.Print((table as Table(i32)).Get());
}
