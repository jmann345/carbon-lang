// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// KNOWN-FAIL: OUTPUT-MISMATCH the temporaries of a scrutinee are destroyed before the pattern binds
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   1
//   1
//
// A temporary of a scrutinee lives as long as the names that the pattern binds
// (docs/design/ownership.md, rule 3), so a pointer to it is valid there.

import Core library "io";

class Resource {
  var n: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { self.n = -99; } }
  fn Pointer(ref self) -> i32* { return &self.n; }
}
fn Make(n: i32) -> Resource { return {.n = n}; }

choice Holder { Some(p: i32*), None }
fn Hold(p: i32*) -> Holder { return Holder.Some(p); }

fn Run() -> i32 {
  match (Hold(Make(1).Pointer())) {
    case .Some(p: i32*) => { Core.Print(*p); }
    case .None => { Core.Print(0); }
  }
  if (let .Some(p: i32*) = Hold(Make(1).Pointer())) {
    Core.Print(*p);
  }
  let .Some(p: i32*) = Hold(Make(1).Pointer()) else { return 1; }
  Core.Print(*p);
  return 0;
}
