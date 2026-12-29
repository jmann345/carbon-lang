// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   6
//   8
//   5
//   7
//
// Each object of the first two was complete before it became `partial`, so it has
// its vtable pointer. Nothing calls a virtual function of the others. This file
// can't emit any of the vtables: a function in them calls a C++ function that only
// another file has.

import Core library "io";
import library "indirect";
import library "shape";

fn Run() {
  var adapter: Adapter = Adapter.Make(3);
  Core.Print(Read(adapter));
  var on_adapter: OnAdapter = {.base = Adapter.Make(4)};
  Core.Print(Read(on_adapter.base));
  Core.Print((constant as Shape(i32)).n);

  var indirect: IndirectAdapter = IndirectAdapter.Make(7);
  Core.Print(indirect.GetN());
}
