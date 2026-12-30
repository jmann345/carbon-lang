// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Implementation files
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   15
//   16
//   7
//   1
//   5
//   100
//
// The impl file has abstract classes that no other file can see: a generic one
// with two specifics, and one that leaves its function abstract. An `abstract`
// function has no definition of its own (docs/design/classes.md).

import library "lib";

fn Run() {
  UseShapes(5);
}
