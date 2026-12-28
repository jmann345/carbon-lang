// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   100
//   -21
//   -11
//   -1
//   200
//
// A choice owns its payload: it is made with a copy of an object, a copy of the
// choice copies the payload with the `Core.Copy` of its class, and each payload
// is destroyed once. An alternative without a payload destroys nothing.

import Core library "io";

class Resource {
  var n: i32;
  impl as Core.Copy { fn Op(self) -> Self { return {.n = self.n + 10}; } }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.n); } }
}

choice Holder { Some(r: Resource), None }

fn Copy() {
  var resource: Resource = {.n = 1};
  var first: Holder = Holder.Some(resource);
  var second: Holder = first;
  match (first) {
    case .Some(r: Resource) => { Core.Print(r.n); }
    case .None => {}
  }
  match (second) {
    case .Some(unused r: Resource) => { Core.Print(100); }
    case .None => {}
  }
}

fn Empty() {
  var unused none: Holder = Holder.None;
}

fn Run() {
  Copy();
  Empty();
  Core.Print(200);
}
