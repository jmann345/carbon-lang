// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: matching — if-let / let-else combined match+declaration
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   71
//   9
//   105
//   30
//   71
//   8
//   105
//   40
//
// The alternative is resolved after parsing the pattern in both
// declarations. Its tag and its binding belong to one copied Box.

import Core library "io";

choice Box { Entry(value: i32), Missing(code: i32) }

impl Box as Core.Copy {
  fn Op(self) -> Box {
    match (self) {
      case .Missing(_: i32) => { Core.Print(71); return Box.Entry(8); }
      case .Entry(n: i32) => {
        Core.Print(100 + n);
        return Box.Missing(0);
      }
    }
  }
}

fn Read(box: Box) -> i32 {
  if (var .Entry(n: i32) = box) {
    n += 1;
    return n;
  }
  return 30;
}

fn Bind(box: Box) -> i32 {
  var .Entry(n: i32) = box else { return 40; }
  return n;
}

fn Run() {
  Core.Print(Read(Box.Missing(0)));
  Core.Print(Read(Box.Entry(5)));
  Core.Print(Bind(Box.Missing(0)));
  Core.Print(Bind(Box.Entry(5)));
}
