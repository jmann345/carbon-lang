// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Inspect the library's indices for incomplete rings. The normal driver
// rejects these polygons without printing any of their indices.
import library "earcut";
import Cpp library "bridge.h";

fn Run() -> i32 {
  while (true) {
    var data: Cpp.Mesh;
    let status: i32 = ReadPolygon(&data);
    if (status != 1) {
      return if status == 0 then 0 else 2;
    }
    if (Triangulate(&data)) {
      return 3;
    }
    Cpp.Write(&data);
  }
}
