// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 42
//
// Read a const reference through an impl on Row. When there is a direct
// impl for const Row, prefer it over the one on Row.

interface Readable { fn Read(self) -> i32; }
interface Kind { fn Get(self) -> i32; }

class Row { var n: i32; }
impl Row as Readable { fn Read(self) -> i32 { return self.n; } }
impl Row as Kind { fn Get(unused self) -> i32 { return 1; } }
impl const Row as Kind { fn Get(unused self) -> i32 { return 2; } }

fn Sum(p: const Row*) -> i32 {
  return (*p).(Readable.Read)() + (*p).(Kind.Get)();
}

fn Run() -> i32 {
  var row: Row = {.n = 40};
  return Sum(&row);
}
