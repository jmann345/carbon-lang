// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// DESIGN-DOCS-SAMPLE: docs/design/pattern_matching.md, "`match` in the 0.1 toolchain", block
// EXPECT-ERROR: missing `return` at end of function with declared return type

fn Reject(ref b: bool) -> bool {
  b = false;
  return false;
}

fn Test() -> i32 {
  var b: bool = true;
  match (b) {
    case false => { return 1; }
    case ref r: bool if (Reject(ref r)) => { return 2; }
    case true => { return 3; }
  }
}
