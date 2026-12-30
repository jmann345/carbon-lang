// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: matching — good switch equivalents
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   71
//   101
//   72
//   2
//   2
//
// Both attempts copy Missing into Entry. The guard can change its own
// field but the next attempt must start from the original Missing.

import Core library "io";

choice Box { Entry(value: i32), Missing(code: i32) }

var calls: i32 = 0;

impl Box as Core.Copy {
  fn Op(self) -> Box {
    ++calls;
    Core.Print(70 + calls);
    match (self) {
      case .Missing(_: i32) => { return Box.Entry(calls); }
      case .Entry(_: i32) => { return Box.Missing(0); }
    }
  }
}

fn Reject(ref n: i32) -> bool {
  n += 100;
  Core.Print(n);
  return false;
}

fn Read(box: Box) -> i32 {
  match (box) {
    case var .Entry(n: i32) if (Reject(ref n)) => { return 90; }
    case var .Entry(m: i32) => { return m; }
    case .Missing(_: i32) => { return 0; }
  }
  return 30;
}

fn Run() {
  Core.Print(Read(Box.Missing(0)));
  Core.Print(calls);
}
