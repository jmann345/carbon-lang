// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Operator overloading
// KNOWN-FAIL: COMPILE-FAIL `c += k` is rejected for `Core.Char`, though `c = c + k` is valid: `Core.Char` is assigned directly and has no `Core.AssignWith` impl
// EXPECT-EXIT: 7
//
// `c += k` means `c = c + k` whenever the latter is valid
// (docs/design/assignment.md, "Defaults").

fn Run() -> i32 {
  var c: Core.Char = 'a';
  c = c + (1 as i32);
  c += 1 as i32;
  if (c == 'c') {
    return 7;
  }
  return 1;
}
