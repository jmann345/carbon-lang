// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   3
//
// A file destroys objects of several choices whose payloads have the same types
// and names. One of them comes from another library. The payload has a
// destructor.

import Core library "io";
import library "handles";

choice First { Some(h: Handle), None }
choice Second { Some(h: Handle), None }

fn UseFirst() -> i32 {
  var c: First = First.Some((1 as i32) as Handle);
  match (c) {
    case .Some(h: Handle) => { return h as i32; }
    case .None => { return 0; }
  }
  return 0;
}

fn UseSecond() -> i32 {
  var c: Second = Second.Some((2 as i32) as Handle);
  match (c) {
    case .Some(h: Handle) => { return h as i32; }
    case .None => { return 0; }
  }
  return 0;
}

fn UseImported() -> i32 {
  var c: Imported = Imported.Some((3 as i32) as Handle);
  match (c) {
    case .Some(h: Handle) => { return h as i32; }
    case .None => { return 0; }
  }
  return 0;
}

fn Run() {
  Core.Print(UseFirst());
  Core.Print(UseSecond());
  Core.Print(UseImported());
}
