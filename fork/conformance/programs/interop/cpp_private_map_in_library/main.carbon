// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
//
// The client owns and destroys a Table. Only the library sees its private
// C++ map. The static functions have no bound receiver.

import library "table";

fn Run() -> i32 {
  var table: Table = Table.Make(17);
  if (not Table.Contains(table, 17)) { return 1; }
  if (Table.Contains(table, 23)) { return 2; }
  return 0;
}
