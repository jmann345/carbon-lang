// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "table";

import Cpp inline '''c++
#include <map>
using Entries = std::map<int, int>;
inline auto OneEntry(int key) -> Entries { return {{key, 1}}; }
''';

class Table {
  fn Make(key: i32) -> Table { return {.entries = Cpp.OneEntry(key)}; }

  fn Contains(table: Table, key: i32) -> bool {
    return table.entries.count(key) != 0;
  }

  private var entries: Cpp.Entries;
}
