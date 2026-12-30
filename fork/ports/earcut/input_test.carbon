// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

import library "earcut";
import Cpp library "bridge.h";

fn Run() -> i32 {
  // Eight input records and the final EOF read. Inspect partial storage too.
  var row: i32 = 0;
  while (row < 9) {
    var mesh: Cpp.Mesh;
    let status: i32 = ReadPolygon(&mesh);
    Cpp.std.cout << status;
    var i: u64 = 0;
    while (i < mesh.offsets.size()) {
      (Cpp.std.cout << " ") << mesh.offsets.at(i);
      ++i;
    }
    Cpp.std.cout << " |";
    var j: u64 = 0;
    while (j < mesh.points.size()) {
      (Cpp.std.cout << " ") << mesh.points.at(j).x;
      (Cpp.std.cout << " ") << mesh.points.at(j).y;
      ++j;
    }
    Cpp.std.cout << "\n";
    ++row;
  }
  return 0;
}
