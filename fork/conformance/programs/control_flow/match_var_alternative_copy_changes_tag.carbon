// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: matching — good switch equivalents
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   71
//   9
//   105
//   30
//   106
//   6
//   0
//   5
//
// Missing becomes Entry and Entry becomes Missing in the arm's own
// copy. The original is tested again on failure. In particular, a true
// Entry can miss both arms, even though box is a value parameter.
// Moving var to the field leaves the tag of the original in charge.

import Core library "io";

choice Box { Entry(value: i32, key: bool), Missing(code: i32) }

impl Box as Core.Copy {
  fn Op(self) -> Box {
    match (self) {
      case .Missing(_: i32) => { Core.Print(71); return Box.Entry(8, true); }
      case .Entry(n: i32, _: bool) => {
        Core.Print(100 + n);
        return Box.Missing(0);
      }
    }
  }
}

fn Read(box: Box) -> i32 {
  match (box) {
    case var .Entry(n: i32, true) => { n += 1; return n; }
    case .Entry(m: i32, false) => { return m; }
    case .Missing(_: i32) => { return 0; }
  }
  return 30;
}

fn Field(box: Box) -> i32 {
  match (box) {
    case .Entry(var n: i32, true) => { return n; }
    default => { return 0; }
  }
}

fn Run() {
  Core.Print(Read(Box.Missing(0)));
  Core.Print(Read(Box.Entry(5, true)));
  Core.Print(Read(Box.Entry(6, false)));
  Core.Print(Field(Box.Missing(0)));
  Core.Print(Field(Box.Entry(5, true)));
}
