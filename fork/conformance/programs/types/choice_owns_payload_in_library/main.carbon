// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1001
//   -1
//   1011
//   21
//   1021
//   -31
//   -21
//   4
//   -11
//
// Two files copy and destroy the same choice, which owns its payload
// (docs/design/ownership.md, rule 7).

import library "holder";
import Core library "io";

fn Show(p: Holder*) {
  match (*p) {
    case .Some(r: Resource) => { Core.Print(r.n); }
    case .Number(n: i32) => { Core.Print(n); }
    case .None => {}
  }
}

fn Run() {
  var h: Holder = Make(1);
  var g: Holder = h;
  Show(&g);
  CopyInLibrary(&g);
  g = Holder.Number(4);
  Show(&g);
}
