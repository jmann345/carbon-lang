// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   4
//   5
//   6
//   70
//
// This file completes objects of adapters of another library. The adapted
// classes have virtual functions with types that it can't import, and it doesn't
// use these functions.

import Core library "io";
import library "shapes";

class OnAdapter { extend base: Adapter; }

fn Run() -> i32 {
  var adapter: Adapter = Adapter.Make(3);
  Core.Print((adapter as Shape).Get());
  var complete: Adapter = Adapter.MakeComplete(4);
  Core.Print((complete as Shape).Get());
  var on: OnAdapter = {.base = Adapter.Make(5)};
  Core.Print((on.base as Shape).Get());
  var n: i32 = 0;
  Core.Print(GetInGeneric(&n, 6));
  var table: TableAdapter(i32) = TableAdapter(i32).Make(7);
  Core.Print((table as Table(i32)).Get());
  return 0;
}
