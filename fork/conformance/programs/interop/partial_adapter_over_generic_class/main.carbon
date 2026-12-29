// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   6
//   8
//   5
//
// Each object was complete before it became `partial`, or nothing calls a virtual
// function of it. This file can't emit the vtable: a function in it calls a C++
// function that only another file has.

import Core library "io";
import library "shape";

fn Run() {
  var adapter: Adapter = Adapter.Make(3);
  Core.Print(Read(adapter));
  var on_adapter: OnAdapter = {.base = Adapter.Make(4)};
  Core.Print(Read(on_adapter.base));
  Core.Print((constant as Shape(i32)).n);
}
