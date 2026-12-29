// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   6
//   8
//   5
//   12
//   14
//   16
//
// Each object was complete before it became `partial`, or nothing calls a virtual
// function of it. This file and the impl file can't emit the vtables: a function
// in them calls a C++ function that only another file has.

import Core library "io";
import library "lib";
import library "shape";

fn Run() {
  var adapter: Adapter = Adapter.Make(3);
  Core.Print(Read(adapter));
  var on_adapter: OnAdapter = {.base = Adapter.Make(4)};
  Core.Print(Read(on_adapter.base));
  Core.Print((constant as Shape(i32)).n);

  var local: LocalAdapter = LocalAdapter.Make(6);
  Core.Print(ReadLocal(local));
  var on_local: OnLocalAdapter = {.base = LocalAdapter.Make(7)};
  Core.Print(ReadLocal(on_local.base));

  Core.Print(UseInImplFile(8));
}
